extends Area2D

signal exit_entered(player_node: Node2D)

@export var target_scene_path: String = ""
@export var floor_clear_heal: int = 25
@export var auto_change_scene: bool = true
@export var room_modifier: String = ""

var _triggered: bool = false
var _elapsed: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var prompt_label: Label = $PromptLabel
@onready var glow_ring: Polygon2D = $GlowRing


func _ready() -> void:
	add_to_group("level_exits")
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_elapsed += delta
	var pulse := 0.5 + 0.5 * sin(_elapsed * 4.0)
	if is_instance_valid(glow_ring):
		glow_ring.modulate.a = 0.25 + 0.35 * pulse
		glow_ring.scale = Vector2.ONE * (0.95 + 0.08 * pulse)
	if is_instance_valid(prompt_label):
		prompt_label.position.y = -52.0 - 4.0 * pulse


func configure_branch(mod_id: String, title_text: String, badge_color: Color) -> void:
	room_modifier = mod_id
	if is_instance_valid(prompt_label):
		prompt_label.text = title_text
		prompt_label.modulate = badge_color
	if is_instance_valid(glow_ring):
		glow_ring.color = Color(badge_color.r, badge_color.g, badge_color.b, 0.45)
	if is_instance_valid(sprite):
		sprite.modulate = badge_color.lightened(0.28)


func _on_body_entered(body: Node2D) -> void:
	if _triggered or not is_instance_valid(body):
		return
	if not body.is_in_group("player"):
		return
	if body.get("is_dead") == true:
		return
	if target_scene_path.is_empty():
		return

	_triggered = true
	for ex in get_tree().get_nodes_in_group("level_exits"):
		if is_instance_valid(ex):
			ex.set("_triggered", true)
			ex.set_deferred("monitoring", false)
	if not room_modifier.is_empty() and SceneManager != null:
		SceneManager.run_state["next_room_modifier"] = room_modifier
	if body.has_method("heal") and floor_clear_heal > 0:
		body.call("heal", floor_clear_heal)
	AudioManager.play_sfx("portal_unlock")
	AudioManager.play_haptic_pattern([25, 30, 45])
	exit_entered.emit(body)
	if auto_change_scene:
		SceneManager.call_deferred("change_scene", target_scene_path)
