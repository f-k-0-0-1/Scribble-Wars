extends "res://scripts/enemy_base.gd"

@export_group("Detection and Combat")
@export var detection_radius: float = 420.0
@export var fire_interval: float = 1.4
@export var minimum_shoot_distance: float = 65.0
@export var bow_rotation_offset_degrees: float = 115.0
@export var arrow_scene: PackedScene
@export var lead_aim_factor: float = 0.22

@export_flags_2d_physics var line_of_sight_collision_mask: int = 1

@export_group("Patrol")
@export var patrol_speed: float = 50.0
@export var patrol_enabled: bool = true
@export var pause_patrol_while_aiming: bool = true
@export var patrol_rotation_offset_degrees: float = 0.0

@export_group("Animations")
@export var idle_animation: StringName = &"idle"
@export var move_animation: StringName = &"move"
@export var shoot_animation: StringName = &"shoot"

var player: Node2D
var can_shoot: bool = true
var player_in_range: bool = false

var shot_pending: bool = false
var shot_target_position: Vector2 = Vector2.ZERO
var shot_cooldown_running: bool = false

var is_shooting: bool = false
var current_movement_animation: StringName = &""
var _aggro_alert_timer: float = 0.0

@onready var bow_pivot: Node2D = $BowPivot
@onready var arrow_spawn: Marker2D = $BowPivot/Marker2D
@onready var bow_with_arrow: Sprite2D = $BowPivot/BowWithArrow
@onready var bow_without_arrow: Sprite2D = $BowPivot/BowWithoutArrow

@onready var right_hand_pivot: Node2D = $BowPivot/RightHandPivot
@onready var left_hand_pivot: Node2D = $BowPivot/LeftHandPivot

@onready var detection_range: Area2D = $DetectionRange
@onready var detection_shape: CollisionShape2D = $DetectionRange/CollisionShape2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("enemy")

	_init_health()
	_setup_damage_shader()

	patrol_follower = get_parent() as PathFollow2D
	patrol_active = patrol_enabled

	if patrol_enabled and patrol_follower == null:
		push_warning(
			"ArcherEnemy must be a child of PathFollow2D "
			+ "to use path patrol."
		)

	if is_instance_valid(patrol_follower):
		patrol_follower.loop = false
		patrol_follower.rotates = false

		var path := patrol_follower.get_parent() as Path2D
		if path and path.curve:
			patrol_follower.progress = clampf(
				patrol_follower.progress,
				0.0,
				path.curve.get_baked_length()
			)

	if detection_shape.shape is CircleShape2D:
		detection_shape.shape = detection_shape.shape.duplicate()
		detection_shape.shape.radius = detection_radius

	if not detection_range.body_entered.is_connected(_on_body_entered):
		detection_range.body_entered.connect(_on_body_entered)

	if not detection_range.body_exited.is_connected(_on_body_exited):
		detection_range.body_exited.connect(_on_body_exited)

	if not animation_player.animation_finished.is_connected(_on_animation_finished):
		animation_player.animation_finished.connect(_on_animation_finished)

	bow_with_arrow.visible = true
	bow_without_arrow.visible = false

	_update_patrol_facing()
	_update_movement_animation()

	call_deferred("_find_existing_player")


func _physics_process(delta: float) -> void:
	if not _network_can_simulate() or is_dead:
		return

	if _aggro_alert_timer > 0.0:
		_aggro_alert_timer = maxf(_aggro_alert_timer - delta, 0.0)

	if update_stagger(delta):
		shot_pending = false
		is_shooting = false
		return

	if knockback_timer > 0.0:
		_process_standard_knockback(delta)
		return

	if not _is_valid_living_player(player):
		player = null
		player_in_range = false
		_find_player()

	if is_instance_valid(player):
		player_in_range = (
			_aggro_alert_timer > 0.0
			or global_position.distance_to(player.global_position) <= detection_radius
		)
	else:
		player_in_range = false

	var can_see_player := (
		_has_valid_shooting_target()
		and has_line_of_sight()
	)

	var should_pause_patrol := (
		pause_patrol_while_aiming
		and can_see_player
	)

	if patrol_active and not should_pause_patrol:
		_advance_patrol_follower(patrol_speed, delta)
		_update_patrol_facing()

	_update_movement_animation(should_pause_patrol)

	if not can_see_player:
		return

	var aim_direction: Vector2 = player.global_position - bow_pivot.global_position
	var desired_bow_global_rotation := (
		aim_direction.angle()
		+ deg_to_rad(bow_rotation_offset_degrees)
	)
	bow_pivot.rotation = desired_bow_global_rotation - global_rotation

	var distance_to_player := global_position.distance_to(player.global_position)
	if distance_to_player < minimum_shoot_distance:
		return

	if can_shoot and not shot_cooldown_running:
		shoot_arrow()


func _update_patrol_facing() -> void:
	var world_direction := _sample_patrol_direction(2.0)
	if world_direction == Vector2.ZERO:
		return

	global_rotation = (
		world_direction.angle()
		+ deg_to_rad(patrol_rotation_offset_degrees)
	)


func _update_movement_animation(should_pause_patrol: bool = false) -> void:
	if is_dead or is_shooting:
		return

	var is_moving := (
		patrol_active
		and is_instance_valid(patrol_follower)
		and patrol_speed > 0.0
		and not should_pause_patrol
	)

	var desired_animation: StringName = move_animation if is_moving else idle_animation
	if current_movement_animation == desired_animation:
		return

	if not animation_player.has_animation(desired_animation):
		push_warning("Missing animation: " + String(desired_animation))
		return

	current_movement_animation = desired_animation
	animation_player.play(desired_animation)


func _has_valid_shooting_target() -> bool:
	return _is_valid_living_player(player) and player_in_range


func has_line_of_sight() -> bool:
	return _has_line_of_sight_to(
		bow_pivot.global_position,
		player,
		line_of_sight_collision_mask
	)


func _find_player() -> void:
	player = _find_living_player()


func _find_existing_player() -> void:
	_find_player()

	if is_instance_valid(player):
		player_in_range = (
			global_position.distance_to(player.global_position)
			<= detection_radius
		)


func _on_body_entered(body: Node2D) -> void:
	if is_dead:
		return

	if body.is_in_group("player") and _is_valid_living_player(body):
		player = body
		player_in_range = true


func _on_body_exited(body: Node2D) -> void:
	if body == player:
		player_in_range = false


func shoot_arrow() -> void:
	if is_dead or not can_shoot or not player_in_range:
		return

	if not _is_valid_living_player(player) or not has_line_of_sight():
		return

	if arrow_scene == null:
		push_warning("Assign arrow_scene in the ArcherEnemy Inspector.")
		return

	if not animation_player.has_animation(shoot_animation):
		push_warning("Missing shooting animation: " + String(shoot_animation))
		return

	can_shoot = false
	shot_cooldown_running = true
	shot_pending = true
	is_shooting = true
	current_movement_animation = &""

	var lead_offset := Vector2.ZERO
	if player is CharacterBody2D:
		lead_offset = (player as CharacterBody2D).velocity * lead_aim_factor
	shot_target_position = player.global_position + lead_offset
	if is_instance_valid(arrow_spawn):
		show_aim_telegraph(arrow_spawn.global_position, shot_target_position, 0.28, Color(0.95, 0.25, 0.2, 0.72))

	bow_with_arrow.visible = true
	bow_without_arrow.visible = false

	animation_player.play(shoot_animation)


# Call this from the shoot animation's method-call track
# at the frame when the arrow should leave the bow.
func _release_arrow() -> void:
	if is_dead or not shot_pending:
		return

	shot_pending = false

	if not _is_valid_living_player(player):
		return

	if not player_in_range or not has_line_of_sight():
		return

	if arrow_scene == null:
		return

	var arrow := arrow_scene.instantiate()
	if not arrow.has_method("launch"):
		push_error("Arrow scene must have a launch() method.")
		arrow.free()
		return

	var current_scene := get_tree().current_scene
	if current_scene == null:
		arrow.free()
		return

	current_scene.add_child(arrow)
	arrow.launch(
		arrow_spawn.global_position,
		shot_target_position,
		self
	)
	var dir := (shot_target_position - arrow_spawn.global_position).normalized()
	COMBAT_VFX.spawn_hit_sparks(current_scene, arrow_spawn.global_position, dir, Color(1.0, 0.85, 0.55, 0.9), 4, 0.2)


func _on_animation_finished(animation_name: StringName) -> void:
	if animation_name != shoot_animation or is_dead:
		return

	bow_with_arrow.visible = true
	bow_without_arrow.visible = false

	shot_pending = false
	is_shooting = false
	current_movement_animation = &""

	_start_shoot_cooldown()

	_update_movement_animation(
		pause_patrol_while_aiming
		and _has_valid_shooting_target()
		and has_line_of_sight()
	)


func _start_shoot_cooldown() -> void:
	if is_dead or not shot_cooldown_running:
		return

	await get_tree().create_timer(fire_interval).timeout

	if is_inside_tree() and not is_dead:
		shot_cooldown_running = false
		can_shoot = true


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
		player_in_range = true
		_aggro_alert_timer = 4.5

	print("Archer health: ", current_health, "/", max_health)

	if current_health <= 0:
		_die()


func _die() -> void:
	if is_dead:
		return
	_on_enemy_died()

	is_dead = true
	knockback_velocity = Vector2.ZERO
	knockback_timer = 0.0
	velocity = Vector2.ZERO

	shot_pending = false
	is_shooting = false
	can_shoot = false
	shot_cooldown_running = false
	patrol_active = false

	_cleanup_damage_tween()
	_set_damage_flash(0.0)

	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)

	if is_instance_valid(detection_range):
		detection_range.set_deferred("monitoring", false)

	print("Archer defeated.")
	queue_free()
