extends "res://scripts/enemy_base.gd"
## Ink Blotter: medium-range area-denial caster that paints capped timed ink puddles (max 2).

const BODY_TEX: Texture2D = preload("res://assets/PNG/Double (128px)/Characters/green_character.png")
const DMG_SHADER: Shader = preload("res://resources/player_damage.gdshader")

@export var move_speed: float = 104.0
@export var preferred_min_dist: float = 200.0
@export var preferred_max_dist: float = 340.0
@export var cast_cooldown: float = 2.8

var _cast_cd: float = 1.1
var _windup_timer: float = 0.0
var _is_casting: bool = false
var _pending_target_pos: Vector2 = Vector2.ZERO
var _active_puddles: Array[Node] = []


func _ready() -> void:
	max_health = 90
	add_to_group("enemies")
	add_to_group("enemy")
	_init_health()
	_setup_visuals()
	_setup_damage_shader()


func _setup_visuals() -> void:
	if not is_instance_valid(body_sprite):
		var col := CollisionShape2D.new()
		var circ := CircleShape2D.new()
		circ.radius = 20.0
		col.shape = circ
		add_child(col)

		var spr := Sprite2D.new()
		spr.name = "BodySprite"
		spr.texture = BODY_TEX
		spr.modulate = Color(0.55, 0.42, 0.92, 1.0)
		var mat := ShaderMaterial.new()
		mat.shader = DMG_SHADER
		spr.material = mat
		add_child(spr)
		body_sprite = spr
		_base_body_scale = spr.scale


func _physics_process(delta: float) -> void:
	if is_dead or not _network_can_simulate():
		return
	var mm := get_node_or_null("/root/ModMenu")
	if mm != null and bool(mm.get("ai_freeze")):
		velocity = Vector2.ZERO
		return

	_process_standard_knockback(delta)
	if update_stagger(delta):
		velocity = knockback_velocity
		move_and_slide()
		return

	_cast_cd = maxf(_cast_cd - delta, 0.0)
	var player := _find_living_player()
	if not is_instance_valid(player):
		velocity = knockback_velocity
		move_and_slide()
		return

	var to_p := player.global_position - global_position
	var dist := to_p.length()
	var dir := to_p / dist if dist > 0.001 else Vector2.RIGHT

	if _is_casting:
		_windup_timer -= delta
		velocity = knockback_velocity
		move_and_slide()
		if _windup_timer <= 0.0:
			_is_casting = false
			_cast_cd = cast_cooldown
			_spawn_ink_puddle(_pending_target_pos)
		return

	if dist <= preferred_max_dist + 40.0 and _cast_cd <= 0.0:
		_is_casting = true
		_windup_timer = 0.45
		_pending_target_pos = player.global_position
		show_telegraph_glint(Color("#7B4AE2"), "!")
		show_aim_telegraph(global_position, _pending_target_pos, 0.42, Color("#7B4AE2"))
		return

	var move_v := Vector2.ZERO
	if dist > preferred_max_dist:
		move_v = dir * move_speed
	elif dist < preferred_min_dist:
		move_v = -dir * move_speed * 0.85
	else:
		move_v = Vector2(-dir.y, dir.x) * move_speed * 0.55
	velocity = move_v + knockback_velocity
	move_and_slide()


func _spawn_ink_puddle(pos: Vector2) -> void:
	var scene := get_tree().current_scene if is_inside_tree() else null
	if scene == null:
		return
	AudioManager.play_sfx("ink_blotter_cast")

	# Clean dead refs & cap at 2 active puddles per Ink Blotter
	var alive: Array[Node] = []
	for p in _active_puddles:
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			alive.append(p)
	_active_puddles = alive
	while _active_puddles.size() >= 2:
		var oldest: Node = _active_puddles.pop_front()
		if is_instance_valid(oldest):
			oldest.queue_free()

	var puddle := Area2D.new()
	puddle.name = "InkPuddle"
	puddle.global_position = pos
	puddle.z_index = -5
	puddle.monitoring = true
	puddle.monitorable = false

	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 52.0
	shape.shape = c
	puddle.add_child(shape)

	var poly := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(20):
		var a := float(i) / 20.0 * TAU
		pts.append(Vector2.RIGHT.rotated(a) * 52.0)
	poly.polygon = pts
	poly.color = Color(0.48, 0.29, 0.88, 0.35)
	puddle.add_child(poly)

	scene.call_deferred("add_child", puddle)
	_active_puddles.append(puddle)

	var tick_timer := Timer.new()
	tick_timer.wait_time = 0.65
	tick_timer.autostart = true
	puddle.add_child(tick_timer)
	tick_timer.timeout.connect(func() -> void:
		if not is_instance_valid(puddle) or not puddle.is_inside_tree():
			return
		for b in puddle.get_overlapping_bodies():
			if is_instance_valid(b) and b.is_in_group("player") and b.has_method("take_damage"):
				b.call("take_damage", 8, null, false, false)
	)

	var life := get_tree().create_timer(4.5)
	life.timeout.connect(func() -> void:
		if is_instance_valid(puddle):
			puddle.queue_free()
	)


func take_damage(amount: int, attacker: Node2D = null) -> void:
	if is_dead:
		return
	var dmg_info := compute_incoming_damage(amount, attacker)
	var final_damage := int(dmg_info["damage"])
	var is_crit := bool(dmg_info["is_crit"])
	current_health = maxi(current_health - final_damage, 0)
	_play_damage_flash()
	_on_enemy_damaged(final_damage, is_crit)
	_apply_knockback(attacker, 0.9)
	if current_health <= 0:
		_die()


func _die() -> void:
	if is_dead:
		return
	is_dead = true
	set_physics_process(false)
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	_on_enemy_died()
	queue_free()
