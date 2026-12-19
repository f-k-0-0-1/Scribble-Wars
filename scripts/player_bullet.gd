extends Area2D

const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")

@export var speed: float = 960.0
@export var damage: int = 19
@export var lifetime: float = 1.6
@export var sprite_rotation_offset_degrees: float = 0.0
@export var bounces_remaining: int = 0
@export var is_overcharged: bool = false

var direction: Vector2 = Vector2.RIGHT
var shooter: Node2D
var has_hit: bool = false
var _trail: Line2D = null
var _hit_bodies: Array[Node2D] = []


func _ready() -> void:
	add_to_group("player_projectiles")
	var col := Color(1.0, 0.86, 0.28, 0.88) if is_overcharged else Color(0.45, 0.95, 1.0, 0.65)
	_trail = COMBAT_VFX.create_trail(self, col, 8.5 if is_overcharged else 6.0)
	if is_overcharged:
		modulate = Color(1.0, 0.88, 0.3, 1.0)
		scale = Vector2(1.25, 1.25)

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
	COMBAT_VFX.update_trail(_trail, global_position, 9 if is_overcharged else 7)


func _on_body_entered(body: Node2D) -> void:
	if has_hit or not is_instance_valid(body) or _hit_bodies.has(body):
		return

	var valid_shooter: Node2D = shooter if is_instance_valid(shooter) else null
	if (valid_shooter != null and body == valid_shooter) or body.is_in_group("player"):
		return

	var scene := get_tree().current_scene
	if body.is_in_group("enemy") or body.is_in_group("breakable"):
		_hit_bodies.append(body)
		if body.has_method("take_damage"):
			body.call("take_damage", damage, valid_shooter)
		if body.is_in_group("enemy") and body.has_method("add_ink_blot"):
			var sm_b := get_node_or_null("/root/SceneManager")
			if sm_b != null and sm_b.has_method("has_run_perk") and (bool(sm_b.call("has_run_perk", "ink_blot_arrows")) or bool(sm_b.call("has_run_perk", "ink_detonation"))):
				body.call("add_ink_blot", 1)
		if scene != null:
			var spark_color := (
				Color(1.0, 0.86, 0.25, 1.0)
				if is_overcharged
				else (Color(0.45, 0.96, 1.0, 1.0) if body.is_in_group("enemy") else Color(0.95, 0.82, 0.55, 1.0))
			)
			COMBAT_VFX.spawn_hit_sparks(scene, global_position, -direction, spark_color, 9 if is_overcharged else 7, 0.42 if is_overcharged else 0.34)
		if body.is_in_group("enemy"):
			COMBAT_VFX.hitstop(get_tree(), 0.036 if is_overcharged else 0.024, 0.20)

		if bounces_remaining > 0:
			bounces_remaining -= 1
			direction = _pick_ricochet_direction(body)
			rotation = direction.angle() + deg_to_rad(sprite_rotation_offset_degrees)
			global_position += direction * 12.0
			return

		has_hit = true
		queue_free()
		return

	if body is StaticBody2D or body is TileMapLayer:
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_material_impact"):
			am.call("play_material_impact", "stone", is_overcharged)
		if bounces_remaining > 0:
			bounces_remaining -= 1
			direction = _bounce_off_wall_normal()
			rotation = direction.angle() + deg_to_rad(sprite_rotation_offset_degrees)
			global_position += direction * 12.0
			if scene != null:
				COMBAT_VFX.spawn_hit_sparks(scene, global_position, direction, Color(1.0, 0.9, 0.5, 0.9), 4, 0.22)
			return
		has_hit = true
		if scene != null:
			COMBAT_VFX.spawn_hit_sparks(scene, global_position, -direction, Color(1.0, 0.9, 0.6, 0.9), 4, 0.2)
		queue_free()


func _pick_ricochet_direction(ignored_body: Node2D) -> Vector2:
	var best_enemy: Node2D = null
	var best_dist := 340.0
	for cand in get_tree().get_nodes_in_group("enemy"):
		if not cand is Node2D or cand == ignored_body or _hit_bodies.has(cand):
			continue
		if cand.is_queued_for_deletion() or cand.get("is_dead") == true:
			continue
		var d := global_position.distance_to((cand as Node2D).global_position)
		if d < best_dist:
			best_dist = d
			best_enemy = cand as Node2D
	if is_instance_valid(best_enemy):
		var to_next := best_enemy.global_position - global_position
		if to_next.length_squared() > 0.001:
			return to_next.normalized()
	return (-direction).rotated(randf_range(-0.4, 0.4))


func _bounce_off_wall_normal() -> Vector2:
	var space := get_world_2d().direct_space_state
	if space != null:
		var query := PhysicsRayQueryParameters2D.create(
			global_position - direction * 20.0,
			global_position + direction * 20.0,
			collision_mask
		)
		query.collide_with_bodies = true
		query.collide_with_areas = false
		var res := space.intersect_ray(query)
		if not res.is_empty():
			var n: Vector2 = res.get("normal", -direction)
			if n.length_squared() > 0.001:
				return direction.bounce(n.normalized()).normalized()
	return -direction


func _on_lifetime_timeout() -> void:
	if not has_hit and is_inside_tree():
		has_hit = true
		queue_free()
