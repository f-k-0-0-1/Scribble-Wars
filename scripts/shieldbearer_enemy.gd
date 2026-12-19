extends "res://scripts/enemy_base.gd"
## Eraser Shieldbearer: blocks frontal non-heavy hits, weak to flanking, piercing Bow shots, and heavy Axe cleaves.

const SHIELD_TEX: Texture2D = preload("res://assets/PNG/Double (128px)/Items/shield_straight.png")
const BODY_TEX: Texture2D = preload("res://assets/PNG/Double (128px)/Characters/purple_character.png")
const DMG_SHADER: Shader = preload("res://resources/player_damage.gdshader")

@export var move_speed: float = 95.0
@export var attack_damage: int = 18
@export var attack_range: float = 68.0
@export var attack_cooldown: float = 1.45

var facing_direction: Vector2 = Vector2.RIGHT
var _shield_sprite: Sprite2D = null
var _attack_cd: float = 0.0
var _windup_timer: float = 0.0
var _is_winding_up: bool = false
var _nav_stuck_timer: float = 0.0


func _ready() -> void:
	max_health = 140
	add_to_group("enemies")
	add_to_group("enemy")
	_init_health()
	_setup_visuals()
	_setup_damage_shader()


func _setup_visuals() -> void:
	if not is_instance_valid(body_sprite):
		var col := CollisionShape2D.new()
		var circ := CircleShape2D.new()
		circ.radius = 22.0
		col.shape = circ
		add_child(col)

		var spr := Sprite2D.new()
		spr.name = "BodySprite"
		spr.texture = BODY_TEX
		spr.modulate = Color(0.75, 0.80, 0.92, 1.0)
		var mat := ShaderMaterial.new()
		mat.shader = DMG_SHADER
		spr.material = mat
		add_child(spr)
		body_sprite = spr
		_base_body_scale = spr.scale

	if not is_instance_valid(_shield_sprite):
		_shield_sprite = Sprite2D.new()
		_shield_sprite.name = "FrontShield"
		_shield_sprite.texture = SHIELD_TEX
		_shield_sprite.scale = Vector2(0.85, 0.85)
		_shield_sprite.position = facing_direction * 26.0
		add_child(_shield_sprite)


func _physics_process(delta: float) -> void:
	if is_dead or not _network_can_simulate():
		return
	var mm := get_node_or_null("/root/ModMenu")
	if mm != null and bool(mm.get("ai_freeze")):
		velocity = Vector2.ZERO
		return

	_process_standard_knockback(delta)
	if update_stagger(delta):
		velocity = knockback_velocity
		move_and_slide()
		return

	_attack_cd = maxf(_attack_cd - delta, 0.0)
	var player := _find_living_player()
	if not is_instance_valid(player):
		velocity = knockback_velocity
		move_and_slide()
		return

	var to_p := player.global_position - global_position
	var dist := to_p.length()
	var dir := to_p / dist if dist > 0.001 else Vector2.RIGHT
	facing_direction = facing_direction.lerp(dir, clampf(delta * 6.5, 0.0, 1.0)).normalized()
	if is_instance_valid(_shield_sprite):
		_shield_sprite.position = facing_direction * 26.0
		_shield_sprite.rotation = facing_direction.angle() + PI * 0.5

	if _is_winding_up:
		_windup_timer -= delta
		velocity = knockback_velocity
		move_and_slide()
		if _windup_timer <= 0.0:
			_is_winding_up = false
			SQUAD_TACTICS.release_attack_slot(self)
			_attack_cd = attack_cooldown
			if dist <= attack_range + 22.0 and player.has_method("take_damage"):
				player.call("take_damage", attack_damage, self, false, true)
		return

	if dist <= attack_range and _attack_cd <= 0.0 and SQUAD_TACTICS.try_acquire_attack_slot(self, 2):
		_is_winding_up = true
		_windup_timer = 0.38
		show_telegraph_glint(Color("#D9383A"), "!")
		return

	var move_v := dir * move_speed
	if dist <= attack_range * 1.15:
		move_v = _compute_squad_flank_velocity(player, attack_range, move_speed * 0.7)
	velocity = move_v + knockback_velocity
	move_and_slide()


func take_damage(amount: int, attacker: Node2D = null) -> void:
	if is_dead:
		return
	var is_frontal := false
	if is_instance_valid(attacker) and not is_staggered:
		var to_att := (attacker.global_position - global_position).normalized()
		is_frontal = to_att.dot(facing_direction) > 0.25

	# Block standard frontal hits (< 45 raw dmg), while heavy Axe/Power/Flank hits break through
	if is_frontal and amount < 45:
		var scene := get_tree().current_scene if is_inside_tree() else null
		if scene != null:
			COMBAT_VFX.spawn_hit_sparks(scene, global_position + facing_direction * 24.0, facing_direction, Color("#2D6CDF"), 7, 0.35)
			FLOATING_DAMAGE.spawn(scene, global_position + Vector2(0, -32), "SHIELDED!", Color("#2D6CDF"), 13)
		AudioManager.play_sfx("shieldbearer_deflect")
		AudioManager.play_haptic(22)
		return
	elif is_frontal and amount >= 45:
		AudioManager.play_sfx("axe_guard_break")
		AudioManager.play_haptic_pattern([45, 35, 70])

	var dmg_info := compute_incoming_damage(amount, attacker)
	var final_damage := int(dmg_info["damage"])
	var is_crit := bool(dmg_info["is_crit"])
	current_health = maxi(current_health - final_damage, 0)
	_play_damage_flash()
	_on_enemy_damaged(final_damage, is_crit)
	_apply_knockback(attacker, 0.6)
	if current_health <= 0:
		_die()


func _die() -> void:
	if is_dead:
		return
	is_dead = true
	set_physics_process(false)
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	_on_enemy_died()
	queue_free()
