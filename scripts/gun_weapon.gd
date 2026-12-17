extends "res://scripts/equipment.gd"

const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")

@export var bullet_scene: PackedScene
@export var bullet_damage: int = 19
@export var bullet_speed: float = 960.0
@export var spread_degrees: float = 2.5
@export var shot_camera_shake: float = 2.4

@onready var muzzle: Marker2D = $GripPivot/Muzzle


func set_combo_step(_step: int) -> void:
	pass


func fire_bullet() -> void:
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("play_gun_shot"):
		audio_manager.call("play_gun_shot")

	if bullet_scene == null:
		return

	var target_parent: Node = get_tree().current_scene
	if target_parent == null:
		target_parent = get_tree().root
	if target_parent == null:
		return

	var wielder := _get_wielder()
	var spawn_pos := muzzle.global_position if is_instance_valid(muzzle) else global_position
	var aim_dir := Vector2.UP.rotated(global_rotation)

	if is_instance_valid(wielder):
		var locked: Variant = wielder.get("locked_target")
		if is_instance_valid(locked) and locked is Node2D:
			var to_target: Vector2 = (locked as Node2D).global_position - spawn_pos
			if to_target.length_squared() > 0.001:
				aim_dir = to_target.normalized()
		else:
			var facing: Variant = wielder.get("facing_direction")
			if facing is Vector2 and (facing as Vector2).length_squared() > 0.001:
				aim_dir = (facing as Vector2).normalized()

	if spread_degrees > 0.0:
		aim_dir = aim_dir.rotated(deg_to_rad(randf_range(-spread_degrees, spread_degrees)))

	var bullet := bullet_scene.instantiate()
	if bullet == null:
		return
	bullet.set("damage", bullet_damage)
	bullet.set("speed", bullet_speed)
	target_parent.add_child(bullet)
	if bullet.has_method("launch"):
		bullet.call("launch", spawn_pos, aim_dir, wielder)

	COMBAT_VFX.spawn_muzzle_flash(target_parent, spawn_pos, aim_dir, Color(1.0, 0.92, 0.55, 1.0))

	if is_instance_valid(wielder) and wielder.has_method("add_camera_shake"):
		wielder.call("add_camera_shake", shot_camera_shake)


func _get_wielder() -> Node2D:
	var current: Node = get_parent()
	while is_instance_valid(current):
		if current.is_in_group("player") and current is Node2D:
			return current as Node2D
		current = current.get_parent()
	return null
