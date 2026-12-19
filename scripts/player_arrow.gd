extends Area2D

const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")

@export var speed: float = 640.0
@export var damage: int = 24
@export var lifetime: float = 3.5
@export var sprite_rotation_offset_degrees: float = 0.0
@export var pierce_count: int = 0
@export var is_power_shot: bool = false
var is_overclock_wake: bool = false

var direction: Vector2 = Vector2.RIGHT
var shooter: Node2D
var has_hit: bool = false
var _trail: Line2D = null
var _hit_bodies: Array[Node2D] = []


func _ready() -> void:
	add_to_group("player_projectiles")
	var trail_col := Color(1.0, 0.88, 0.28, 0.8) if is_power_shot else Color(0.75, 1.0, 0.8, 0.55)
	_trail = COMBAT_VFX.create_trail(self, trail_col, 7.0 if is_power_shot else 4.0)
	if is_power_shot:
		modulate = Color(1.0, 0.9, 0.35, 1.0)
		scale = Vector2(1.18, 1.18)

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

	get_tree().create_timer(lifetime).timeout.connect(
		_on_lifetime_timeout,
		CONNECT_ONE_SHOT
	)


func launch(start_position: Vector2, aim_direction: Vector2, source: Node2D) -> void:
	global_position = start_position
	shooter = source
	if aim_direction.length_squared() > 0.001:
		direction = aim_direction.normalized()
	rotation = direction.angle() + deg_to_rad(sprite_rotation_offset_degrees)


func _physics_process(delta: float) -> void:
	if has_hit:
		return
	global_position += direction * speed * delta
	COMBAT_VFX.update_trail(_trail, global_position, 10 if is_power_shot else 8)


func _on_body_entered(body: Node2D) -> void:
	if has_hit or not is_instance_valid(body) or _hit_bodies.has(body):
		return
	var valid_shooter: Node2D = shooter if is_instance_valid(shooter) else null
	if (valid_shooter != null and body == valid_shooter) or body.is_in_group("player"):
		return

	var scene := get_tree().current_scene
	if is_overclock_wake and scene != null and body.is_in_group("enemy"):
		COMBAT_VFX.spawn_explosion_blast(scene, global_position, 72.0, Color("#7B4AE2"))
	if body.is_in_group("enemy") or body.is_in_group("breakable"):
		_hit_bodies.append(body)
		AudioManager.play_sfx("bow_hit")
		AudioManager.play_haptic(18)
		if body.has_method("take_damage"):
			body.call("take_damage", damage, valid_shooter)
		if body.is_in_group("enemy") and body.has_method("add_ink_blot"):
			var sm_a := get_node_or_null("/root/SceneManager")
			if sm_a != null and sm_a.has_method("has_run_perk") and (bool(sm_a.call("has_run_perk", "ink_blot_arrows")) or bool(sm_a.call("has_run_perk", "ink_detonation"))):
				body.call("add_ink_blot", 1)
		if scene != null:
			var sp_col := Color(1.0, 0.85, 0.32, 1.0) if is_power_shot else Color(0.68, 1.0, 0.72, 1.0)
			COMBAT_VFX.spawn_hit_sparks(scene, global_position, -direction, sp_col, 8 if is_power_shot else 5, 0.36 if is_power_shot else 0.25)
		if body.is_in_group("enemy") and is_power_shot:
			COMBAT_VFX.hitstop(get_tree(), 0.036, 0.16)

		if pierce_count > 0:
			pierce_count -= 1
			return
		has_hit = true
		queue_free()
		return

	if body is StaticBody2D or body is TileMapLayer:
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_material_impact"):
			am.call("play_material_impact", "stone", is_power_shot)
		has_hit = true
		if scene != null:
			COMBAT_VFX.spawn_hit_sparks(scene, global_position, -direction, Color(0.85, 0.85, 0.75, 0.85), 4, 0.18)
		queue_free()


func _on_lifetime_timeout() -> void:
	if not has_hit and is_inside_tree():
		has_hit = true
		queue_free()
