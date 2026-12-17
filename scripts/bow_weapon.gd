extends "res://scripts/equipment.gd"

const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")

@export var arrow_scene: PackedScene
@export var arrow_damage: int = 24
@export var arrow_speed: float = 640.0

@onready var bow_with_arrow: Sprite2D = $GripPivot/BowWithArrow
@onready var bow_without_arrow: Sprite2D = $GripPivot/BowWithoutArrow
@onready var muzzle: Marker2D = $GripPivot/Muzzle


func _ready() -> void:
	super._ready()
	_set_arrow_loaded(true)


func set_combo_step(_step: int) -> void:
	pass


func _set_arrow_loaded(loaded: bool) -> void:
	if is_instance_valid(bow_with_arrow):
		bow_with_arrow.visible = loaded
	if is_instance_valid(bow_without_arrow):
		bow_without_arrow.visible = not loaded


func fire_arrow() -> void:
	_set_arrow_loaded(false)
	play_bow_shoot_sound()

	if arrow_scene == null:
		return

	var target_parent: Node = get_tree().current_scene
	if target_parent == null:
		target_parent = get_tree().root
	if target_parent == null:
		return

	var wielder := _get_wielder()
	var aim_dir := Vector2.UP.rotated(global_rotation)
	if is_instance_valid(wielder):
		var locked: Variant = wielder.get("locked_target")
		if is_instance_valid(locked) and locked is Node2D:
			var to_target: Vector2 = (locked as Node2D).global_position - muzzle.global_position
			if to_target.length_squared() > 0.001:
				aim_dir = to_target.normalized()
		else:
			var facing: Variant = wielder.get("facing_direction")
			if facing is Vector2 and (facing as Vector2).length_squared() > 0.001:
				aim_dir = (facing as Vector2).normalized()

	var arrow := arrow_scene.instantiate()
	if arrow == null:
		return
	arrow.set("damage", arrow_damage)
	arrow.set("speed", arrow_speed)
	target_parent.add_child(arrow)
	if arrow.has_method("launch"):
		arrow.call("launch", muzzle.global_position, aim_dir, wielder)

	COMBAT_VFX.spawn_hit_sparks(target_parent, muzzle.global_position, aim_dir, Color(0.65, 1.0, 0.75, 1.0), 4, 0.22)
	if is_instance_valid(wielder) and wielder.has_method("add_camera_shake"):
		wielder.call("add_camera_shake", 1.8)


func reload_arrow() -> void:
	_set_arrow_loaded(true)


func stop_action() -> void:
	_set_arrow_loaded(true)
	super.stop_action()


func _get_wielder() -> Node2D:
	var current: Node = get_parent()
	while is_instance_valid(current):
		if current.is_in_group("player") and current is Node2D:
			return current as Node2D
		current = current.get_parent()
	return null
