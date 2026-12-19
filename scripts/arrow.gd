
extends Area2D

const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")

@export var speed: float = 450.0
@export var damage: int = 10
@export var reflected_damage: int = 30
@export var lifetime: float = 10.0

# Assumes the arrow artwork points right at zero rotation.
@export var sprite_rotation_offset_degrees: float = 0.0

var direction: Vector2 = Vector2.RIGHT
var shooter: Node2D
var has_hit: bool = false
var is_reflected: bool = false

@onready var arrow_swoosh_player: AudioStreamPlayer2D = (
	$ArrowSwooshPlayer
)


func _ready() -> void:
	add_to_group("enemy_projectiles")

	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

	if lifetime > 0.0:
		get_tree().create_timer(lifetime).timeout.connect(
			_on_lifetime_timeout,
			CONNECT_ONE_SHOT
		)


func launch(
	start_position: Vector2,
	target_position: Vector2,
	source: Node2D
) -> void:
	global_position = start_position
	shooter = source

	var aim_direction := target_position - start_position
	if aim_direction.length_squared() > 0.001:
		direction = aim_direction.normalized()

	rotation = (
		direction.angle()
		+ deg_to_rad(sprite_rotation_offset_degrees)
	)

	# Play the swoosh from the arrow's 2D world position.
	if (
		is_instance_valid(arrow_swoosh_player)
		and arrow_swoosh_player.stream != null
	):
		arrow_swoosh_player.play()


func _physics_process(delta: float) -> void:
	if has_hit:
		return

	global_position += direction * speed * delta


func block_by_shield() -> void:
	if has_hit or is_reflected:
		return

	has_hit = true
	queue_free()


func reflect_by_shield(reflector: Node2D) -> void:
	if has_hit or is_reflected:
		return

	is_reflected = true
	remove_from_group("enemy_projectiles")
	if is_instance_valid(shooter):
		var back_dir := shooter.global_position - global_position
		if back_dir.length_squared() > 0.001:
			direction = back_dir.normalized()
		else:
			direction = -direction
	else:
		direction = -direction
	shooter = reflector
	speed *= 1.35
	rotation = direction.angle() + deg_to_rad(sprite_rotation_offset_degrees)
	modulate = Color(0.45, 0.95, 1.0, 1.0)


func _on_area_entered(area: Area2D) -> void:
	if has_hit or is_reflected:
		return

	if area.is_in_group("shield_hitboxes"):
		# Let the shield handle the collision and decide
		# whether blocking is currently active.
		var shield := area.get_parent()

		if shield and shield.has_method("_on_shield_area_entered"):
			shield._on_shield_area_entered(self)

		return


func _on_body_entered(body: Node2D) -> void:
	if has_hit or not is_instance_valid(body):
		return

	var valid_shooter: Node2D = shooter if is_instance_valid(shooter) else null
	if valid_shooter != null and body == valid_shooter:
		return

	var scene := get_tree().current_scene
	if is_reflected:
		if body.is_in_group("enemy") or body.is_in_group("breakable"):
			has_hit = true
			if body.has_method("take_damage"):
				body.take_damage(reflected_damage, valid_shooter)
			if scene != null:
				COMBAT_VFX.spawn_hit_sparks(scene, global_position, -direction, Color(0.45, 0.95, 1.0, 1.0), 8, 0.36)
			queue_free()
			return
	elif body.is_in_group("hazards"):
		has_hit = true
		if body.has_method("take_damage"):
			body.take_damage(damage, valid_shooter)
		queue_free()
		return
	elif body.is_in_group("player"):
		has_hit = true

		if body.has_method("take_damage"):
			body.take_damage(damage, valid_shooter)

		queue_free()
		return

	# Destroy the arrow when it hits a solid wall.
	if body is StaticBody2D or body is TileMapLayer:
		has_hit = true
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_material_impact"):
			am.call("play_material_impact", "stone")
		if scene != null:
			COMBAT_VFX.spawn_hit_sparks(scene, global_position, -direction, Color(0.95, 0.85, 0.6, 0.85), 4, 0.18)
		queue_free()


func _on_lifetime_timeout() -> void:
	if not has_hit and is_inside_tree():
		has_hit = true
		queue_free()
