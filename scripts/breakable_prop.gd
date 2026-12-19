extends StaticBody2D

const FLOATING_DAMAGE := preload("res://scripts/floating_damage.gd")
const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")
const CURRENCY_SCRIPT := preload("res://scripts/currency_pickup.gd")
const HEALTH_PICKUP_SCENE: PackedScene = preload("res://scenes/health_pickup.tscn")

@export var max_health: int = 30
@export var drop_health_chance: float = 0.5
@export var prop_texture: Texture2D
@export_enum("crate", "barrels", "pillar") var cover_variant: String = "crate"

var current_health: int = 30
var is_broken: bool = false

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	add_to_group("breakable")
	if prop_texture == null and is_instance_valid(sprite):
		match cover_variant:
			"barrels":
				prop_texture = load("res://assets/PNG/Double (128px)/barrels.png") as Texture2D
				max_health = maxi(max_health, 40)
			"pillar":
				prop_texture = load("res://assets/PNG/Double (128px)/wall_damaged.png") as Texture2D
				max_health = maxi(max_health, 65)
	current_health = maxi(max_health, 1)
	if prop_texture != null and is_instance_valid(sprite):
		sprite.texture = prop_texture


func take_damage(amount: int, _attacker: Node2D = null) -> void:
	if is_broken or amount <= 0:
		return

	current_health = maxi(current_health - amount, 0)
	var scene := get_tree().current_scene
	if scene != null:
		FLOATING_DAMAGE.spawn(scene, global_position, str(amount), Color(0.95, 0.85, 0.65, 1.0), 14)

	if is_instance_valid(sprite):
		var tween := create_tween()
		sprite.modulate = Color(1.0, 0.45, 0.45, 1.0)
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.14)

	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("play_material_impact"):
		audio_manager.call("play_material_impact", "wood")

	if current_health <= 0:
		_shatter()


func _shatter() -> void:
	if is_broken:
		return
	is_broken = true
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("play_crate_break"):
		audio_manager.call("play_crate_break")
	var scene := get_tree().current_scene if is_inside_tree() else null
	if scene != null:
		COMBAT_VFX.spawn_hit_sparks(scene, global_position, Vector2.UP, Color(0.85, 0.65, 0.38, 1.0), 8, 0.38)

	if randf() <= drop_health_chance:
		call_deferred("_spawn_drop_deferred")
	call_deferred("_spawn_coin_deferred")

	queue_free()


func _spawn_coin_deferred() -> void:
	var target_parent: Node = get_tree().current_scene if is_inside_tree() else null
	if target_parent == null:
		return
	var coin := Area2D.new()
	coin.set_script(CURRENCY_SCRIPT)
	coin.call("configure", "gold", randi_range(6, 12))
	target_parent.add_child(coin)
	coin.global_position = global_position + Vector2(randf_range(-14.0, 14.0), randf_range(-14.0, 14.0))


func _spawn_drop_deferred() -> void:
	var target_parent: Node = get_tree().current_scene
	if target_parent == null:
		target_parent = get_tree().root
	if target_parent == null:
		return
	var pickup := HEALTH_PICKUP_SCENE.instantiate() as Node2D
	if pickup == null:
		return
	target_parent.add_child(pickup)
	pickup.global_position = global_position
