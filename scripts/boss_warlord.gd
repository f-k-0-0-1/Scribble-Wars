extends "res://scripts/enemy_base.gd"
## AAA Multi-Phase Boss: The Ink Warlord
## Features wall-avoidance whisker steering, Bullrush Wall-Slam punish window,
## Double-Axe Cleave (parryable), Expanding Ink Nova, and Meteor Ink Slam barrage.

signal boss_health_changed(current_hp: int, max_hp: int, stagger_ratio: float, phase: int, boss_name: String)
signal boss_summon_requested(spawn_pos: Vector2)

const BOSS_BODY_TEX: Texture2D = preload("res://assets/PNG/other (128px)/character_squareRed.png")
const BOSS_HAND_TEX: Texture2D = preload("res://assets/PNG/other (128px)/character_handRed.png")
const BOSS_HELMET_TEX: Texture2D = preload("res://assets/PNG/other (128px)/item_helmet.png")
const BOSS_AXE_TEX: Texture2D = preload("res://assets/PNG/Double (128px)/Items/weapon_axe_double.png")
const BOSS_BLAST_TEX: Texture2D = preload("res://assets/PNG/other (128px)/effect_blastLarge.png")
const DAMAGE_SHADER: Shader = preload("res://resources/player_damage.gdshader")
const BULLET_SCENE: PackedScene = preload("res://scenes/GunnerBullet.tscn")

enum BossState {
	CHASE,
	CLEAVE_WINDUP,
	CLEAVE_STRIKE,
	RUSH_WINDUP,
	RUSH_DASH,
	NOVA_WINDUP,
	METEOR_WINDUP,
	RECOVER,
}

@export var boss_title: String = "THE INK WARLORD"
@export var attack_damage: int = 22
@export var move_speed: float = 122.0
@export var charge_speed: float = 580.0
@export var attack_cooldown: float = 1.05

var phase: int = 1
var stagger_meter: float = 0.0
var stagger_threshold: float = 100.0

var _state: BossState = BossState.CHASE
var _state_timer: float = 0.0
var _attack_cd_timer: float = 0.85
var _pattern_idx: int = 0
var _phase2_triggered: bool = false
var _rush_dir: Vector2 = Vector2.RIGHT
var _rush_hit_player: bool = false
var _meteor_targets: Array[Vector2] = []
var _meteor_visuals: Array[Polygon2D] = []
var _steer_query: PhysicsRayQueryParameters2D = null
var _cached_steer_dir: Vector2 = Vector2.RIGHT
var _steer_refresh_msec: int = 0

var _body_pivot: Node2D = null
var _weapon_pivot: Node2D = null
var _axe_sprite: Sprite2D = null
var _crown_sprite: Sprite2D = null
var _aura_ring: Polygon2D = null
var _telegraph_poly: Polygon2D = null
var _nova_sprite: Sprite2D = null


func _init() -> void:
	is_boss = true
	max_health = 680
	knockback_force = 65.0
	knockback_duration = 0.10


func _ready() -> void:
	is_boss = true
	add_to_group("enemy")
	add_to_group("enemies")
	add_to_group("boss")
	_build_visual_rig()
	_init_health()
	_setup_damage_shader()
	emit_signal("boss_health_changed", current_health, max_health, 0.0, phase, boss_title)
	AudioManager.play_sfx("boss_intro_roar")
	AudioManager.play_haptic_pattern([50, 40, 80])


func _exit_tree() -> void:
	_clear_meteor_visuals()


func _build_visual_rig() -> void:
	var shape := CollisionShape2D.new()
	var col := CircleShape2D.new()
	col.radius = 28.0
	shape.shape = col
	add_child(shape)

	_aura_ring = Polygon2D.new()
	_aura_ring.name = "BossAuraRing"
	_aura_ring.z_index = -3
	var ring_pts := PackedVector2Array()
	for i in range(28):
		var a := TAU * float(i) / 28.0
		ring_pts.append(Vector2(cos(a) * 44.0, sin(a) * 28.0 + 16.0))
	_aura_ring.polygon = ring_pts
	_aura_ring.color = Color(0.85, 0.12, 0.18, 0.34)
	add_child(_aura_ring)

	_telegraph_poly = Polygon2D.new()
	_telegraph_poly.name = "BossTelegraph"
	_telegraph_poly.z_index = -2
	_telegraph_poly.visible = false
	_telegraph_poly.color = Color(1.0, 0.18, 0.18, 0.32)
	add_child(_telegraph_poly)

	_nova_sprite = Sprite2D.new()
	_nova_sprite.name = "BossNovaRing"
	_nova_sprite.texture = BOSS_BLAST_TEX
	_nova_sprite.visible = false
	_nova_sprite.z_index = 45
	_nova_sprite.modulate = Color(1.0, 0.32, 0.22, 0.9)
	add_child(_nova_sprite)

	_body_pivot = Node2D.new()
	_body_pivot.name = "BodyPivot"
	add_child(_body_pivot)

	var body := Sprite2D.new()
	body.name = "BodySprite"
	body.texture = BOSS_BODY_TEX
	body.scale = Vector2(0.76, 0.76)
	var mat := ShaderMaterial.new()
	mat.shader = DAMAGE_SHADER
	mat.set_shader_parameter("damage_flash", 0.0)
	body.material = mat
	_body_pivot.add_child(body)
	body_sprite = body
	_base_body_scale = body.scale

	var hand_l := Sprite2D.new()
	hand_l.texture = BOSS_HAND_TEX
	hand_l.scale = Vector2(0.46, 0.46)
	hand_l.position = Vector2(-34.0, 6.0)
	_body_pivot.add_child(hand_l)

	var hand_r := Sprite2D.new()
	hand_r.texture = BOSS_HAND_TEX
	hand_r.scale = Vector2(0.46, 0.46)
	hand_r.position = Vector2(34.0, 6.0)
	_body_pivot.add_child(hand_r)

	_crown_sprite = Sprite2D.new()
	_crown_sprite.texture = BOSS_HELMET_TEX
	_crown_sprite.scale = Vector2(0.58, 0.58)
	_crown_sprite.position = Vector2(0.0, -34.0)
	_crown_sprite.modulate = Color(1.0, 0.78, 0.22, 1.0)
	_crown_sprite.z_index = 4
	_body_pivot.add_child(_crown_sprite)

	_weapon_pivot = Node2D.new()
	_weapon_pivot.name = "WeaponPivot"
	_weapon_pivot.position = Vector2(18.0, 4.0)
	_body_pivot.add_child(_weapon_pivot)

	_axe_sprite = Sprite2D.new()
	_axe_sprite.texture = BOSS_AXE_TEX
	_axe_sprite.scale = Vector2(0.78, 0.78)
	_axe_sprite.position = Vector2(28.0, -14.0)
	_axe_sprite.rotation_degrees = 25.0
	_axe_sprite.z_index = 5
	_weapon_pivot.add_child(_axe_sprite)


func _update_health_bar_transform() -> void:
	# Boss displays its HP and Stagger bar at the top of the HUD instead of an overhead bar.
	if is_instance_valid(_health_bar_anchor):
		_health_bar_anchor.visible = false


func _physics_process(delta: float) -> void:
	if is_dead or not _network_can_simulate():
		return

	if is_instance_valid(_aura_ring):
		var p := 0.28 + 0.14 * sin(float(Time.get_ticks_msec()) * 0.008)
		_aura_ring.color = Color(1.0, 0.18, 0.12, p + (0.16 if phase >= 2 else 0.0))

	if update_stagger(delta):
		velocity = Vector2.ZERO
		emit_signal("boss_health_changed", current_health, max_health, 1.0, phase, boss_title)
		return

	if knockback_timer > 0.0:
		_process_standard_knockback(delta)

	var player := _find_living_player()
	if not is_instance_valid(player):
		velocity = Vector2.ZERO
		return

	_attack_cd_timer = maxf(_attack_cd_timer - delta, 0.0)
	var to_player := player.global_position - global_position
	var dist := to_player.length()
	var dir := to_player.normalized() if dist > 0.001 else Vector2.RIGHT

	if is_instance_valid(_body_pivot) and _state == BossState.CHASE:
		_body_pivot.scale.x = -1.0 if dir.x < -0.05 else 1.0

	match _state:
		BossState.CHASE:
			var speed_now := move_speed * (1.24 if phase >= 2 else 1.0)
			var steer_dir := _compute_steered_dir(dir)
			velocity = steer_dir * speed_now
			move_and_slide()
			if _attack_cd_timer <= 0.0:
				_pick_next_pattern(dist, dir, player)
		BossState.CLEAVE_WINDUP:
			velocity = _compute_steered_dir(dir) * (move_speed * 0.42)
			move_and_slide()
			_state_timer -= delta
			if is_instance_valid(_weapon_pivot):
				_weapon_pivot.rotation_degrees = lerpf(_weapon_pivot.rotation_degrees, -118.0, clampf(delta * 11.0, 0.0, 1.0))
			if _state_timer <= 0.0:
				_execute_cleave_strike(dir)
		BossState.CLEAVE_STRIKE:
			velocity = _rush_dir * 210.0
			move_and_slide()
			_state_timer -= delta
			if is_instance_valid(_weapon_pivot):
				_weapon_pivot.rotation_degrees = lerpf(_weapon_pivot.rotation_degrees, 122.0, clampf(delta * 24.0, 0.0, 1.0))
			if _state_timer <= 0.0:
				_enter_recover(0.30)
		BossState.RUSH_WINDUP:
			velocity = Vector2.ZERO
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = BossState.RUSH_DASH
				_state_timer = 0.46
				_rush_hit_player = false
				if is_instance_valid(_telegraph_poly):
					_telegraph_poly.visible = false
				var scene := get_tree().current_scene
				if scene != null:
					COMBAT_VFX.spawn_hit_sparks(scene, global_position, -_rush_dir, Color(0.95, 0.25, 0.25, 0.9), 8, 0.36)
		BossState.RUSH_DASH:
			var dash_spd := charge_speed * (1.16 if phase >= 2 else 1.0)
			velocity = _rush_dir * dash_spd
			move_and_slide()
			if not _rush_hit_player and dist <= 64.0 and player.has_method("take_damage"):
				_rush_hit_player = true
				player.call("take_damage", attack_damage, self, true, true)
			if _did_slam_wall():
				_handle_rush_wall_slam(dir)
				return
			_state_timer -= delta
			if _state_timer <= 0.0:
				if phase >= 2:
					_fire_radial_volley(3, dir)
				_enter_recover(0.42)
		BossState.NOVA_WINDUP:
			velocity = Vector2.ZERO
			_state_timer -= delta
			if is_instance_valid(_telegraph_poly):
				var pulse := 0.22 + 0.16 * absf(sin(float(Time.get_ticks_msec()) * 0.02))
				_telegraph_poly.color = Color(1.0, 0.24, 0.14, pulse)
			if _state_timer <= 0.0:
				_execute_nova_blast(player)
		BossState.METEOR_WINDUP:
			velocity = Vector2.ZERO
			_state_timer -= delta
			if is_instance_valid(_weapon_pivot):
				_weapon_pivot.rotation_degrees = lerpf(_weapon_pivot.rotation_degrees, -145.0, clampf(delta * 10.0, 0.0, 1.0))
			var pulse_scale := clampf(1.0 - (_state_timer / 0.85), 0.15, 1.0)
			for mv in _meteor_visuals:
				if is_instance_valid(mv):
					mv.color = Color(1.0, 0.22, 0.16, 0.22 + pulse_scale * 0.34)
			if _state_timer <= 0.0:
				_execute_meteor_slam(player)
		BossState.RECOVER:
			velocity = velocity.move_toward(Vector2.ZERO, 950.0 * delta)
			_state_timer -= delta
			if is_instance_valid(_weapon_pivot):
				_weapon_pivot.rotation_degrees = lerpf(_weapon_pivot.rotation_degrees, 0.0, clampf(delta * 10.0, 0.0, 1.0))
			if _state_timer <= 0.0:
				_state = BossState.CHASE


func _compute_steered_dir(desired_dir: Vector2) -> Vector2:
	var dir := desired_dir.normalized() if desired_dir.length_squared() > 0.001 else Vector2.RIGHT
	if not is_inside_tree():
		return dir
	var now_msec := Time.get_ticks_msec()
	if now_msec - _steer_refresh_msec < 80 and _cached_steer_dir.length_squared() > 0.5:
		return _cached_steer_dir
	_steer_refresh_msec = now_msec

	var space := get_world_2d().direct_space_state
	if space == null:
		_cached_steer_dir = dir
		return dir

	if _steer_query == null:
		_steer_query = PhysicsRayQueryParameters2D.new()
		_steer_query.collision_mask = 1
	var excluded: Array[RID] = [get_rid()]
	var player := _find_living_player()
	if is_instance_valid(player) and player is CollisionObject2D:
		excluded.append((player as CollisionObject2D).get_rid())
	_steer_query.exclude = excluded
	_steer_query.from = global_position

	var probe_angles: Array[float] = [0.0, 0.55, -0.55, 1.15, -1.15, 1.65, -1.65]
	var probe_dist := 78.0
	var best_dir := dir
	var best_score := -999.0
	for a: float in probe_angles:
		var cand := dir.rotated(a)
		_steer_query.to = global_position + cand * probe_dist
		var hit := space.intersect_ray(_steer_query)
		if hit.is_empty():
			if a == 0.0:
				_cached_steer_dir = dir
				return dir
			var align := cand.dot(dir)
			if align > best_score:
				best_score = align
				best_dir = cand
	_cached_steer_dir = best_dir
	return best_dir


func _did_slam_wall() -> bool:
	for i in range(get_slide_collision_count()):
		var kc := get_slide_collision(i)
		if kc == null:
			continue
		var collider := kc.get_collider()
		if collider is Node and ((collider as Node).is_in_group("player") or (collider as Node).is_in_group("enemy")):
			continue
		return true
	return false


func _handle_rush_wall_slam(player_dir: Vector2) -> void:
	var scene := get_tree().current_scene
	if scene != null:
		FLOATING_DAMAGE.spawn(scene, global_position + Vector2(0.0, -44.0), "WALL SLAM!", UI_THEME_GOLD(), 18)
		COMBAT_VFX.spawn_explosion_blast(scene, global_position, 95.0, Color(1.0, 0.55, 0.22, 0.85))
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_barrel_explosion"):
		am.call("play_barrel_explosion")
	_add_stagger(18.0)
	if not is_staggered:
		_enter_recover(0.68)
	if phase >= 2:
		_fire_radial_volley(3, player_dir)


func UI_THEME_GOLD() -> Color:
	return Color(0.98, 0.78, 0.22, 1.0)


func _pick_next_pattern(dist: float, dir: Vector2, player: Node2D) -> void:
	_pattern_idx = (_pattern_idx + 1) % 4
	if dist <= 135.0 and (_pattern_idx == 0 or _pattern_idx == 2):
		_start_cleave_windup(dir)
	elif _pattern_idx == 3:
		_start_meteor_windup(player)
	elif dist > 165.0 or _pattern_idx == 1:
		_start_rush_windup(dir)
	else:
		_start_nova_windup()


func _start_cleave_windup(dir: Vector2) -> void:
	_state = BossState.CLEAVE_WINDUP
	_state_timer = 0.42 if phase == 1 else 0.34
	_rush_dir = dir
	_draw_sector_telegraph(dir, 134.0, deg_to_rad(130.0))


func _execute_cleave_strike(dir: Vector2) -> void:
	_state = BossState.CLEAVE_STRIKE
	_state_timer = 0.20
	_rush_dir = dir
	if is_instance_valid(_telegraph_poly):
		_telegraph_poly.visible = false
	var scene := get_tree().current_scene
	if scene != null:
		COMBAT_VFX.spawn_slash_arc(scene, global_position + dir * 24.0, dir, Color(1.0, 0.28, 0.24, 0.9), 84.0, 128.0)
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sword_slash"):
		am.call("play_sword_slash")
	var player := _find_living_player()
	if is_instance_valid(player):
		var to_p := player.global_position - global_position
		if to_p.length() <= 138.0 and dir.dot(to_p.normalized()) >= 0.22 and player.has_method("take_damage"):
			var blocked := not bool(player.call("take_damage", attack_damage, self, true, true))
			if blocked and player.get("_counter_empower_timer") != null and float(player.get("_counter_empower_timer")) > 0.1:
				_add_stagger(55.0)


func _start_rush_windup(dir: Vector2) -> void:
	_state = BossState.RUSH_WINDUP
	_state_timer = 0.50 if phase == 1 else 0.38
	_rush_dir = dir
	var perp := Vector2(-dir.y, dir.x) * 26.0
	var end_p := dir * 270.0
	if is_instance_valid(_telegraph_poly):
		_telegraph_poly.polygon = PackedVector2Array([perp, -perp, end_p - perp, end_p + perp])
		_telegraph_poly.color = Color(1.0, 0.20, 0.18, 0.34)
		_telegraph_poly.visible = true


func _start_nova_windup() -> void:
	_state = BossState.NOVA_WINDUP
	_state_timer = 0.70 if phase == 1 else 0.55
	var rad := 185.0 if phase == 1 else 225.0
	_draw_circle_telegraph(rad)


func _execute_nova_blast(player: Node2D) -> void:
	if is_instance_valid(_telegraph_poly):
		_telegraph_poly.visible = false
	var rad := 185.0 if phase == 1 else 225.0
	if is_instance_valid(_nova_sprite):
		_nova_sprite.visible = true
		_nova_sprite.scale = Vector2(0.25, 0.25)
		_nova_sprite.modulate = Color(1.0, 0.32, 0.22, 0.92)
		var target_s := rad / 64.0
		var tw := _nova_sprite.create_tween().set_parallel(true)
		tw.tween_property(_nova_sprite, "scale", Vector2(target_s, target_s), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_nova_sprite, "modulate:a", 0.0, 0.34)
		tw.chain().tween_callback(func() -> void:
			if is_instance_valid(_nova_sprite):
				_nova_sprite.visible = false
		)
	var blast_scene := get_tree().current_scene
	if blast_scene != null:
		COMBAT_VFX.spawn_explosion_blast(blast_scene, global_position, rad, Color(1.0, 0.26, 0.20, 0.95))
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_barrel_explosion"):
		am.call("play_barrel_explosion")
	if is_instance_valid(player):
		var dist := player.global_position.distance_to(global_position)
		if dist <= rad and player.has_method("take_damage"):
			player.call("take_damage", attack_damage + 4, self, true, true)
	if phase >= 2:
		_fire_radial_volley(6, Vector2.RIGHT)
	_enter_recover(0.52)


func _start_meteor_windup(player: Node2D) -> void:
	_clear_meteor_visuals()
	_state = BossState.METEOR_WINDUP
	_state_timer = 0.85 if phase == 1 else 0.70
	var scene := get_tree().current_scene
	var base_pos := player.global_position if is_instance_valid(player) else global_position + Vector2(120, 0)
	var p_vel := Vector2.ZERO
	if is_instance_valid(player) and player is CharacterBody2D:
		p_vel = (player as CharacterBody2D).velocity
	var lead := p_vel.normalized() * 95.0 if p_vel.length() > 25.0 else Vector2(85.0, 0.0)
	var raw_pts := [
		base_pos,
		base_pos + lead,
		base_pos + lead.rotated(deg_to_rad(95.0)),
	]
	if phase >= 2:
		raw_pts.append(base_pos + lead.rotated(deg_to_rad(-95.0)))
	for pt in raw_pts:
		var clamped: Vector2 = pt
		if scene != null and scene.has_method("_resolve_walkable_spawn"):
			clamped = Vector2(scene.call("_resolve_walkable_spawn", pt, 0.0, 32.0))
		_meteor_targets.append(clamped)
		if scene != null:
			var ring := Polygon2D.new()
			ring.top_level = true
			ring.z_index = 22
			var poly := PackedVector2Array()
			for i in range(20):
				var a := TAU * float(i) / 20.0
				poly.append(Vector2(cos(a), sin(a)) * 68.0)
			ring.polygon = poly
			ring.color = Color(1.0, 0.22, 0.16, 0.24)
			ring.global_position = clamped
			scene.add_child(ring)
			_meteor_visuals.append(ring)


func _execute_meteor_slam(player: Node2D) -> void:
	var scene := get_tree().current_scene
	AudioManager.play_sfx("boss_slam")
	AudioManager.play_haptic(75)
	for pt in _meteor_targets:
		if scene != null:
			COMBAT_VFX.spawn_explosion_blast(scene, pt, 74.0, Color(1.0, 0.30, 0.18, 0.95))
			COMBAT_VFX.spawn_hit_sparks(scene, pt, Vector2.UP, Color(1.0, 0.72, 0.22, 1.0), 8, 0.42)
		if is_instance_valid(player) and player.global_position.distance_to(pt) <= 72.0 and player.has_method("take_damage"):
			player.call("take_damage", attack_damage, self, true, false)
	_clear_meteor_visuals()
	_enter_recover(0.45)


func _clear_meteor_visuals() -> void:
	_meteor_targets.clear()
	for mv in _meteor_visuals:
		if is_instance_valid(mv):
			mv.queue_free()
	_meteor_visuals.clear()


func _fire_radial_volley(count: int, base_dir: Vector2) -> void:
	var scene := get_tree().current_scene
	if scene == null or BULLET_SCENE == null:
		return
	var spread := deg_to_rad(32.0) if count <= 3 else TAU / float(maxi(count, 1))
	var start_ang := base_dir.angle() - (spread if count == 3 else 0.0)
	for i in range(count):
		var ang := start_ang + spread * float(i)
		var d := Vector2.RIGHT.rotated(ang)
		var b := BULLET_SCENE.instantiate() as Node2D
		if b != null:
			b.global_position = global_position + d * 36.0
			b.set("direction", d)
			b.set("damage", maxi(roundi(float(attack_damage) * 0.65), 10))
			b.set("speed", 340.0)
			b.set("shooter", self)
			scene.call_deferred("add_child", b)


func _enter_recover(duration: float) -> void:
	_state = BossState.RECOVER
	_state_timer = duration
	var cd := attack_cooldown * (0.78 if phase >= 2 else 1.0)
	_attack_cd_timer = cd


func _draw_sector_telegraph(dir: Vector2, radius: float, arc_angle: float) -> void:
	if not is_instance_valid(_telegraph_poly):
		return
	var pts := PackedVector2Array([Vector2.ZERO])
	var base_a := dir.angle() - arc_angle * 0.5
	for i in range(13):
		var a := base_a + arc_angle * (float(i) / 12.0)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	_telegraph_poly.polygon = pts
	_telegraph_poly.color = Color(1.0, 0.22, 0.18, 0.34)
	_telegraph_poly.visible = true


func _draw_circle_telegraph(radius: float) -> void:
	if not is_instance_valid(_telegraph_poly):
		return
	var pts := PackedVector2Array()
	for i in range(28):
		var a := TAU * float(i) / 28.0
		pts.append(Vector2(cos(a), sin(a)) * radius)
	_telegraph_poly.polygon = pts
	_telegraph_poly.color = Color(1.0, 0.24, 0.14, 0.28)
	_telegraph_poly.visible = true


func _add_stagger(amount: float) -> void:
	if is_dead or is_staggered:
		return
	stagger_meter = minf(stagger_meter + amount, stagger_threshold)
	if stagger_meter >= stagger_threshold:
		stagger_meter = 0.0
		_clear_meteor_visuals()
		if is_instance_valid(_telegraph_poly):
			_telegraph_poly.visible = false
		_state = BossState.RECOVER
		_state_timer = 0.35
		apply_stagger(2.2)
		var player := _find_living_player()
		if is_instance_valid(player) and player.has_method("trigger_camera_zoom_pulse"):
			player.call("trigger_camera_zoom_pulse", 1.07, 0.35)


func take_damage(amount: int, attacker: Node2D = null) -> void:
	if is_dead:
		return
	var dmg_info := compute_incoming_damage(amount, attacker)
	var final_damage: int = int(dmg_info["damage"])
	var is_crit: bool = bool(dmg_info["is_crit"])

	current_health = maxi(current_health - final_damage, 0)
	_play_damage_flash()
	_on_enemy_damaged(final_damage, is_crit)
	_apply_knockback(attacker, 0.35)
	_add_stagger(24.0 if is_crit else 10.0)

	if not _phase2_triggered and current_health > 0 and float(current_health) <= float(max_health) * 0.5:
		_trigger_phase_2()

	emit_signal(
		"boss_health_changed",
		current_health,
		max_health,
		1.0 if is_staggered else (stagger_meter / maxf(stagger_threshold, 1.0)),
		phase,
		boss_title
	)
	if current_health <= 0:
		_die()


func _trigger_phase_2() -> void:
	_phase2_triggered = true
	phase = 2
	_clear_meteor_visuals()
	if is_instance_valid(_telegraph_poly):
		_telegraph_poly.visible = false
	if is_instance_valid(_crown_sprite):
		_crown_sprite.modulate = Color(1.0, 0.25, 0.25, 1.0)
	var scene := get_tree().current_scene
	if scene != null:
		FLOATING_DAMAGE.spawn(scene, global_position + Vector2(0.0, -48.0), "PHASE II: INK OVERDRIVE!", Color(1.0, 0.28, 0.22, 1.0), 20)
		COMBAT_VFX.spawn_ink_burst_shockwave(scene, global_position, 220.0)
	var player := _find_living_player()
	if is_instance_valid(player):
		var to_p := player.global_position - global_position
		if to_p.length() < 220.0 and player.has_method("apply_external_impulse"):
			player.call("apply_external_impulse", to_p.normalized() * 340.0)
	apply_stagger(0.0)
	_enter_recover(0.65)
	AudioManager.play_sfx("boss_phase_shift")
	AudioManager.play_haptic_pattern([60, 40, 85])
	AudioManager.play_sfx("boss_summon")
	call_deferred("_fire_radial_volley", 6, Vector2.RIGHT)
	call_deferred("_emit_boss_summon")


func _emit_boss_summon() -> void:
	boss_summon_requested.emit(global_position)


func _die() -> void:
	if is_dead:
		return
	is_dead = true
	set_physics_process(false)
	set_process(false)
	_clear_meteor_visuals()
	if is_instance_valid(_telegraph_poly):
		_telegraph_poly.visible = false
	emit_signal("boss_health_changed", 0, max_health, 0.0, phase, boss_title)
	_on_enemy_died()
	queue_free()
