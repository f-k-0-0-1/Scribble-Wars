class_name MeleeWeapon
extends "res://scripts/equipment.gd"

const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")

@export_group("Combo Damage")
@export var damage: int = 20
@export var attack_2_damage: int = 26
@export var attack_3_damage: int = 35
@export var finisher_camera_shake: float = 4.5

@onready var hitbox: Area2D = $GripPivot/Hitbox

var hit_targets: Array[Node2D] = []
var current_combo_step: int = 1
var _base_damage: int = 20


func _ready() -> void:
	super._ready()

	_base_damage = damage
	current_combo_step = 1

	hitbox.monitoring = false

	if not hitbox.body_entered.is_connected(_on_hitbox_body_entered):
		hitbox.body_entered.connect(_on_hitbox_body_entered)


func set_combo_step(step: int) -> void:
	current_combo_step = clampi(step, 1, 3)

	match current_combo_step:
		1:
			damage = _base_damage
		2:
			damage = attack_2_damage
		3:
			damage = attack_3_damage


func begin_damage() -> void:
	hit_targets.clear()
	hitbox.set_deferred("monitoring", true)
	var wielder := _get_wielder()
	var scene := get_tree().current_scene if is_inside_tree() else null
	if is_instance_valid(wielder) and scene != null:
		var facing: Variant = wielder.get("facing_direction")
		var dir: Vector2 = facing if facing is Vector2 else Vector2.RIGHT
		var arc_color := (
			Color(1.0, 0.65, 0.25, 0.78)
			if current_combo_step >= 3
			else Color(0.95, 0.96, 1.0, 0.62)
		)
		var rad := 62.0 if item_name == "Spear" else 52.0
		var span := 55.0 if item_name == "Spear" else 115.0
		COMBAT_VFX.spawn_slash_arc(scene, wielder.global_position, dir, arc_color, rad, span)


func end_damage() -> void:
	hitbox.set_deferred("monitoring", false)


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

	body.call("take_damage", damage, wielder)

	var scene := get_tree().current_scene
	if scene != null:
		var is_finisher := current_combo_step >= 3
		var spark_color := (
			Color(1.0, 0.52, 0.18, 1.0)
			if is_finisher and body.is_in_group("enemy")
			else (Color(1.0, 0.92, 0.45, 1.0) if body.is_in_group("enemy") else Color(0.9, 0.78, 0.52, 1.0))
		)
		COMBAT_VFX.spawn_hit_sparks(
			scene,
			impact_pos,
			impact_dir,
			spark_color,
			10 if is_finisher else 6,
			0.45 if is_finisher else 0.30
		)

	if body.is_in_group("enemy"):
		COMBAT_VFX.hitstop(get_tree(), 0.052 if current_combo_step >= 3 else 0.026, 0.14)

	if is_instance_valid(wielder) and wielder.has_method("add_camera_shake"):
		var shake := finisher_camera_shake if current_combo_step >= 3 else (2.5 if current_combo_step == 2 else 1.7)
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
	super.stop_action()
