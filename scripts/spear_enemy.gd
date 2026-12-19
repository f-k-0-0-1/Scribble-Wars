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
@export var chase_speed: float = 125.0
@export var strafe_speed: float = 34.0
@export var patrol_enabled: bool = true
@export var rotation_offset_degrees: float = 150.0
@export var body_collision_radius: float = 20.0

@export_group("Combat")
@export var attack_range: float = 58.0
@export var attack_separation_distance: float = 0.0
@export var attack_damage: int = 12
@export var attack_cooldown: float = 0.95
@export var attack_windup: float = 0.34
@export var attack_active_time: float = 0.18
@export var attack_recovery: float = 0.22
@export var attack_lunge_speed: float = 220.0

@export_group("Animations")
@export var idle_animation: StringName = &"idle"
@export var move_animation: StringName = &"move"
@export var attack_animation: StringName = &"attack"

@export_group("Shield Interaction")
@export var shield_hitbox_group: StringName = &"shield_hitboxes"
@export var shield_block_method: StringName = &"block_by_shield"
@export var play_block_sound: bool = true

var state: EnemyState = EnemyState.PATROL
var player: Node2D

var can_attack: bool = true
var attack_in_progress: bool = false
var attack_hit_targets: Array[Node2D] = []
var blocked_this_attack: bool = false
var returning_to_patrol: bool = false
var _strafe_phase: float = 0.0
var _lunge_active: bool = false
var _lunge_dir: Vector2 = Vector2.RIGHT

@onready var enemy_collision_shape: CollisionShape2D = $CollisionShape2D
@onready var weapon_pivot: Node2D = $WeaponPivot
@onready var spear_sprite: Sprite2D = $WeaponPivot/SpearSprite
@onready var left_hand_sprite: Sprite2D = $WeaponPivot/LeftHandSprite
@onready var right_hand_sprite: Sprite2D = $WeaponPivot/RightHandSprite

@onready var spear_hitbox: Area2D = $WeaponPivot/SpearHitbox
@onready var spear_collision: CollisionShape2D = $WeaponPivot/SpearHitbox/CollisionShape2D

@onready var detection_range: Area2D = $DetectionRange
@onready var detection_shape: CollisionShape2D = $DetectionRange/CollisionShape2D

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var attack_audio: AudioStreamPlayer2D = $AudioStreamPlayer2D


func _init() -> void:
	body_sprite_path = ^"BodySprite"


func set_network_authority(is_authority: bool) -> void:
	super.set_network_authority(is_authority)
	if not is_node_ready():
		return
	if is_instance_valid(spear_hitbox) and not is_authority:
		spear_hitbox.set_deferred("monitoring", false)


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
			"SpearEnemy must be a child of PathFollow2D "
			+ "to use path patrol."
		)

	if detection_shape.shape is CircleShape2D:
		detection_shape.shape = detection_shape.shape.duplicate()
		detection_shape.shape.radius = detection_radius

	spear_hitbox.monitoring = false

	if not spear_hitbox.area_entered.is_connected(_on_spear_hitbox_area_entered):
		spear_hitbox.area_entered.connect(_on_spear_hitbox_area_entered)

	if not spear_hitbox.body_entered.is_connected(_on_spear_hitbox_body_entered):
		spear_hitbox.body_entered.connect(_on_spear_hitbox_body_entered)

	if not detection_range.body_entered.is_connected(_on_detection_body_entered):
		detection_range.body_entered.connect(_on_detection_body_entered)

	if not detection_range.body_exited.is_connected(_on_detection_body_exited):
		detection_range.body_exited.connect(_on_detection_body_exited)

	_play_animation(idle_animation)
	_strafe_phase = randf() * TAU


func _physics_process(delta: float) -> void:
	if not _network_can_simulate() or is_dead or state == EnemyState.DEAD:
		return

	if update_stagger(delta):
		if attack_in_progress:
			_finish_attack_early()
			state = EnemyState.CHASE
			_reset_attack_cooldown()
		return

	if knockback_timer > 0.0:
		_process_standard_knockback(delta)
		return

	_find_player_if_needed()

	if not _is_valid_living_player(player):
		player = null
		if state == EnemyState.CHASE:
			_return_to_patrol()
		elif state == EnemyState.PATROL:
			_update_patrol(delta)
		return

	var distance_to_player := global_position.distance_to(player.global_position)

	match state:
		EnemyState.PATROL:
			if (
				distance_to_player <= detection_radius
				and _has_line_of_sight(player)
			):
				_begin_chase()
			else:
				_update_patrol(delta)

		EnemyState.CHASE:
			if distance_to_player > lose_target_distance or not _has_line_of_sight(player):
				_lose_player()
				return

			if distance_to_player <= attack_range:
				_face_direction(player.global_position - global_position)
				if can_attack and not attack_in_progress:
					if SQUAD_TACTICS.try_acquire_attack_slot(self, 2, 1.2):
						velocity = Vector2.ZERO
						_start_attack()
					else:
						velocity = _compute_squad_flank_velocity(player, attack_range * 1.32, maxf(strafe_speed * 1.45, 88.0))
						move_and_slide()
						_play_animation(move_animation)
				else:
					velocity = Vector2.ZERO
			else:
				_chase_player(delta)

		EnemyState.ATTACK:
			if not _is_valid_living_player(player) or not _has_line_of_sight(player):
				_lose_player()
				return

			if _lunge_active:
				velocity = _lunge_dir * attack_lunge_speed
				move_and_slide()
			else:
				_maintain_attack_separation()
			if spear_hitbox.monitoring and not blocked_this_attack:
				for area in spear_hitbox.get_overlapping_areas():
					_handle_shield_collision(area)
				for body in spear_hitbox.get_overlapping_bodies():
					_apply_spear_hit(body)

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
		velocity = Vector2.ZERO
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
	_strafe_phase += delta * 2.4
	var perp := Vector2(-direction.y, direction.x) * sin(_strafe_phase) * strafe_speed

	var distance_to_move := maxf(distance - _minimum_player_separation(), 0.0)
	var step_speed := minf(
		maxf(chase_speed, 0.0),
		distance_to_move / maxf(delta, 0.001)
	)
	velocity = direction * step_speed + (perp if distance > attack_range * 1.15 else Vector2.ZERO)
	move_and_slide()

	_play_animation(move_animation)


func _minimum_player_separation() -> float:
	var player_shape := player.get_node_or_null("CollisionShape2D") as CollisionShape2D if is_instance_valid(player) else null
	return (
		_get_circle_radius(enemy_collision_shape)
		+ _get_circle_radius(player_shape)
		+ maxf(attack_separation_distance, 4.0)
	)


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
	state = EnemyState.PATROL
	velocity = Vector2.ZERO
	spear_hitbox.set_deferred("monitoring", false)
	weapon_pivot.position = Vector2.ZERO
	weapon_pivot.rotation = 0.0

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


func _maintain_attack_separation() -> void:
	if not is_instance_valid(player):
		return

	var offset := global_position - player.global_position
	var distance := offset.length()
	var required_sep := maxf(attack_separation_distance, _minimum_player_separation())

	if distance < required_sep:
		var direction := offset / distance if distance > 0.001 else Vector2.RIGHT
		global_position = player.global_position + direction * required_sep

	velocity = Vector2.ZERO
	_face_direction(player.global_position - global_position)


func _start_attack() -> void:
	if state != EnemyState.CHASE or is_dead or attack_in_progress or not can_attack:
		return

	state = EnemyState.ATTACK
	attack_in_progress = true
	can_attack = false
	blocked_this_attack = false
	attack_hit_targets.clear()

	velocity = Vector2.ZERO

	if is_instance_valid(player):
		_lunge_dir = (player.global_position - global_position).normalized()
		_face_direction(_lunge_dir)

	_lunge_active = false
	_maintain_attack_separation()
	show_telegraph_glint(Color(1.0, 0.38, 0.2, 1.0), "!")
	_play_animation(attack_animation)

	if attack_audio.stream != null:
		attack_audio.play()

	await get_tree().create_timer(attack_windup).timeout

	if not is_inside_tree() or is_dead or blocked_this_attack or is_staggered:
		_finish_attack_early()
		return

	if not _is_valid_living_player(player) or not _has_line_of_sight(player):
		_finish_attack_early()
		if not is_dead:
			_lose_player()
		return

	_lunge_dir = (player.global_position - global_position).normalized()
	_face_direction(_lunge_dir)
	_lunge_active = true
	spear_hitbox.set_deferred("monitoring", true)

	await get_tree().physics_frame

	if not is_inside_tree() or is_dead or blocked_this_attack or is_staggered:
		_finish_attack_early()
		return

	if not _is_valid_living_player(player) or not _has_line_of_sight(player):
		_finish_attack_early()
		if not is_dead:
			_lose_player()
		return

	if spear_hitbox.monitoring:
		for area in spear_hitbox.get_overlapping_areas():
			_handle_shield_collision(area)

		for body in spear_hitbox.get_overlapping_bodies():
			_apply_spear_hit(body)

	await get_tree().create_timer(attack_active_time).timeout

	if not is_inside_tree() or is_dead or blocked_this_attack or is_staggered:
		_finish_attack_early()
		return

	_lunge_active = false
	spear_hitbox.set_deferred("monitoring", false)

	await get_tree().create_timer(attack_recovery).timeout

	if not is_inside_tree() or is_dead:
		_finish_attack_early()
		return

	attack_in_progress = false
	SQUAD_TACTICS.release_attack_slot(self)
	state = EnemyState.CHASE
	_play_animation(move_animation)

	_reset_attack_cooldown()


func _finish_attack_early() -> void:
	SQUAD_TACTICS.release_attack_slot(self)
	_lunge_active = false
	spear_hitbox.set_deferred("monitoring", false)
	attack_in_progress = false
	weapon_pivot.position = Vector2.ZERO
	weapon_pivot.rotation = 0.0


func _reset_attack_cooldown() -> void:
	await get_tree().create_timer(attack_cooldown).timeout

	if is_inside_tree() and not is_dead:
		can_attack = true


func _on_spear_hitbox_area_entered(area: Area2D) -> void:
	if is_dead or state != EnemyState.ATTACK or not spear_hitbox.monitoring:
		return

	_handle_shield_collision(area)


func _handle_shield_collision(area: Area2D) -> void:
	if not is_instance_valid(area) or not area.is_in_group(shield_hitbox_group):
		return

	if blocked_this_attack or not is_instance_valid(player):
		return

	var shield_node := _find_shield_owner(area, player)
	if not is_instance_valid(shield_node) or not bool(shield_node.get("blocking_active")):
		return

	var blocked := false
	if shield_node.has_method("try_block_melee_attack"):
		blocked = bool(shield_node.call("try_block_melee_attack", self))
	else:
		blocked = true

	if blocked:
		on_blocked_by_shield(shield_node)


func on_blocked_by_shield(shield: Node2D) -> void:
	if is_dead or state != EnemyState.ATTACK or blocked_this_attack:
		return

	blocked_this_attack = true
	if is_instance_valid(player) and player not in attack_hit_targets:
		attack_hit_targets.append(player)

	spear_hitbox.set_deferred("monitoring", false)
	_apply_block_knockback(shield)
	_finish_attack_early()

	state = EnemyState.CHASE
	_play_animation(move_animation)
	_reset_attack_cooldown()


func on_parried_by_shield(parrier: Node2D) -> void:
	if is_dead:
		return
	blocked_this_attack = true
	spear_hitbox.set_deferred("monitoring", false)
	_finish_attack_early()
	state = EnemyState.CHASE
	_reset_attack_cooldown()
	super.on_parried_by_shield(parrier)


func _apply_block_knockback(source: Node2D) -> void:
	if not is_instance_valid(source) or is_dead:
		return

	var direction := global_position - source.global_position
	if direction.length_squared() < 0.001:
		direction = Vector2.RIGHT.rotated(global_rotation)

	knockback_velocity = direction.normalized() * knockback_force
	knockback_timer = maxf(knockback_duration, 0.0)


func _on_spear_hitbox_body_entered(body: Node2D) -> void:
	if is_dead or state != EnemyState.ATTACK:
		return

	if not spear_hitbox.monitoring or blocked_this_attack:
		return

	_apply_spear_hit(body)


func _apply_spear_hit(body: Node2D) -> void:
	if is_dead or not body.is_in_group("player"):
		return

	if blocked_this_attack or body in attack_hit_targets:
		return

	if not _has_line_of_sight(body):
		return

	attack_hit_targets.append(body)

	if body.has_method("take_damage"):
		body.take_damage(attack_damage, self)
	else:
		push_warning("Player needs a take_damage(amount, attacker) method.")


func _on_detection_body_entered(body: Node2D) -> void:
	if is_dead:
		return

	if body.is_in_group("player") and _has_line_of_sight(body):
		player = body


func _on_detection_body_exited(body: Node2D) -> void:
	if body == player:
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

	velocity = Vector2.ZERO
	can_attack = false
	attack_in_progress = false
	patrol_active = false
	player = null

	spear_hitbox.set_deferred("monitoring", false)
	detection_range.set_deferred("monitoring", false)

	if attack_audio.playing:
		attack_audio.stop()

	_cleanup_damage_tween()
	_set_damage_flash(0.0)

	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)

	print("Spear enemy defeated.")
	queue_free()
