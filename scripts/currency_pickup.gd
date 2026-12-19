extends Area2D
## Magnetic Coin (Gold) or Ink Shard pickup for in-dungeon economy.

const FLOATING_DAMAGE := preload("res://scripts/floating_damage.gd")
const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")
const HUD_FONT: Font = preload("res://fonts/EightBitDragon-anqx.ttf")

@export var currency_type: String = "gold" # "gold" or "shard"
@export var amount: int = 10
@export var magnet_radius: float = 140.0
@export var magnet_speed: float = 340.0

var _collected: bool = false
var _bob_phase: float = 0.0
var _visual: Node2D = null


func _ready() -> void:
	add_to_group("currency_pickups")
	_bob_phase = randf() * TAU
	monitoring = true
	monitorable = false
	_setup_visuals()
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func configure(p_type: String, p_amount: int) -> void:
	currency_type = p_type.to_lower()
	amount = maxi(p_amount, 1)
	if is_node_ready():
		_refresh_visual_style()


func _setup_visuals() -> void:
	if is_instance_valid(_visual):
		return
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 22.0
	shape.shape = c
	add_child(shape)

	_visual = Node2D.new()
	add_child(_visual)

	var poly := Polygon2D.new()
	poly.name = "GemPoly"
	_visual.add_child(poly)

	var rim := Line2D.new()
	rim.name = "GemRim"
	rim.width = 2.0
	rim.closed = true
	_visual.add_child(rim)
	_refresh_visual_style()


func _refresh_visual_style() -> void:
	if not is_instance_valid(_visual):
		return
	var poly := _visual.get_node_or_null("GemPoly") as Polygon2D
	var rim := _visual.get_node_or_null("GemRim") as Line2D
	if poly == null or rim == null:
		return
	var pts: PackedVector2Array
	if currency_type == "shard":
		pts = PackedVector2Array([
			Vector2(0.0, -10.0), Vector2(7.5, 0.0),
			Vector2(0.0, 10.0), Vector2(-7.5, 0.0),
		])
		poly.color = Color(0.32, 0.94, 1.0, 0.95)
		rim.default_color = Color(0.92, 0.98, 1.0, 0.95)
	else:
		pts = PackedVector2Array([
			Vector2(-7.0, -5.0), Vector2(0.0, -8.5), Vector2(7.0, -5.0),
			Vector2(7.0, 5.0), Vector2(0.0, 8.5), Vector2(-7.0, 5.0),
		])
		poly.color = Color(1.0, 0.84, 0.22, 0.96)
		rim.default_color = Color(0.45, 0.28, 0.05, 0.95)
	poly.polygon = pts
	rim.points = pts


func _physics_process(delta: float) -> void:
	if _collected or not is_inside_tree():
		return
	_bob_phase += delta * 5.0
	if is_instance_valid(_visual):
		_visual.position.y = sin(_bob_phase) * 3.0

	var p := get_tree().get_first_node_in_group("player") as Node2D
	if not is_instance_valid(p) or p.get("is_dead") == true:
		return
	var to_p := p.global_position - global_position
	var dist := to_p.length()
	var mag_active := p.get("_magnet_timer") != null and float(p.get("_magnet_timer")) > 0.0
	var eff_rad := 3000.0 if mag_active else magnet_radius
	var eff_spd := 720.0 if mag_active else magnet_speed
	if dist <= 26.0:
		_collect(p)
	elif dist <= eff_rad and dist > 0.001:
		var pull := lerpf(0.45, 1.0, 1.0 - dist / eff_rad)
		global_position += (to_p / dist) * eff_spd * pull * delta


func _on_body_entered(body: Node2D) -> void:
	if _collected or not is_instance_valid(body) or not body.is_in_group("player"):
		return
	_collect(body)


func _collect(player_node: Node2D) -> void:
	if _collected:
		return
	_collected = true
	var scene := get_tree().current_scene
	if scene != null:
		if currency_type == "shard":
			var final_shards := amount
			if scene.has_method("add_run_shards"):
				final_shards = int(scene.call("add_run_shards", amount))
			FLOATING_DAMAGE.spawn(scene, global_position, "+%d SHARDS" % final_shards, Color(0.35, 0.96, 1.0, 1.0), 15)
			COMBAT_VFX.spawn_hit_sparks(scene, global_position, Vector2.UP, Color(0.38, 0.96, 1.0, 1.0), 6, 0.25)
		else:
			var final_gold := amount
			if scene.has_method("add_run_gold"):
				final_gold = int(scene.call("add_run_gold", amount))
			FLOATING_DAMAGE.spawn(scene, global_position, "+%d GOLD" % final_gold, Color(1.0, 0.86, 0.25, 1.0), 14)
			COMBAT_VFX.spawn_hit_sparks(scene, global_position, Vector2.UP, Color(1.0, 0.86, 0.25, 1.0), 5, 0.22)

	if currency_type == "shard":
		AudioManager.play_sfx("shard_pickup")
		AudioManager.play_haptic(14)
	else:
		var streak: int = 0
		if scene != null and scene.get("_combo_count") != null:
			streak = int(scene.get("_combo_count"))
		var pitch_ramp: float = clampf(0.98 + float(mini(streak, 12)) * 0.022, 0.98, 1.25)
		AudioManager.play_sfx("currency_pickup", pitch_ramp)
		AudioManager.play_haptic(10)

	queue_free()
