extends "res://scripts/enemy_base.gd"

@export_group("Detection and Combat")
@export var detection_radius: float = 440.0
@export var shooting_range: float = 380.0
@export var preferred_distance: float = 190.0
@export var distance_tolerance: float = 25.0
@export var approach_speed: float = 65.0
@export var retreat_speed: float = 95.0
@export var strafe_speed: float = 55.0
@export_flags_2d_physics var line_of_sight_collision_mask: int = 0xFFFFFFFF
@export var bullet_scene: PackedScene
@export var gun_rotation_offset_degrees: float = 0.0
@export var burst_telegraph_time: float = 0.24

@export_group("Patrol")
@export var patrol_enabled: bool = true
@export var patrol_speed: float = 50.0
@export var pause_patrol_while_aiming: bool = true
@export var patrol_rotation_offset_degrees: float = 0.0

@export_group("Burst Shooting")
@export_range(1, 10, 1) var shots_per_burst: int = 3
@export_range(0.01, 2.0, 0.01) var interval_between_shots: float = 0.16
@export_range(0.0, 10.0, 0.05) var burst_cooldown: float = 1.4
@export var bullet_damage: int = 10

@export_group("Animations")
@export var idle_animation: StringName = &"idle"
@export var move_animation: StringName = &"move"
@export var shoot_animation: StringName = &"shoot"
@export var play_shoot_animation_at_normal_speed: bool = true

var player: Node2D
var is_bursting: bool = false
var burst_cooldown_remaining: float = 0.0
var current_animation: StringName = &""
var uses_path_follow: bool = false
var _missing_animation_warnings: Dictionary = {}
var _aggro_alert_timer: float = 0.0
var _strafe_sign: float = 1.0
var _strafe_timer: float = 0.0

@onready var body_collision_shape: CollisionShape2D = $CollisionShape2D
@onready var gun_pivot: Node2D = $GunPivot
@onready var body_pivot: Node2D = $BodyPivot
@onready var muzzle: Marker2D = $GunPivot/Muzzle
@onready var detection_range: Area2D = $DetectionRange
@onready var detection_shape: CollisionShape2D = $DetectionRange/CollisionShape2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var gun_audio_player: AudioStreamPlayer2D = $AudioStreamPlayer2D


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("enemy")

	_init_health()
	_setup_damage_shader()
	_setup_detection_range()
	_setup_path_patrol()

	if not detection_range.body_entered.is_connected(_on_detection_body_entered):
		detection_range.body_entered.connect(_on_detection_body_entered)

	if not detection_range.body_exited.is_connected(_on_detection_body_exited):
		detection_range.body_exited.connect(_on_detection_body_exited)

	_find_player()

	if uses_path_follow:
		_update_patrol_facing()

	_play_animation(idle_animation)

	if bullet_scene == null:
		push_warning(
			"GunnerEnemy: Assign GunnerBullet.tscn "
			+ "to Bullet Scene in the Inspector."
		)


func _setup_path_patrol() -> void:
	patrol_follower = get_parent() as PathFollow2D
	uses_path_follow = is_instance_valid(patrol_follower)
	patrol_active = patrol_enabled and uses_path_follow

	if patrol_enabled and not uses_path_follow:
		push_warning(
			"GunnerEnemy: For Path2D patrol, place the enemy "
			+ "under Path2D > PathFollow2D > GunnerEnemy."
		)

	if not uses_path_follow:
		return

	patrol_follower.rotates = false
	patrol_follower.loop = false

	var path := patrol_follower.get_parent() as Path2D
	if path == null or path.curve == null:
		push_warning(
			"GunnerEnemy: PathFollow2D needs a valid Path2D "
			+ "parent with a Curve2D resource."
		)
		return

	var path_length: float = path.curve.get_baked_length()
	if path_length > 0.0:
		patrol_follower.progress = clampf(patrol_follower.progress, 0.0, path_length)


func _setup_detection_range() -> void:
	if detection_shape.shape is CircleShape2D:
		detection_shape.shape = detection_shape.shape.duplicate()
		var circle_shape := detection_shape.shape as CircleShape2D
		circle_shape.radius = maxf(detection_radius, 1.0)

	detection_range.monitoring = true


func _physics_process(delta: float) -> void:
	if not _network_can_simulate() or is_dead:
		return

	if _aggro_alert_timer > 0.0:
		_aggro_alert_timer = maxf(_aggro_alert_timer - delta, 0.0)
	_strafe_timer -= delta
	if _strafe_timer <= 0.0:
		_strafe_timer = randf_range(1.2, 2.2)
		_strafe_sign = -_strafe_sign

	if update_stagger(delta):
		is_bursting = false
		return

	if knockback_timer > 0.0:
		_process_knockback(delta)
		return

	burst_cooldown_remaining = maxf(burst_cooldown_remaining - delta, 0.0)

	if not _is_valid_living_player(player):
		player = null
		_find_player()

	var player_distance: float = INF
	var can_see_player: bool = false
	var can_aim_at_player: bool = false

	if _is_valid_living_player(player):
		player_distance = global_position.distance_to(player.global_position)
		var eff_detect := maxf(detection_radius, 520.0 if _aggro_alert_timer > 0.0 else detection_radius)
		var eff_shoot := maxf(shooting_range, 460.0 if _aggro_alert_timer > 0.0 else shooting_range)
		can_see_player = player_distance <= eff_detect and has_line_of_sight()
		can_aim_at_player = can_see_player and player_distance <= eff_shoot

	if uses_path_follow:
		var should_pause_patrol: bool = (
			patrol_active
			and pause_patrol_while_aiming
			and can_aim_at_player
		)

		if patrol_active and not should_pause_patrol:
			_advance_patrol_follower(patrol_speed, delta)
			_update_patrol_facing()

		velocity = Vector2.ZERO
	else:
		_update_free_movement(player_distance, can_see_player)

	if can_aim_at_player:
		_aim_at_player()
	else:
		_aim_forward()

	if not is_bursting:
		if uses_path_follow:
			var is_patrolling: bool = (
				patrol_active
				and patrol_speed > 0.0
				and not (pause_patrol_while_aiming and can_aim_at_player)
			)
			_play_animation(move_animation if is_patrolling else idle_animation)
		else:
			_play_animation(move_animation if velocity.length_squared() > 4.0 else idle_animation)

	if (
		can_aim_at_player
		and burst_cooldown_remaining <= 0.0
		and not is_bursting
		and bullet_scene != null
	):
		_fire_burst()


func _find_player() -> void:
	player = _find_living_player()


func _on_detection_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and _is_valid_living_player(body):
		player = body


func _on_detection_body_exited(body: Node2D) -> void:
	if body == player:
		pass


func has_line_of_sight() -> bool:
	return _has_line_of_sight_to(global_position, player, line_of_sight_collision_mask)


func _get_parent_path() -> Path2D:
	if not is_instance_valid(patrol_follower):
		return null
	return patrol_follower.get_parent() as Path2D


func _get_path_tangent() -> Vector2:
	if not is_instance_valid(patrol_follower):
		return Vector2.ZERO

	var path := _get_parent_path()
	if path == null or path.curve == null:
		return Vector2.ZERO

	var curve := path.curve
	var path_length: float = curve.get_baked_length()
	if path_length <= 0.0:
		return Vector2.ZERO

	var sample_distance: float = 3.0
	var start_distance: float = maxf(patrol_follower.progress - sample_distance, 0.0)
	var end_distance: float = minf(patrol_follower.progress + sample_distance, path_length)

	if is_equal_approx(start_distance, end_distance):
		return Vector2.ZERO

	var start_world: Vector2 = path.to_global(curve.sample_baked(start_distance))
	var end_world: Vector2 = path.to_global(curve.sample_baked(end_distance))
	var tangent: Vector2 = end_world - start_world

	if tangent.length_squared() < 0.001:
		return Vector2.ZERO

	return tangent.normalized()


func _update_patrol_facing() -> void:
	var tangent: Vector2 = _get_path_tangent()
	if tangent == Vector2.ZERO:
		return

	tangent *= patrol_direction
	global_rotation = (
		tangent.angle()
		+ deg_to_rad(patrol_rotation_offset_degrees)
	)


func _update_free_movement(player_distance: float, can_see_player: bool) -> void:
	if not can_see_player or not _is_valid_living_player(player):
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var direction: Vector2 = (player.global_position - global_position).normalized()
	var perp := Vector2(-direction.y, direction.x) * (_strafe_sign * strafe_speed)

	var sep_flank := _compute_squad_flank_velocity(player, preferred_distance, strafe_speed) * 0.35
	if player_distance < preferred_distance - distance_tolerance:
		velocity = -direction * retreat_speed + perp * 0.5 + sep_flank
	elif player_distance > preferred_distance + distance_tolerance:
		velocity = direction * approach_speed + perp * 0.5 + sep_flank
	else:
		velocity = perp + sep_flank

	move_and_slide()


func _aim_at_player() -> void:
	if not is_instance_valid(player):
		return

	var direction: Vector2 = player.global_position - gun_pivot.global_position
	if direction.length_squared() < 0.001:
		return

	gun_pivot.global_rotation = (
		direction.angle()
		+ deg_to_rad(gun_rotation_offset_degrees)
	)


func _aim_forward() -> void:
	gun_pivot.global_rotation = (
		global_rotation
		+ deg_to_rad(gun_rotation_offset_degrees)
	)


func _fire_burst() -> void:
	if (
		is_dead
		or is_bursting
		or bullet_scene == null
		or not _can_aim_at_player()
	):
		return

	is_bursting = true
	_aim_at_player()
	show_telegraph_glint(Color(1.0, 0.52, 0.16, 1.0), "LOCK!")
	if is_instance_valid(muzzle) and _is_valid_living_player(player):
		show_aim_telegraph(muzzle.global_position, player.global_position, burst_telegraph_time, Color(1.0, 0.42, 0.15, 0.78))
	if burst_telegraph_time > 0.0:
		await get_tree().create_timer(burst_telegraph_time).timeout
	if is_dead or not is_inside_tree() or is_staggered or not _can_aim_at_player():
		is_bursting = false
		return

	var shots_to_fire: int = maxi(shots_per_burst, 1)
	var original_speed_scale: float = animation_player.speed_scale
	var burst_start_msec: int = Time.get_ticks_msec()

	if (
		play_shoot_animation_at_normal_speed
		and animation_player.has_animation(shoot_animation)
	):
		animation_player.speed_scale = 1.0

	_play_animation(shoot_animation)

	for shot_index in range(shots_to_fire):
		if is_dead or not is_inside_tree() or not _can_aim_at_player():
			break

		_aim_at_player()
		_shoot_bullet()

		if shot_index < shots_to_fire - 1:
			await get_tree().create_timer(maxf(interval_between_shots, 0.01)).timeout

	if (
		is_inside_tree()
		and not is_dead
		and animation_player.has_animation(shoot_animation)
	):
		var shoot_resource: Animation = animation_player.get_animation(shoot_animation)
		var speed_scale: float = maxf(animation_player.speed_scale, 0.01)
		var animation_duration: float = shoot_resource.length / speed_scale
		var elapsed_seconds: float = float(Time.get_ticks_msec() - burst_start_msec) / 1000.0
		var remaining_time: float = animation_duration - elapsed_seconds

		if remaining_time > 0.0:
			await get_tree().create_timer(remaining_time).timeout

	if not is_inside_tree() or is_dead:
		return

	animation_player.speed_scale = original_speed_scale
	is_bursting = false
	burst_cooldown_remaining = maxf(burst_cooldown, 0.0)


func _can_aim_at_player() -> bool:
	if not _is_valid_living_player(player):
		return false

	var distance_to_player: float = global_position.distance_to(player.global_position)
	var eff_detect := maxf(detection_radius, 520.0 if _aggro_alert_timer > 0.0 else detection_radius)
	var eff_shoot := maxf(shooting_range, 460.0 if _aggro_alert_timer > 0.0 else shooting_range)
	if distance_to_player > eff_detect or distance_to_player > eff_shoot:
		return false

	return has_line_of_sight()


func _shoot_bullet() -> void:
	if is_dead or bullet_scene == null or not _is_valid_living_player(player):
		return

	var bullet: Node = bullet_scene.instantiate()
	if not bullet.has_method("launch"):
		push_error("GunnerBullet must implement launch(start_position, target_position, source).")
		bullet.free()
		return

	var current_scene := get_tree().current_scene
	if current_scene == null:
		bullet.free()
		return

	bullet.set("damage", maxi(bullet_damage, 0))
	current_scene.add_child(bullet)
	bullet.call("launch", muzzle.global_position, player.global_position, self)
	var shot_dir := (player.global_position - muzzle.global_position).normalized()
	COMBAT_VFX.spawn_muzzle_flash(current_scene, muzzle.global_position, shot_dir, Color(1.0, 0.55, 0.22, 1.0))

	if is_instance_valid(gun_audio_player) and gun_audio_player.stream != null:
		gun_audio_player.play()


func _play_animation(animation_name: StringName) -> void:
	if is_dead or not is_instance_valid(animation_player) or animation_name == &"":
		return

	if not animation_player.has_animation(animation_name):
		if not _missing_animation_warnings.has(animation_name):
			_missing_animation_warnings[animation_name] = true
			push_warning("GunnerEnemy: Missing animation '%s'." % String(animation_name))
		return

	if current_animation == animation_name and animation_player.is_playing():
		return

	current_animation = animation_name
	animation_player.play(animation_name)


func take_damage(amount: int, attacker: Node2D = null) -> void:
	if not _network_can_simulate():
		return
	if is_dead or amount <= 0:
		return

	var dmg_info := compute_incoming_damage(amount, attacker)
	var final_damage: int = int(dmg_info["damage"])
	var is_crit: bool = bool(dmg_info["is_crit"])

	current_health = maxi(current_health - final_damage, 0)
	_apply_knockback(attacker)
	_play_damage_flash()
	_on_enemy_damaged(final_damage, is_crit)

	if _is_valid_living_player(attacker):
		player = attacker
		_aggro_alert_timer = 4.5

	print("Gunner health: %d/%d" % [current_health, max_health])

	if current_health <= 0:
		_die()


func _process_knockback(delta: float) -> void:
	knockback_timer = maxf(knockback_timer - delta, 0.0)

	if uses_path_follow:
		var tangent: Vector2 = _get_path_tangent()
		if tangent != Vector2.ZERO:
			var path_speed: float = knockback_velocity.dot(tangent)
			var path := _get_parent_path()
			if path != null and path.curve != null:
				var path_length: float = path.curve.get_baked_length()
				patrol_follower.progress = clampf(
					patrol_follower.progress + path_speed * delta,
					0.0,
					path_length
				)
	else:
		velocity = knockback_velocity
		move_and_slide()

	knockback_velocity = knockback_velocity.move_toward(
		Vector2.ZERO,
		maxf(knockback_decay, 0.0) * delta
	)

	if knockback_timer <= 0.0:
		knockback_velocity = Vector2.ZERO
		velocity = Vector2.ZERO


func _die() -> void:
	if is_dead:
		return
	_on_enemy_died()

	is_dead = true
	velocity = Vector2.ZERO
	knockback_velocity = Vector2.ZERO
	knockback_timer = 0.0
	is_bursting = false

	_cleanup_damage_tween()
	_set_damage_flash(0.0)

	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)

	if is_instance_valid(body_collision_shape):
		body_collision_shape.set_deferred("disabled", true)

	if is_instance_valid(detection_range):
		detection_range.set_deferred("monitoring", false)
		detection_range.set_deferred("monitorable", false)

	queue_free()
