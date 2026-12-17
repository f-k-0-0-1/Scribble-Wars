extends Area2D

@export var heal_amount: int = 25
@export var bob_amplitude: float = 4.0
@export var bob_speed: float = 3.5

var _elapsed: float = 0.0
var _collected: bool = false

@onready var visual: Node2D = $Visual


func _ready() -> void:
	add_to_group("pickups")
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_elapsed += delta
	if is_instance_valid(visual):
		visual.position.y = sin(_elapsed * bob_speed) * bob_amplitude


func _on_body_entered(body: Node2D) -> void:
	if _collected or not is_instance_valid(body):
		return
	if not body.is_in_group("player"):
		return
	if body.get("is_dead") == true:
		return

	var current_hp: Variant = body.get("current_health")
	var max_hp: Variant = body.get("max_health")
	if current_hp != null and max_hp != null and int(current_hp) >= int(max_hp):
		return

	_collected = true
	if body.has_method("heal"):
		body.call("heal", heal_amount)
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("play_heal_chime"):
		audio_manager.call("play_heal_chime")
	elif audio_manager != null and audio_manager.has_method("play_button_click"):
		audio_manager.call("play_button_click")
	queue_free()
