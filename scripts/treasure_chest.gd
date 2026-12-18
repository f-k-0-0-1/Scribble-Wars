extends Area2D
## Interactive Treasure Chest placed across dungeon rooms: opens on proximity or hit,
## showering Gold Coins, Ink Shards, and Health Orbs.

const FLOATING_DAMAGE := preload("res://scripts/floating_damage.gd")
const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")
const CURRENCY_SCRIPT := preload("res://scripts/currency_pickup.gd")
const HEALTH_PICKUP_SCENE: PackedScene = preload("res://scenes/health_pickup.tscn")
const CHEST_TEX: Texture2D = preload("res://assets/PNG/Double (128px)/chest.png")
const HUD_FONT: Font = preload("res://fonts/EightBitDragon-anqx.ttf")

@export var gold_reward: int = 35
@export var shard_reward: int = 12

var is_opened: bool = false
var _sprite: Sprite2D = null
var _label: Label = null


func _ready() -> void:
	add_to_group("chests")
	monitoring = true
	monitorable = false
	_setup_visuals()
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _setup_visuals() -> void:
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 48.0
	shape.shape = c
	add_child(shape)

	_sprite = Sprite2D.new()
	_sprite.texture = CHEST_TEX
	_sprite.scale = Vector2(0.55, 0.55)
	add_child(_sprite)

	_label = Label.new()
	_label.text = "CHEST"
	_label.position = Vector2(-24.0, -44.0)
	_label.add_theme_font_override("font", HUD_FONT)
	_label.add_theme_font_size_override("font_size", 11)
	_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28, 1.0))
	_label.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.06, 1.0))
	_label.add_theme_constant_override("outline_size", 3)
	add_child(_label)


func _on_body_entered(body: Node2D) -> void:
	if is_opened or not is_instance_valid(body) or not body.is_in_group("player"):
		return
	open_chest(body)


func open_chest(opener: Node2D = null) -> void:
	if is_opened:
		return
	is_opened = true
	set_deferred("monitoring", false)
	if is_instance_valid(_label):
		_label.visible = false
	if is_instance_valid(_sprite):
		_sprite.modulate = Color(0.65, 0.65, 0.65, 0.82)
		var tw := create_tween()
		_sprite.scale = Vector2(0.68, 0.44)
		tw.tween_property(_sprite, "scale", Vector2(0.55, 0.55), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_wave_fanfare"):
		am.call("play_wave_fanfare")

	var scene := get_tree().current_scene if is_inside_tree() else null
	if scene != null:
		FLOATING_DAMAGE.spawn(scene, global_position + Vector2(0.0, -24.0), "TREASURE!", Color(1.0, 0.86, 0.25, 1.0), 19)
		COMBAT_VFX.spawn_hit_sparks(scene, global_position, Vector2.UP, Color(1.0, 0.86, 0.28, 1.0), 12, 0.55)
		call_deferred("_spawn_loot_deferred", scene)
	if is_instance_valid(opener) and opener.has_method("trigger_camera_zoom_pulse"):
		opener.call("trigger_camera_zoom_pulse", 0.04, 0.14)


func reset_chest() -> void:
	is_opened = false
	set_deferred("monitoring", true)
	if is_instance_valid(_label):
		_label.visible = true
	if is_instance_valid(_sprite):
		_sprite.modulate = Color.WHITE
		_sprite.scale = Vector2(0.55, 0.55)


func _spawn_loot_deferred(scene: Node) -> void:
	if not is_instance_valid(scene):
		return
	for i in range(3):
		var coin := Area2D.new()
		coin.set_script(CURRENCY_SCRIPT)
		coin.call("configure", "gold", maxi(roundi(float(gold_reward) / 3.0), 8))
		scene.add_child(coin)
		var ang := TAU * float(i) / 3.0
		coin.global_position = global_position + Vector2.RIGHT.rotated(ang) * 34.0

	var shard := Area2D.new()
	shard.set_script(CURRENCY_SCRIPT)
	shard.call("configure", "shard", shard_reward)
	scene.add_child(shard)
	shard.global_position = global_position + Vector2(0.0, 32.0)

	var heal_orb := HEALTH_PICKUP_SCENE.instantiate() as Node2D
	if heal_orb != null:
		scene.add_child(heal_orb)
		heal_orb.global_position = global_position + Vector2(0.0, -34.0)
