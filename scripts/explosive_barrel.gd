extends StaticBody2D
## Explosive Ink Barrel: detonates on player/enemy/reflected hits, deals heavy AoE damage
## + knockback to nearby enemies (capable of shoving foes into SpikeTraps), and chains barrels.

const FLOATING_DAMAGE := preload("res://scripts/floating_damage.gd")
const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")
const HUD_FONT: Font = preload("res://fonts/EightBitDragon-anqx.ttf")

@export var max_health: int = 15
@export var blast_radius: float = 175.0
@export var enemy_damage: int = 60
@export var player_damage: int = 14
@export var blast_knockback: float = 480.0

var current_health: int = 15
var is_detonating: bool = false
var _last_attacker: Node2D = null

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	add_to_group("breakable")
	add_to_group("hazards")
	current_health = maxi(max_health, 1)
	_setup_visuals()


func _setup_visuals() -> void:
	if is_instance_valid(sprite):
		sprite.modulate = Color(1.0, 0.34, 0.26, 1.0)

	# Baked danger ring + scribble warning sigil (zero dynamic lights!)
	var ring := Line2D.new()
	ring.name = "HazardPreviewRing"
	ring.width = 2.0
	ring.default_color = Color(1.0, 0.35, 0.22, 0.32)
	ring.closed = true
	ring.z_index = -2
	for i in range(20):
		var a := float(i) / 20.0 * TAU
		ring.add_point(Vector2.RIGHT.rotated(a) * (blast_radius * 0.45))
	add_child(ring)

	var badge := Label.new()
	badge.name = "WarningBadge"
	badge.text = "!"
	badge.position = Vector2(-6.0, -34.0)
	badge.add_theme_font_override("font", HUD_FONT)
	badge.add_theme_font_size_override("font_size", 16)
	badge.add_theme_color_override("font_color", Color(1.0, 0.88, 0.3, 0.95))
	badge.add_theme_color_override("font_outline_color", Color(0.15, 0.04, 0.04, 1.0))
	badge.add_theme_constant_override("outline_size", 4)
	badge.z_index = 15
	add_child(badge)


func take_damage(amount: int, attacker: Node2D = null) -> void:
	if is_detonating or amount <= 0:
		return
	if is_instance_valid(attacker):
		_last_attacker = attacker

	current_health = maxi(current_health - amount, 0)
	var scene := get_tree().current_scene if is_inside_tree() else null
	if scene != null:
		FLOATING_DAMAGE.spawn(scene, global_position, str(amount), Color(1.0, 0.65, 0.3, 1.0), 14)

	if current_health <= 0:
		detonate(_last_attacker)


func detonate(attacker: Node2D = null) -> void:
	if is_detonating:
		return
	is_detonating = true
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)

	var scene := get_tree().current_scene if is_inside_tree() else null
	var tree := get_tree()
	if not is_instance_valid(attacker) and is_instance_valid(tree):
		attacker = tree.get_first_node_in_group("player") as Node2D

	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_material_impact"):
		am.call("play_material_impact", "explosion", true)

	if scene != null:
		COMBAT_VFX.spawn_explosion_blast(scene, global_position, blast_radius, Color(1.0, 0.42, 0.16, 0.96))
		FLOATING_DAMAGE.spawn(scene, global_position + Vector2(0.0, -24.0), "BOOM!", Color(1.0, 0.78, 0.25, 1.0), 20)

	var p := tree.get_first_node_in_group("player") as Node2D if is_instance_valid(tree) else null
	if is_instance_valid(p) and p.has_method("add_camera_shake"):
		p.call("add_camera_shake", 9.0)
	if is_instance_valid(p) and p.has_method("trigger_camera_zoom_pulse"):
		p.call("trigger_camera_zoom_pulse", 0.045, 0.12)

	var origin := global_position

	# Hit all nearby enemies with radial knockback + hazard tagging!
	if is_instance_valid(tree):
		for cand in tree.get_nodes_in_group("enemy"):
			if not is_instance_valid(cand) or not (cand is Node2D) or cand.is_queued_for_deletion():
				continue
			var enemy := cand as Node2D
			if enemy.get("is_dead") == true:
				continue
			var to_enemy := enemy.global_position - origin
			var dist := to_enemy.length()
			if dist > blast_radius:
				continue
			var push_dir := to_enemy / dist if dist > 0.001 else Vector2.RIGHT
			enemy.set_meta("last_hazard_source", "BARREL BLAST")
			enemy.set_meta("last_hazard_msec", Time.get_ticks_msec())
			var falloff := lerpf(1.0, 0.65, clampf(dist / maxf(blast_radius, 1.0), 0.0, 1.0))
			var dealt := maxi(roundi(float(enemy_damage) * falloff), 15)
			if enemy.has_method("take_damage"):
				enemy.call("take_damage", dealt, attacker)
			if is_instance_valid(enemy) and enemy.get("is_dead") != true:
				enemy.set("knockback_velocity", push_dir * blast_knockback)
				enemy.set("knockback_timer", 0.26)

		# Splash player lightly if hugging the barrel (respects dash i-frames / block!)
		if is_instance_valid(p) and p.get("is_dead") != true and p.global_position.distance_to(origin) <= blast_radius * 0.72:
			if p.has_method("take_damage"):
				p.call("take_damage", player_damage, self, false, true)

		# Chain-detonate nearby breakables / other explosive barrels
		for prop in tree.get_nodes_in_group("breakable"):
			if not is_instance_valid(prop) or prop == self or not (prop is Node2D) or prop.is_queued_for_deletion():
				continue
			var node_p := prop as Node2D
			if node_p.global_position.distance_to(origin) <= blast_radius * 0.9:
				if node_p.is_in_group("hazards"):
					node_p.call_deferred("detonate", attacker)
				elif node_p.has_method("take_damage"):
					node_p.call_deferred("take_damage", 40, attacker)

	queue_free()
