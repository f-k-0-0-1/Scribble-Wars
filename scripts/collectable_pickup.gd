extends Area2D
## Shared tactical collectable for Endless & Daily Doodle maps:
## Doodle Star, Overdrive Ink Vial, Magnet Bookmark, and Shield Scrap.

enum PickupType { DOODLE_STAR, INK_VIAL, MAGNET, SHIELD_SCRAP }

const FLOATING_DAMAGE := preload("res://scripts/floating_damage.gd")
const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")

@export var pickup_type: PickupType = PickupType.DOODLE_STAR

var _collected: bool = false
var _bob_phase: float = 0.0
@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D


func _ready() -> void:
	add_to_group("collectables")
	_bob_phase = randf() * TAU
	set_deferred("monitoring", true)
	set_deferred("monitorable", false)
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _collected or not is_inside_tree():
		return
	_bob_phase += delta * 4.5
	if is_instance_valid(sprite):
		sprite.position.y = sin(_bob_phase) * 4.0
		if pickup_type == PickupType.DOODLE_STAR:
			sprite.rotation += delta * 1.4
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if is_instance_valid(player) and player.get("is_dead") != true:
		var d := global_position.distance_to(player.global_position)
		if d <= 130.0 and d > 4.0:
			global_position = global_position.move_toward(player.global_position, 320.0 * delta)


func _on_body_entered(body: Node2D) -> void:
	if _collected or not is_instance_valid(body) or not body.is_in_group("player") or body.get("is_dead") == true:
		return
	_collected = true
	set_deferred("monitoring", false)
	var scene := get_tree().current_scene
	var msg := ""
	var col := Color("#F4D03F")

	match pickup_type:
		PickupType.DOODLE_STAR:
			msg = "DOODLE STAR! +15 SHARDS"
			col = Color("#F4D03F")
			if scene != null and scene.has_method("add_run_shards"):
				scene.call("add_run_shards", 15)
			if scene != null and scene.has_method("add_doodle_star"):
				scene.call("add_doodle_star")
		PickupType.INK_VIAL:
			msg = "INK VIAL! +25% BURST"
			col = Color("#2D6CDF")
			if body.has_method("add_ink_burst_charge"):
				body.call("add_ink_burst_charge", 25.0)
			var rh: Variant = body.get("right_hand_item")
			if is_instance_valid(rh) and rh.has_method("_finish_reload"):
				rh.call("_finish_reload", true)
		PickupType.MAGNET:
			msg = "MAGNET BOOKMARK (8s)!"
			col = Color("#D9383A")
			if body.has_method("activate_magnet"):
				body.call("activate_magnet", 8.0)
		PickupType.SHIELD_SCRAP:
			msg = "AEGIS PAGE (+1 BARRIER)!"
			col = Color("#F4F1EA")
			if body.has_method("grant_shield_scrap"):
				body.call("grant_shield_scrap")

	if scene != null:
		FLOATING_DAMAGE.spawn(scene, global_position + Vector2(0.0, -24.0), msg, col, 16)
		COMBAT_VFX.spawn_hit_sparks(scene, global_position, Vector2.UP, col, 10, 0.5)
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_heal_chime"):
		am.call("play_heal_chime")
	queue_free()
