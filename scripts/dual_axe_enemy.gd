extends "res://scripts/enemy_base.gd"

enum EnemyState {
	PATROL,
	CHASE,
	ATTACK,
	DEAD
}

@export_group("Detection")
@export var detection_radius: float = 250.0
@export var lose_target_distance: float = 400.0
@export_flags_2d_physics var line_of_sight_collision_mask: int = 0xFFFFFFFF

@export_group("Movement")
@export var patrol_speed: float = 45.0
@export var chase_speed: float = 118.0
@export var patrol_enabled: bool = true
@export var rotation_offset_degrees: float = 0.0
@export var body_collision_radius: float = 22.0

@export_group("Combat")
@export var attack_range: float = 72.0
@export var attack_damage: int = 35
@export var attack_cooldown: float = 1.15
@export var attack_windup: float = 0.34
@export var attack_active_time: float = 0.75
@export var attack_recovery: float = 0.22
@export var attack_animation_repeats: int = 1
@export var thrust_distance: float = 65.0
@export var spin_chase_speed: float = 105.0
@export var attack_separation_distance: float = 5.0

@export_group("Spin Damage")
@export_range(1, 10, 1) var spin_damage_hit_count: int = 5

@export_group("Animations")
@export var idle_animation: StringName = &"idle"
@export var move_animation: StringName = &"move"
@export var attack_animation: StringName = &"attack"

@export_group("Shield Interaction")
@export var shield_hitbox_group: StringName = &"shield_hitboxes"
@export var play_block_sound: bool = true
@export var shield_block_repeat_interval: float = 0.18

var state: EnemyState = EnemyState.PATROL
var player: Node2D
var returning_to_patrol: bool = false

var can_attack: bool = true
var attack_in_progress: bool = false
var last_shield_impact_elapsed: float = -999.0
var spin_hits_applied_to_player: int = 0
var last_player_spin_hit_elapsed: float = -999.0
var spin_knockback_applied_to_player: bool = false

var attack_direction: Vector2 = Vector2.RIGHT
var attack_thrust_velocity: float = 0.0
var attack_thrust_distance_remaining: float = 0.0
var attack_phase: int = 0
var attack_elapsed: float = 0.0
var hitbox_activation_pending: bool = false
var attack_token: int = 0

@onready var enemy_collision_shape: CollisionShape2D = $CollisionShape2D
@onready var body_pivot: Node2D = $BodyPivot

@onready var left_hand_pivot: Node2D = $BodyPivot/LeftHandPivot
@onready var left_hand_sprite: Sprite2D = $BodyPivot/LeftHandPivot/LeftHandSprite
@onready var left_axe_pivot: Node2D = $BodyPivot/LeftHandPivot/LeftAxePivot
@onready var left_axe_sprite: Sprite2D = $BodyPivot/LeftHandPivot/LeftAxePivot/LeftAxeSprite

@onready var right_hand_pivot: Node2D = $BodyPivot/RightHandPivot
@onready var right_hand_sprite: Sprite2D = $BodyPivot/RightHandPivot/RightHandSprite
@onready var right_axe_pivot: Node2D = $BodyPivot/RightHandPivot/RightAxePivot
@onready var right_axe_sprite: Sprite2D = $BodyPivot/RightHandPivot/RightAxePivot/RightAxeSprite

@onready var detection_range: Area2D = $DetectionRange
@onready var detection_shape: CollisionShape2D = $DetectionRange/CollisionShape2D

@onready var attack_hitbox: Area2D = $AttackHitbox
@onready var attack_collision: CollisionShape2D = $AttackHitbox/CollisionShape2D

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var attack_audio: AudioStreamPlayer2D = $AudioStreamPlayer2D


func _init() -> void:
	knockback_force = 280.0
	knockback_decay = 1500.0


func set_network_authority(is_authority: bool) -> void:
	super.set_network_authority(is_authority)
	if not is_node_ready():
		return
	if is_instance_valid(attack_hitbox) and not is_authority:
		attack_hitbox.set_deferred("monitoring", false)


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("enemy")

	_init_health()

	if enemy_collision_shape.shape is CircleShape2D:
		var adjusted_shape := enemy_collision_shape.shape.duplicate() as CircleShape2D
		adjusted_shape.radius = maxf(body_collision_radius, 1.0)
		enemy_collision_shape.shape = adjusted_shape

	_setup_damage_shader()

	patrol_follower = get_parent() as PathFollow2D
	patrol_active = patrol_enabled

	if is_instance_valid(patrol_follower):
		original_path = patrol_follower.get_parent() as Path2D
		patrol_follower.loop = false
		patrol_follower.rotates = false
	elif patrol_enabled:
		push_warning(
			"DualAxeEnemy must be a child of PathFollow2D "
			+ "to use path patrol."
		)

	if detection_shape.shape is CircleShape2D:
		detection_shape.shape = detection_shape.shape.duplicate()
		detection_shape.shape.radius = detection_radius

	attack_hitbox.monitoring = false

	if not detection_range.body_entered.is_connected(_on_detection_body_entered):
		detection_range.body_entered.connect(_on_detection_body_entered)

	if not detection_range.body_exited.is_connected(_on_detection_body_exited):
		detection_range.body_exited.connect(_on_detection_body_exited)

	if not attack_hitbox.body_entered.is_connected(_on_attack_hitbox_body_entered):
		attack_hitbox.body_entered.connect(_on_attack_hitbox_body_entered)

	if not attack_hitbox.area_entered.is_connected(_on_attack_hitbox_area_entered):
		attack_hitbox.area_entered.connect(_on_attack_hitbox_area_entered)

	_play_animation(idle_animation)


func _physics_process(delta: float) -> void:
	if not _network_can_simulate() or is_dead or state == EnemyState.DEAD:
		return

	if update_stagger(delta):
		if attack_in_progress:
			_finish_attack()
		return

	if knockback_timer > 0.0:
		_process_standard_knockback(delta)
		return

	_find_player_if_needed()

	match state:
		EnemyState.PATROL:
			velocity = Vector2.ZERO

			if _is_valid_living_player(player):
				var distance := global_position.distance_to(player.global_position)
				if distance <= detection_radius and _has_line_of_sight(player):
					_begin_chase()
					return

			_update_patrol(delta)

		EnemyState.CHASE:
			if not _is_valid_living_player(player):
				_lose_player()
				return

			var distance := global_position.distance_to(player.global_position)
			if distance > lose_target_distance or not _has_line_of_sight(player):
				_lose_player()
				return

			if distance <= attack_range and can_attack:
				_face_direction(player.global_position - global_position)
				if SQUAD_TACTICS.try_acquire_attack_slot(self, 2, 1.35):
					velocity = Vector2.ZERO
					_start_attack()
				else:
					velocity = _compute_squad_flank_velocity(player, attack_range * 1.28, maxf(chase_speed * 0.52, 85.0))
					move_and_slide()
					_play_animation(move_animation)
			else:
				_chase_player(delta)

		EnemyState.ATTACK:
			if not _is_valid_living_player(player) or not _has_line_of_sight(player):
				_lose_player()
				return

			_update_attack(delta)

			if state != EnemyState.ATTACK:
				return

			if attack_thrust_velocity != 0.0:
				velocity = attack_direction * attack_thrust_velocity
				move_and_slide()
			elif attack_phase == 1 and _is_valid_living_player(player):
				var pursuit := player.global_position - global_position
				if pursuit.length() > _minimum_player_separation():
					velocity = pursuit.normalized() * spin_chase_speed
					move_and_slide()
			else:
				velocity = Vector2.ZERO

		EnemyState.DEAD:
			return


func _find_player_if_needed() -> void:
	if _is_valid_living_player(player):
		return
	player = _find_living_player()


func _has_line_of_sight(target: Node2D) -> bool:
	return _has_line_of_sight_to(global_position, target, line_of_sight_collision_mask)


func _lose_player() -> void:
	player = null
	_return_to_patrol()


func _update_patrol(delta: float) -> void:
	if not patrol_active or not is_instance_valid(patrol_follower):
		_play_animation(idle_animation)
		return

	var path := patrol_follower.get_parent() as Path2D
	if path == null or path.curve == null or path.curve.get_baked_length() <= 0.0:
		_play_animation(idle_animation)
		return

	_advance_patrol_follower(patrol_speed, delta)

	var direction := _sample_patrol_direction(2.0)
	if direction == Vector2.ZERO:
		direction = Vector2.RIGHT * patrol_direction

	_face_direction(direction)
	_play_animation(move_animation)


func _begin_chase() -> void:
	if state != EnemyState.PATROL or is_dead:
		return

	state = EnemyState.CHASE
	velocity = Vector2.ZERO

	if is_instance_valid(patrol_follower) and get_parent() == patrol_follower:
		call_deferred("_reparent_for_chase")

	_play_animation(move_animation)


func _reparent_for_chase() -> void:
	if is_dead or state == EnemyState.PATROL or not is_inside_tree():
		return
	if is_instance_valid(patrol_follower) and get_parent() == patrol_follower:
		var current_scene := get_tree().current_scene
		if current_scene != null:
			reparent(current_scene, true)


func _chase_player(delta: float) -> void:
	if not _is_valid_living_player(player) or is_dead:
		return

	var offset := player.global_position - global_position
	var distance := offset.length()
	if distance < 0.001:
		velocity = Vector2.ZERO
		return

	var direction := offset / distance
	_face_direction(direction)

	if distance <= attack_range:
		velocity = Vector2.ZERO
		_play_animation(idle_animation)
		return

	var distance_to_move := maxf(distance - _minimum_player_separation(), 0.0)
	var step_speed := minf(
		maxf(chase_speed, 0.0),
		distance_to_move / maxf(delta, 0.001)
	)
	velocity = direction * step_speed
	move_and_slide()

	_play_animation(move_animation)


func _minimum_player_separation() -> float:
	return (
		_get_circle_radius(enemy_collision_shape)
		+ _get_circle_radius(_get_player_collision_shape())
		+ maxf(attack_separation_distance, 0.0)
	)


func _get_player_collision_shape() -> CollisionShape2D:
	if not is_instance_valid(player):
		return null
	return player.get_node_or_null("CollisionShape2D") as CollisionShape2D


func _get_circle_radius(collision_shape: CollisionShape2D) -> float:
	if not is_instance_valid(collision_shape) or collision_shape.disabled:
		return 0.0

	if collision_shape.shape is CircleShape2D:
		var circle := collision_shape.shape as CircleShape2D
		var shape_scale := collision_shape.global_scale.abs()
		return circle.radius * maxf(shape_scale.x, shape_scale.y)

	return 0.0


func _return_to_patrol() -> void:
	if returning_to_patrol or is_dead:
		return

	returning_to_patrol = true
	attack_token += 1

	state = EnemyState.PATROL
	velocity = Vector2.ZERO
	attack_thrust_velocity = 0.0
	attack_thrust_distance_remaining = 0.0
	hitbox_activation_pending = false
	attack_in_progress = false
	attack_phase = 0
	attack_elapsed = 0.0

	attack_hitbox.set_deferred("monitoring", false)
	animation_player.stop()
	body_pivot.position = Vector2.ZERO
	body_pivot.rotation = 0.0

	if (
		is_instance_valid(patrol_follower)
		and is_instance_valid(original_path)
		and original_path.curve != null
	):
		var local_position := original_path.to_local(global_position)
		patrol_follower.progress = original_path.curve.get_closest_offset(local_position)

		var path_length := original_path.curve.get_baked_length()
		patrol_direction = -1.0 if patrol_follower.progress >= path_length * 0.5 else 1.0
		call_deferred("_reparent_to_patrol_deferred")

	_play_animation(idle_animation)
	returning_to_patrol = false


func _reparent_to_patrol_deferred() -> void:
	if is_dead or state != EnemyState.PATROL or not is_inside_tree():
		return
	if is_instance_valid(patrol_follower):
		reparent(patrol_follower, false)
		position = Vector2.ZERO
		rotation = 0.0


func _face_direction(direction: Vector2) -> void:
	if direction.length_squared() < 0.001:
		return

	global_rotation = (
		direction.angle()
		+ deg_to_rad(rotation_offset_degrees)
	)


func _start_attack() -> void:
	if state != EnemyState.CHASE or attack_in_progress or not can_attack or is_dead:
		return

	if not _is_valid_living_player(player) or not _has_line_of_sight(player):
		_lose_player()
		return

	if not animation_player.has_animation(attack_animation):
		push_warning("Missing attack animation: " + String(attack_animation))
		return

	state = EnemyState.ATTACK
	attack_in_progress = true
	can_attack = false

	attack_token += 1
	var current_attack_token := attack_token

	attack_elapsed = 0.0
	attack_phase = 0
	last_shield_impact_elapsed = -999.0
	spin_hits_applied_to_player = 0
	last_player_spin_hit_elapsed = -999.0
	spin_knockback_applied_to_player = false
	attack_thrust_velocity = 0.0
	hitbox_activation_pending = false

	var player_offset := player.global_position - global_position
	var player_distance := player_offset.length()
	attack_direction = player_offset.normalized()

	if attack_direction.length_squared() < 0.001:
		attack_direction = Vector2.RIGHT

	attack_thrust_distance_remaining = minf(
		maxf(thrust_distance, 0.0),
		maxf(player_distance - _minimum_player_separation(), 0.0)
	)

	_face_direction(attack_direction)

	body_pivot.position = Vector2.ZERO
	body_pivot.rotation = 0.0
	show_telegraph_glint(Color(1.0, 0.25, 0.15, 1.0), "SPIN!")

	attack_hitbox.set_deferred("monitoring", false)
	animation_player.play(attack_animation)

	if attack_audio.stream != null:
		attack_audio.play()

	_wait_for_attack_animation(current_attack_token)


func _wait_for_attack_animation(current_attack_token: int) -> void:
	await animation_player.animation_finished

	if not is_inside_tree() or is_dead:
		return
	if current_attack_token != attack_token or state != EnemyState.ATTACK:
		return

	_finish_attack()


func _update_attack(delta: float) -> void:
	attack_elapsed += delta

	var windup_end := attack_windup
	var active_end := attack_windup + attack_active_time
	var recovery_end := attack_windup + attack_active_time + attack_recovery

	if attack_elapsed < windup_end:
		if attack_phase != 0:
			attack_phase = 0
			attack_hitbox.set_deferred("monitoring", false)

		attack_thrust_velocity = (
			attack_thrust_distance_remaining
			/ maxf(attack_windup, 0.001)
		)

	elif attack_elapsed < active_end:
		if attack_phase != 1:
			attack_phase = 1
			hitbox_activation_pending = true
			attack_hitbox.set_deferred("monitoring", true)

		attack_thrust_velocity = 0.0

		if hitbox_activation_pending and attack_hitbox.monitoring:
			hitbox_activation_pending = false

		_check_overlapping_shields()
		_check_overlapping_bodies()

	elif attack_elapsed < recovery_end:
		if attack_phase != 2:
			attack_phase = 2
			hitbox_activation_pending = false
			attack_hitbox.set_deferred("monitoring", false)

		attack_thrust_velocity = 0.0

	else:
		_finish_attack()


func _finish_attack() -> void:
	if not attack_in_progress:
		return

	attack_hitbox.set_deferred("monitoring", false)

	hitbox_activation_pending = false
	attack_thrust_velocity = 0.0
	attack_thrust_distance_remaining = 0.0
	attack_in_progress = false
	attack_phase = 0
	attack_elapsed = 0.0
	velocity = Vector2.ZERO
	SQUAD_TACTICS.release_attack_slot(self)

	body_pivot.position = Vector2.ZERO
	body_pivot.rotation = 0.0

	if is_dead or state == EnemyState.DEAD:
		return

	state = EnemyState.CHASE
	_play_animation(move_animation)
	_reset_attack_cooldown()


func _reset_attack_cooldown() -> void:
	await get_tree().create_timer(attack_cooldown).timeout

	if is_inside_tree() and not is_dead:
		can_attack = true


func _check_overlapping_shields() -> void:
	if not attack_hitbox.monitoring:
		return

	for area in attack_hitbox.get_overlapping_areas():
		_handle_shield_collision(area)


func _check_overlapping_bodies() -> void:
	if not attack_hitbox.monitoring:
		return

	for body in attack_hitbox.get_overlapping_bodies():
		_apply_attack_damage(body)


func _on_attack_hitbox_area_entered(area: Area2D) -> void:
	if is_dead or state != EnemyState.ATTACK or attack_phase != 1:
		return

	_handle_shield_collision(area)


func _handle_shield_collision(area: Area2D) -> void:
	if (
		not is_instance_valid(area)
		or not area.is_in_group(shield_hitbox_group)
		or state != EnemyState.ATTACK
		or attack_phase != 1
	):
		return

	var impact_interval := maxf(shield_block_repeat_interval, 0.05)
	if attack_elapsed - last_shield_impact_elapsed < impact_interval:
		return

	var shield_node := _find_shield_owner(area, player)
	if not is_instance_valid(shield_node) or not bool(shield_node.get("blocking_active")):
		return

	var is_blocked := false
	if shield_node.has_method("try_block_melee_attack"):
		is_blocked = bool(shield_node.call("try_block_melee_attack", self))
	else:
		is_blocked = true
		_play_shield_block_sound(play_block_sound)

	if is_blocked:
		last_shield_impact_elapsed = attack_elapsed
		on_blocked_by_shield(shield_node)


func on_blocked_by_shield(shield: Node2D) -> void:
	if is_dead or state != EnemyState.ATTACK:
		return
	if is_instance_valid(shield):
		_apply_knockback(shield, 0.45)


func on_parried_by_shield(parrier: Node2D) -> void:
	if is_dead:
		return
	if attack_in_progress:
		_finish_attack()
	super.on_parried_by_shield(parrier)


func _on_attack_hitbox_body_entered(body: Node2D) -> void:
	if is_dead or state != EnemyState.ATTACK or attack_phase != 1:
		return

	_apply_attack_damage(body)


func _apply_attack_damage(body: Node2D) -> void:
	if not body.is_in_group("player") or state != EnemyState.ATTACK or attack_phase != 1:
		return

	var max_spin_hits := maxi(spin_damage_hit_count, 1)
	if spin_hits_applied_to_player >= max_spin_hits:
		return

	if attack_damage <= 0 or not _has_line_of_sight(body):
		return

	var hit_interval := maxf(
		maxf(attack_active_time, 0.0) / float(max_spin_hits + 1),
		0.05
	)
	if attack_elapsed - last_player_spin_hit_elapsed < hit_interval:
		return

	var hit_index := spin_hits_applied_to_player
	var hit_damage := _get_spin_hit_damage(hit_index, max_spin_hits)
	spin_hits_applied_to_player += 1
	last_player_spin_hit_elapsed = attack_elapsed

	if body.has_method("take_damage"):
		if hit_damage > 0:
			var apply_player_knockback := not spin_knockback_applied_to_player
			var damage_applied := bool(
				body.call(
					"take_damage",
					hit_damage,
					self,
					true,
					apply_player_knockback
				)
			)
			if damage_applied and apply_player_knockback:
				spin_knockback_applied_to_player = true
	else:
		push_warning(
			"Player needs take_damage(amount, attacker, "
			+ "bypass_invulnerability, apply_hit_knockback)."
		)


func _get_spin_hit_damage(hit_index: int, hit_count: int) -> int:
	var total_damage := maxi(attack_damage, 0)
	var safe_hit_count := maxi(hit_count, 1)
	var base_damage := floori(float(total_damage) / float(safe_hit_count))
	var extra_damage := total_damage % safe_hit_count
	return base_damage + 1 if hit_index < extra_damage else base_damage


func _on_detection_body_entered(body: Node2D) -> void:
	if is_dead:
		return

	if body.is_in_group("player") and _has_line_of_sight(body):
		player = body


func _on_detection_body_exited(_body: Node2D) -> void:
	pass


func _play_animation(animation_name: StringName) -> void:
	if is_dead:
		return

	if not animation_player.has_animation(animation_name):
		push_warning("Missing animation: " + String(animation_name))
		return

	if animation_player.current_animation == animation_name:
		return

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

	if current_health <= 0:
		_die()
		return

	if state == EnemyState.PATROL and _is_valid_living_player(attacker):
		player = attacker
		_begin_chase()


func _die() -> void:
	if is_dead:
		return
	_on_enemy_died()

	is_dead = true
	knockback_velocity = Vector2.ZERO
	knockback_timer = 0.0
	state = EnemyState.DEAD

	attack_token += 1

	velocity = Vector2.ZERO
	can_attack = false
	attack_in_progress = false
	patrol_active = false
	player = null

	attack_thrust_velocity = 0.0
	attack_thrust_distance_remaining = 0.0
	hitbox_activation_pending = false
	attack_phase = 0
	attack_elapsed = 0.0

	attack_hitbox.set_deferred("monitoring", false)
	detection_range.set_deferred("monitoring", false)

	animation_player.stop()

	if attack_audio.playing:
		attack_audio.stop()

	_cleanup_damage_tween()
	_set_damage_flash(0.0)

	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)

	print("Dual axe enemy defeated.")
	queue_free()
