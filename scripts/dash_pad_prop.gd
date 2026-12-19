extends Area2D
## Sketch Dash Pad: launches the player across lanes with a 1.2s speed burst (3s cooldown).

const FLOATING_DAMAGE := preload("res://scripts/floating_damage.gd")
const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")

@export var boost_direction: Vector2 = Vector2.RIGHT
@export var cooldown_seconds: float = 3.0

var _cd_timer: float = 0.0
@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D


func _ready() -> void:
	monitoring = true
	monitorable = false
	if is_instance_valid(sprite):
		sprite.rotation = boost_direction.angle()
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _cd_timer > 0.0:
		_cd_timer = maxf(_cd_timer - delta, 0.0)
		if is_instance_valid(sprite):
			sprite.modulate = Color(0.55, 0.55, 0.62, 0.5) if _cd_timer > 0.0 else Color("#F4D03F")


func _on_body_entered(body: Node2D) -> void:
	if _cd_timer > 0.0 or not is_instance_valid(body) or not body.is_in_group("player"):
		return
	_cd_timer = cooldown_seconds
	var dir := boost_direction.normalized() if boost_direction.length_squared() > 0.01 else Vector2.RIGHT
	if body.has_method("apply_external_impulse"):
		body.call("apply_external_impulse", dir * 420.0)
	var scene := get_tree().current_scene if is_inside_tree() else null
	if scene != null:
		COMBAT_VFX.spawn_hit_sparks(scene, global_position, dir, Color("#F4D03F"), 8, 0.45)
		FLOATING_DAMAGE.spawn(scene, global_position + Vector2(0.0, -24.0), "DASH BOOST!", Color("#F4D03F"), 14)
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_dash_whoosh"):
		am.call("play_dash_whoosh")
