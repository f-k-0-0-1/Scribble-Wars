extends Area2D

const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")

@export var speed: float = 960.0
@export var damage: int = 19
@export var lifetime: float = 1.6
@export var sprite_rotation_offset_degrees: float = 0.0

var direction: Vector2 = Vector2.RIGHT
var shooter: Node2D
var has_hit: bool = false
var _trail: Line2D = null


func _ready() -> void:
	add_to_group("player_projectiles")
	_trail = COMBAT_VFX.create_trail(self, Color(0.45, 0.95, 1.0, 0.65), 6.0)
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
	COMBAT_VFX.update_trail(_trail, global_position, 7)


func _on_body_entered(body: Node2D) -> void:
	if has_hit or not is_instance_valid(body):
		return

	var valid_shooter: Node2D = shooter if is_instance_valid(shooter) else null
	if (valid_shooter != null and body == valid_shooter) or body.is_in_group("player"):
		return

	var scene := get_tree().current_scene
	if body.is_in_group("enemy") or body.is_in_group("breakable"):
		has_hit = true
		if body.has_method("take_damage"):
			body.call("take_damage", damage, valid_shooter)
		if scene != null:
			var spark_color := Color(0.45, 0.96, 1.0, 1.0) if body.is_in_group("enemy") else Color(0.95, 0.82, 0.55, 1.0)
			COMBAT_VFX.spawn_hit_sparks(scene, global_position, -direction, spark_color, 7, 0.34)
		if body.is_in_group("enemy"):
			COMBAT_VFX.hitstop(get_tree(), 0.024, 0.22)
		queue_free()
		return

	if body is StaticBody2D or body is TileMapLayer:
		has_hit = true
		if scene != null:
			COMBAT_VFX.spawn_hit_sparks(scene, global_position, -direction, Color(1.0, 0.9, 0.6, 0.9), 4, 0.2)
		queue_free()


func _on_lifetime_timeout() -> void:
	if not has_hit and is_inside_tree():
		has_hit = true
		queue_free()
