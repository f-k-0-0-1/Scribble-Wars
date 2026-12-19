class_name MeleeWeapon
extends "res://scripts/equipment.gd"

const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")
const FLOATING_DAMAGE := preload("res://scripts/floating_damage.gd")

@export_group("Combo Damage")
@export var damage: int = 20
@export var attack_2_damage: int = 26
@export var attack_3_damage: int = 35
@export var finisher_camera_shake: float = 4.5
@export var dash_attack_multiplier: float = 1.45

@onready var grip_pivot: Node2D = $GripPivot
@onready var hitbox: Area2D = $GripPivot/Hitbox

var hit_targets: Array[Node2D] = []
var current_combo_step: int = 1
var is_dash_attack: bool = false
var _base_damage: int = 20
var _dash_callout_shown: bool = false
var _active_trail: Line2D = null
var _trail_timer: float = 0.0


func _ready() -> void:
	super._ready()
	_base_damage = damage
	current_combo_step = 1
	hitbox.monitoring = false

	if not hitbox.body_entered.is_connected(_on_hitbox_body_entered):
		hitbox.body_entered.connect(_on_hitbox_body_entered)


func _process(delta: float) -> void:
	if not is_instance_valid(_active_trail):
		return
	if not hitbox.monitoring:
		_trail_timer += delta
		if _trail_timer >= 0.09:
			_fade_out_trail()
		return
	var tip_local := Vector2(0.0, -124.0 if item_name == "Spear" else -92.0)
	var tip_world := grip_pivot.to_global(tip_local) if is_instance_valid(grip_pivot) else global_position
	COMBAT_VFX.update_trail(_active_trail, tip_world, 8)


func set_combo_step(step: int) -> void:
	current_combo_step = clampi(step, 1, 3)
	match current_combo_step:
		1:
			damage = _base_damage
		2:
			damage = attack_2_damage
		3:
			damage = attack_3_damage


func set_dash_attack(enabled: bool) -> void:
	is_dash_attack = enabled
	_dash_callout_shown = false


func begin_damage() -> void:
	hit_targets.clear()
	hitbox.set_deferred("monitoring", true)
	if item_name == "Battle Axe":
		AudioManager.play_sfx("axe_swing")
		AudioManager.play_haptic(15)
	elif item_name == "Spear":
		AudioManager.play_sfx("spear_thrust")
	else:
		AudioManager.play_sfx("sword_slash")
	var wielder := _get_wielder()
	var scene := get_tree().current_scene if is_inside_tree() else null
	if is_instance_valid(wielder) and scene != null:
		var facing: Variant = wielder.get("facing_direction")
		var dir: Vector2 = facing if facing is Vector2 else Vector2.RIGHT
		var arc_color := (
			Color(0.45, 0.96, 1.0, 0.85)
			if is_dash_attack
			else (Color(1.0, 0.65, 0.25, 0.78) if current_combo_step >= 3 else Color(0.95, 0.96, 1.0, 0.62))
		)
		var base_rad := 62.0 if item_name == "Spear" else 52.0
		var rad := base_rad * (1.22 if is_dash_attack else 1.0)
		var span := 65.0 if item_name == "Spear" else 115.0
		COMBAT_VFX.spawn_slash_arc(scene, wielder.global_position, dir, arc_color, rad, span)
		_start_weapon_trail(scene, arc_color)
		if current_combo_step >= 3:
			var wid_oc := WeaponCatalog.id_from_item_name(item_name)
			if WeaponCatalog.is_weapon_overclocked(wid_oc, self):
				COMBAT_VFX.spawn_slash_arc(scene, wielder.global_position + dir * 24.0, dir, Color("#7B4AE2"), rad * 1.45, 95.0)
				for cand in get_tree().get_nodes_in_group("enemy"):
					if is_instance_valid(cand) and cand is Node2D and cand.get("is_dead") != true:
						var to_c := (cand as Node2D).global_position - wielder.global_position
						var d_len := to_c.length()
						if d_len > 1.0 and d_len <= 175.0 and to_c.normalized().dot(dir) >= 0.35:
							if cand.has_method("take_damage"):
								cand.call("take_damage", maxi(roundi(float(damage) * 0.65), 10), wielder)


func end_damage() -> void:
	hitbox.set_deferred("monitoring", false)
	_trail_timer = 0.0


func _start_weapon_trail(scene: Node, trail_color: Color) -> void:
	_fade_out_trail()
	if not is_instance_valid(scene) or not is_instance_valid(grip_pivot):
		return
	var w := 10.0 if (is_dash_attack or current_combo_step >= 3) else 6.5
	if item_name == "Spear":
		w *= 0.8
	_active_trail = COMBAT_VFX.create_trail(scene, trail_color, w)
	_trail_timer = 0.0
	var tip_local := Vector2(0.0, -124.0 if item_name == "Spear" else -92.0)
	COMBAT_VFX.update_trail(_active_trail, grip_pivot.to_global(tip_local), 8)


func _fade_out_trail() -> void:
	if not is_instance_valid(_active_trail):
		_active_trail = null
		return
	var tr := _active_trail
	_active_trail = null
	var tw := tr.create_tween()
	tw.tween_property(tr, "default_color:a", 0.0, 0.11)
	tw.tween_callback(tr.queue_free)


func _compute_scaled_damage(wielder: Node2D) -> int:
	var dmg := float(damage)
	if is_dash_attack:
		dmg *= dash_attack_multiplier
	if is_instance_valid(wielder) and wielder.get("_hero_melee_dmg_mult") != null:
		dmg *= float(wielder.get("_hero_melee_dmg_mult"))
	var sm := get_node_or_null("/root/SceneManager")
	if sm != null and sm.has_method("has_run_perk"):
		if bool(sm.call("has_run_perk", "heavy_caliber")):
			dmg *= 1.25
	return maxi(roundi(dmg), 1)


func _on_hitbox_body_entered(body: Node2D) -> void:
	if not is_instance_valid(body):
		return
	if not (body.is_in_group("enemy") or body.is_in_group("breakable")):
		return
	if hit_targets.has(body):
		return
	if not body.has_method("take_damage"):
		return

	hit_targets.append(body)

	var wielder := _get_wielder()
	var impact_pos := (global_position + body.global_position) * 0.5
	var impact_dir := (
		(body.global_position - wielder.global_position).normalized()
		if is_instance_valid(wielder) and (body.global_position - wielder.global_position).length_squared() > 0.001
		else Vector2.RIGHT
	)

	var final_damage := _compute_scaled_damage(wielder)
	body.call("take_damage", final_damage, wielder)
	if body.is_in_group("enemy") and (is_dash_attack or current_combo_step >= 3) and body.has_method("detonate_ink_blots"):
		var sm_m := get_node_or_null("/root/SceneManager")
		var can_det := (sm_m != null and sm_m.has_method("has_run_perk") and (bool(sm_m.call("has_run_perk", "ink_detonation")) or bool(sm_m.call("has_run_perk", "crimson_ink_plague"))))
		if can_det or int(body.get("ink_blot_stacks")) > 0:
			var spread := sm_m != null and sm_m.has_method("has_run_perk") and bool(sm_m.call("has_run_perk", "crimson_ink_plague"))
			body.call("detonate_ink_blots", wielder, spread)

	var scene := get_tree().current_scene
	if scene != null:
		var is_heavy := is_dash_attack or current_combo_step >= 3
		if is_dash_attack and body.is_in_group("enemy") and not _dash_callout_shown:
			_dash_callout_shown = true
			FLOATING_DAMAGE.spawn(scene, impact_pos + Vector2(0, -24), "DASH STRIKE!", Color(0.42, 0.95, 1.0, 1.0), 16)

		var spark_color := (
			Color(0.45, 0.96, 1.0, 1.0)
			if is_dash_attack and body.is_in_group("enemy")
			else (
				Color(1.0, 0.52, 0.18, 1.0)
				if current_combo_step >= 3 and body.is_in_group("enemy")
				else (Color(1.0, 0.92, 0.45, 1.0) if body.is_in_group("enemy") else Color(0.9, 0.78, 0.52, 1.0))
			)
		)
		COMBAT_VFX.spawn_hit_sparks(
			scene,
			impact_pos,
			impact_dir,
			spark_color,
			10 if is_heavy else 6,
			0.45 if is_heavy else 0.30
		)

		if (is_dash_attack or current_combo_step >= 3) and body.is_in_group("enemy"):
			var sm := get_node_or_null("/root/SceneManager")
			if sm != null and sm.has_method("has_run_perk") and bool(sm.call("has_run_perk", "vampiric_strikes")):
				if is_instance_valid(wielder) and wielder.has_method("heal"):
					wielder.call("heal", 4)
			var shove_mult := 1.6 if (sm != null and sm.has_method("has_run_perk") and bool(sm.call("has_run_perk", "heavy_shove"))) else 1.0
			var axe_mult := 1.45 if item_name == "Battle Axe" else 1.0
			if (shove_mult > 1.0 or axe_mult > 1.0) and body.has_method("apply_external_impulse"):
				body.call("apply_external_impulse", impact_dir * 290.0 * shove_mult * axe_mult)

	if body.is_in_group("enemy"):
		var is_axe_hit := item_name == "Battle Axe"
		var is_heavy_hit := is_dash_attack or current_combo_step >= 3
		if is_axe_hit:
			if is_heavy_hit:
				AudioManager.play_sfx("axe_cleave_heavy")
				AudioManager.play_haptic(55)
			else:
				AudioManager.play_sfx("axe_hit")
				AudioManager.play_haptic(32)
		elif item_name == "Spear":
			AudioManager.play_sfx("spear_hit")
			AudioManager.play_haptic(22 if not is_heavy_hit else 34)
		else:
			AudioManager.play_sfx("sword_hit")
			AudioManager.play_haptic(20 if not is_heavy_hit else 32)
		COMBAT_VFX.hitstop(get_tree(), 0.068 if is_axe_hit else (0.052 if is_heavy_hit else 0.026), 0.14)

	if is_instance_valid(wielder) and wielder.has_method("add_camera_shake"):
		var shake := finisher_camera_shake if (is_dash_attack or current_combo_step >= 3) else (2.5 if current_combo_step == 2 else 1.7)
		wielder.call("add_camera_shake", shake)


func _get_wielder() -> Node2D:
	var current: Node = get_parent()
	while is_instance_valid(current):
		if current.is_in_group("player") and current is Node2D:
			return current as Node2D
		current = current.get_parent()
	return null


func stop_action() -> void:
	end_damage()
	_fade_out_trail()
	is_dash_attack = false
	super.stop_action()


func _exit_tree() -> void:
	if is_instance_valid(_active_trail):
		_active_trail.queue_free()
		_active_trail = null
