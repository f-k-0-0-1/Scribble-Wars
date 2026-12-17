class_name Equipment
extends Node2D

@export var item_name: String = "Equipment"
@export var weapon_icon: Texture2D
@export var action_label: String = "ATTACK"
@export var button_tint: Color = Color.WHITE
@export var lunge_speed: float = 0.0
@export_range(1, 3, 1) var max_combo_steps: int = 3
@export var aim_lock_range_override: float = 0.0

@onready var animation_player: AnimationPlayer = get_node_or_null("AnimationPlayer")

var resting_position: Vector2
var resting_rotation: float
var resting_scale: Vector2


func _ready() -> void:
	resting_position = position
	resting_rotation = rotation
	resting_scale = scale

	reset_pose()


func get_effective_aim_range(default_range: float) -> float:
	return aim_lock_range_override if aim_lock_range_override > 0.0 else default_range


func play_action(action: String) -> void:
	if animation_player == null:
		return

	if animation_player.has_animation(action):
		animation_player.play(action)


func play_slash_sound() -> void:
	AudioManager.play_sword_slash()


func play_spear_thrust_sound() -> void:
	AudioManager.play_spear_thrust()


func play_axe_spin_sound() -> void:
	AudioManager.play_axe_spin()


func play_bow_shoot_sound() -> void:
	AudioManager.play_arrow_swoosh()


func play_shield_slide_sound() -> void:
	AudioManager.play_shield_slide()


func attack() -> void:
	play_action("attack")


func block() -> void:
	play_action("block")


func stop_action() -> void:
	if animation_player:
		if animation_player.has_animation("RESET"):
			animation_player.play("RESET")
			animation_player.seek(0.0, true)
		animation_player.stop()

	reset_pose()


func reset_pose() -> void:
	position = resting_position
	rotation = resting_rotation
	scale = resting_scale
