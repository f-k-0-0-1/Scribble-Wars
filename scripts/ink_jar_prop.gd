extends StaticBody2D
## Breakable Ink Jar: shatters on hit into a 4s player-friendly ink pool that applies Ink Blot stacks to enemies.

const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")
const FLOATING_DAMAGE := preload("res://scripts/floating_damage.gd")
const JAR_TEX: Texture2D = preload("res://assets/PNG/Double (128px)/barrel.png")

@export var max_health: int = 20
var current_health: int = 20
var is_broken: bool = false

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	add_to_group("breakable")
	current_health = maxi(max_health, 1)
	if is_instance_valid(sprite):
		sprite.texture = JAR_TEX
		sprite.modulate = Color(0.32, 0.48, 0.96, 1.0)


func take_damage(amount: int, _attacker: Node2D = null) -> void:
	if is_broken or amount <= 0:
		return
	current_health = maxi(current_health - amount, 0)
	if current_health <= 0:
		_shatter()


func _shatter() -> void:
	if is_broken:
		return
	is_broken = true
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	var scene := get_tree().current_scene if is_inside_tree() else null
	if scene != null:
		COMBAT_VFX.spawn_explosion_blast(scene, global_position, 110.0, Color("#2D6CDF"))
		FLOATING_DAMAGE.spawn(scene, global_position + Vector2(0.0, -24.0), "INK SPLASH!", Color("#2D6CDF"), 16)
		call_deferred("_spawn_ink_pool", scene)
	queue_free()


func _spawn_ink_pool(scene: Node) -> void:
	if not is_instance_valid(scene):
		return
	var pool := Area2D.new()
	pool.name = "FriendlyInkPool"
	pool.global_position = global_position
	pool.z_index = -5
	pool.monitoring = true
	pool.monitorable = false

	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 74.0
	shape.shape = c
	pool.add_child(shape)

	var poly := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(24):
		var a := float(i) / 24.0 * TAU
		pts.append(Vector2.RIGHT.rotated(a) * 74.0)
	poly.polygon = pts
	poly.color = Color(0.18, 0.42, 0.88, 0.34)
	pool.add_child(poly)
	scene.add_child(pool)

	var tick := Timer.new()
	tick.wait_time = 0.65
	tick.autostart = true
	pool.add_child(tick)
	tick.timeout.connect(func() -> void:
		if not is_instance_valid(pool):
			return
		for b in pool.get_overlapping_bodies():
			if is_instance_valid(b) and b.is_in_group("enemy") and b.has_method("add_ink_blot"):
				b.call("add_ink_blot", 2)
	)
	var life := pool.get_tree().create_timer(4.0)
	life.timeout.connect(func() -> void:
		if is_instance_valid(pool):
			pool.queue_free()
	)
