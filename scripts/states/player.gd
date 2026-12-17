
extends CharacterBody2D

const FLOATING_DAMAGE := preload("res://scripts/floating_damage.gd")
const EQUIPMENT_SCRIPT := preload("res://scripts/equipment.gd")
const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")

# Shared player systems stay here (health, equipment, damage, aim lock).
# State-specific input and movement are owned by the FSM state scripts.

# ==================================================
# MOVEMENT
# ==================================================

@export_group("Movement")
@export var SPEED: float = 300.0
@export var hand_rotation_speed: float = 12.0
@export var attack_cooldown: float = 0.22


# ==================================================
# DASH
# ==================================================

@export_group("Dash")
@export var dash_speed: float = 680.0
@export var dash_duration: float = 0.16
@export var dash_cooldown: float = 0.65
@export var dash_invulnerable: bool = true


# ==================================================
# CAMERA SHAKE
# ==================================================

@export_group("Camera Shake")
@export var camera_shake_decay: float = 28.0


# ==================================================
# SWORD COMBO
# ==================================================

@export_group("Sword Combo")
@export_range(0.2, 0.9, 0.05) var combo_window_start_ratio: float = 0.55
@export var combo_recovery_time: float = 0.06


# ==================================================
# AIM LOCK
# ==================================================

@export_group("Aim Lock")
@export var aim_lock_enabled: bool = true
@export var aim_lock_range: float = 160.0


# ==================================================
# BLOCK ORIENTATION
# ==================================================

@export_group("Block Orientation")
@export var shield_forward_offset_degrees: float = 90.0


# ==================================================
# HEALTH
# ==================================================

@export_group("Health")
@export var max_health: int = 100
@export var invulnerability_duration: float = 0.8
@export var hurt_state_duration: float = 0.25


# ==================================================
# DAMAGE EFFECT
# ==================================================

@export_group("Damage Effect")
@export var damage_flash_duration: float = 0.5
@export_range(1, 10, 1) var damage_flash_count: int = 3
@export var hit_haptic_enabled: bool = true
@export_range(10, 500, 5) var hit_haptic_duration_ms: int = 45
@export_range(0.0, 1.0, 0.05) var hit_haptic_amplitude: float = 0.35


# ==================================================
# KNOCKBACK
# ==================================================

@export_group("Knockback")
@export var knockback_force: float = 300.0
@export var knockback_duration: float = 0.18
@export var knockback_decay: float = 12.0


# ==================================================
# EQUIPMENT
# ==================================================

@export_group("Equipment")
@export var starting_right_hand_item: PackedScene
@export var starting_left_hand_item: PackedScene
@export var weapon_loadout: Array[PackedScene] = []


# ==================================================
# SHIELD STAMINA
# ==================================================

@export_group("Shield Stamina")
@export var max_stamina: float = 100.0
@export var stamina_drain_per_second: float = 22.0
@export var stamina_block_hit_cost: float = 18.0
@export var stamina_parry_refund: float = 15.0
@export var stamina_regen_per_second: float = 28.0
@export var stamina_regen_delay: float = 0.75
@export var min_block_stamina: float = 20.0
@export var guard_break_stun_duration: float = 0.65


# ==================================================
# PLAYER STATE
# ==================================================

var current_health: int = 100
var current_stamina: float = 100.0
var is_dead: bool = false
var is_invulnerable: bool = false
var is_blocking: bool = false
var is_guard_broken: bool = false
var block_input_active: bool = false
var can_attack: bool = true
var can_dash: bool = true
var is_dash_invulnerable: bool = false
var current_weapon_index: int = 0

var joystick_direction: Vector2 = Vector2.ZERO
var facing_direction: Vector2 = Vector2.DOWN
var locked_target: Node2D = null

var right_hand_item: Node2D
var left_hand_item: Node2D
var joystick_node: Node
var damage_tween: Tween

var knockback_velocity: Vector2 = Vector2.ZERO
var knockback_timer: float = 0.0
var _camera_shake_strength: float = 0.0
var _dash_tween: Tween
var _dash_cooldown_remaining: float = 0.0
var _stamina_regen_delay_timer: float = 0.0
var _attack_lunge_velocity: Vector2 = Vector2.ZERO
var _attack_lunge_timer: float = 0.0
var _counter_empower_timer: float = 0.0
var _aim_chevron: Polygon2D = null
var _target_diamond: Polygon2D = null
var _footstep_dust_timer: float = 0.0


# ==================================================
# COMBO STATE
# ==================================================

var combo_active: bool = false
var combo_step: int = 0
var combo_window_open: bool = false
var combo_input_queued: bool = false

var _body_speed_before_combo: float = 1.0
var _sword_speed_before_combo: float = 1.0
var _shield_speed_before_combo: float = 1.0

var _dead_cleanup_started: bool = false


# ==================================================
# NODE REFERENCES
# ==================================================

@onready var body_pivot: Node2D = $BodyPivot
@onready var body_sprite: Sprite2D = $BodyPivot/BodySprite
@onready var animation_player: AnimationPlayer = $BodyPivot/AnimationPlayer

@onready var left_hand_pivot: Node2D = $LeftHandPivot
@onready var right_hand_pivot: Node2D = $RightHandPivot

@onready var left_socket: Marker2D = $LeftHandPivot/EquipmentSocket
@onready var right_socket: Marker2D = $RightHandPivot/EquipmentSocket

@onready var state_machine: StateMachine = $StateMachine
@onready var player_camera: Camera2D = get_node_or_null("Camera2D") as Camera2D


signal health_changed(current_health: int, max_health: int)
signal stamina_changed(current_stamina: float, max_stamina: float, is_guard_broken: bool)
signal dash_cooldown_changed(remaining: float, total: float)
signal weapon_changed(weapon_name: String, weapon_icon: Texture2D, weapon_index: int, weapon_count: int)
signal player_died()


# ==================================================
# INITIALIZATION
# ==================================================

func _setup_damage_shader() -> void:
	if not is_instance_valid(body_sprite):
		push_warning("Player: BodySprite node was not found.")
		return

	var shader_material := body_sprite.material as ShaderMaterial

	if shader_material == null:
		push_warning(
			"Player: BodySprite needs a ShaderMaterial using "
			+ "player_damage.gdshader."
		)
		return

	# Give this Player its own independent flash value.
	body_sprite.material = shader_material.duplicate()

	var player_material := body_sprite.material as ShaderMaterial
	player_material.set_shader_parameter("damage_flash", 0.0)


func _ready() -> void:
	add_to_group("player")

	# Process the final rotation correction after ordinary animation updates.
	process_priority = 100

	max_health = maxi(max_health, 1)
	current_health = max_health
	health_changed.emit(current_health, max_health)

	max_stamina = maxf(max_stamina, 1.0)
	current_stamina = max_stamina
	stamina_changed.emit(current_stamina, max_stamina, is_guard_broken)
	dash_cooldown_changed.emit(0.0, maxf(dash_cooldown, 0.05))

	_setup_damage_shader()

	joystick_node = get_tree().get_first_node_in_group("joystick")

	if is_instance_valid(joystick_node):
		_connect_joystick_signals()

	if weapon_loadout.is_empty() and starting_right_hand_item != null:
		weapon_loadout.append(starting_right_hand_item)

	if not weapon_loadout.is_empty():
		equip_weapon_index(0, false)
	elif starting_right_hand_item != null:
		equip_right_hand(starting_right_hand_item)

	if starting_left_hand_item != null:
		equip_left_hand(starting_left_hand_item)

	_setup_aim_indicators()
	state_machine.initialize(self)


# ==================================================
# FSM DISPATCH
# ==================================================

func _process(delta: float) -> void:
	_update_camera_shake(delta)
	_update_dash_cooldown(delta)
	_update_stamina_regen(delta)
	_update_counter_empower(delta)
	_update_aim_indicators(delta)

	if is_instance_valid(state_machine):
		state_machine.update(delta)

	if is_dead:
		return

	if is_blocking:
		# Smooth rotation rather than snapping to each new direction.
		_update_blocking_rotation(delta)


func _physics_process(delta: float) -> void:
	if is_instance_valid(state_machine):
		state_machine.physics_update(delta)


func _unhandled_input(event: InputEvent) -> void:
	if is_dead or not is_instance_valid(state_machine):
		return

	if event.is_action_pressed("swap_weapon"):
		swap_weapon()
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var aim_vec := get_global_mouse_position() - global_position
			if aim_vec.length_squared() > 4.0 and not is_blocking:
				facing_direction = aim_vec.normalized()
				if not combo_active:
					_set_hand_pivots_for_facing_direction()
			attack()
			return
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				start_block()
			else:
				stop_block()
			return

	if event is InputEventKey and event.pressed and not event.echo:
		var key_event := event as InputEventKey
		if key_event.keycode == KEY_J:
			attack()
			return
		if key_event.keycode >= KEY_1 and key_event.keycode <= KEY_4:
			var idx := int(key_event.keycode - KEY_1)
			if idx < weapon_loadout.size() and idx != current_weapon_index:
				if not (
					state_machine.is_in_state("Attack")
					or state_machine.is_in_state("Hurt")
					or state_machine.is_in_state("Dash")
					or state_machine.is_in_state("Dead")
				):
					equip_weapon_index(idx, true)
					AudioManager.play_button_click()
					return

	state_machine.handle_input(event)


# ==================================================
# INPUT / FSM REQUESTS
# ==================================================

func _connect_joystick_signals() -> void:
	var movement_callback := Callable(self, "_on_joystick_moved")
	var attack_callback := Callable(self, "attack")
	var block_callback := Callable(self, "start_block")
	var unblock_callback := Callable(self, "stop_block")

	if joystick_node.has_signal("joystick_moved"):
		if not joystick_node.is_connected(
			"joystick_moved",
			movement_callback
		):
			joystick_node.connect(
				"joystick_moved",
				movement_callback
			)

	if joystick_node.has_signal("sword_pressed"):
		if not joystick_node.is_connected(
			"sword_pressed",
			attack_callback
		):
			joystick_node.connect(
				"sword_pressed",
				attack_callback
			)

	if joystick_node.has_signal("shield_pressed"):
		if not joystick_node.is_connected(
			"shield_pressed",
			block_callback
		):
			joystick_node.connect(
				"shield_pressed",
				block_callback
			)

	if joystick_node.has_signal("shield_released"):
		if not joystick_node.is_connected(
			"shield_released",
			unblock_callback
		):
			joystick_node.connect(
				"shield_released",
				unblock_callback
			)

	var dash_callback := Callable(self, "dash")
	if joystick_node.has_signal("dash_pressed"):
		if not joystick_node.is_connected(
			"dash_pressed",
			dash_callback
		):
			joystick_node.connect(
				"dash_pressed",
				dash_callback
			)

	var swap_callback := Callable(self, "swap_weapon")
	if joystick_node.has_signal("swap_pressed"):
		if not joystick_node.is_connected(
			"swap_pressed",
			swap_callback
		):
			joystick_node.connect(
				"swap_pressed",
				swap_callback
			)

	_sync_joystick_weapon_visual()


func _on_joystick_moved(direction: Vector2) -> void:
	joystick_direction = direction.limit_length(1.0)


func get_movement_direction() -> Vector2:
	var keyboard_direction := Input.get_vector(
		"left",
		"right",
		"up",
		"down"
	)

	return (
		keyboard_direction + joystick_direction
	).limit_length(1.0)


func attack() -> void:
	if is_dead or is_blocking or not can_attack:
		if (
			is_instance_valid(state_machine)
			and state_machine.is_in_state("Attack")
			and not is_dead
			and not is_blocking
		):
			var active_attack := state_machine.current_state as AttackState

			if active_attack != null:
				active_attack.queue_combo_input()

		return

	if not is_instance_valid(right_hand_item):
		return

	if (
		state_machine.is_in_state("Idle")
		or state_machine.is_in_state("Move")
	):
		state_machine.transition_to("Attack")


func start_block() -> void:
	if is_dead:
		return

	if state_machine.is_in_state("Dead"):
		return

	if is_guard_broken or current_stamina <= 0.5:
		return

	block_input_active = true

	# Do not interrupt an active combo; AttackState checks block_input_active on finish.
	if is_blocking or state_machine.is_in_state("Attack"):
		return

	# A block request received during Hurt is remembered.
	if state_machine.is_in_state("Hurt"):
		return

	if (
		state_machine.is_in_state("Idle")
		or state_machine.is_in_state("Move")
	):
		state_machine.transition_to("Block")


func stop_block() -> void:
	block_input_active = false

	if not is_instance_valid(state_machine) or is_dead:
		return

	if state_machine.is_in_state("Block"):
		state_machine.transition_to(
			_get_locomotion_state_name()
		)


func dash() -> void:
	if is_dead or not can_dash or not is_instance_valid(state_machine):
		return

	if (
		state_machine.is_in_state("Dead")
		or state_machine.is_in_state("Hurt")
		or state_machine.is_in_state("Dash")
	):
		return

	if state_machine.has_node("Dash"):
		state_machine.transition_to("Dash")


func _play_dash_visuals() -> void:
	if _dash_tween != null and _dash_tween.is_valid():
		_dash_tween.kill()
	if is_instance_valid(body_pivot):
		_dash_tween = create_tween()
		body_pivot.modulate.a = 0.65
		body_pivot.scale = Vector2(1.18, 0.84)
		_dash_tween.tween_property(body_pivot, "scale", Vector2.ONE, maxf(dash_duration, 0.05))


func _reset_dash_visuals() -> void:
	if _dash_tween != null and _dash_tween.is_valid():
		_dash_tween.kill()
	if is_instance_valid(body_pivot):
		body_pivot.modulate.a = 1.0
		body_pivot.scale = Vector2.ONE


func _start_dash_cooldown() -> void:
	_dash_cooldown_remaining = maxf(dash_cooldown, 0.05)
	can_dash = false
	dash_cooldown_changed.emit(_dash_cooldown_remaining, maxf(dash_cooldown, 0.05))


func _update_dash_cooldown(delta: float) -> void:
	if is_dead or _dash_cooldown_remaining <= 0.0:
		return
	var total := maxf(dash_cooldown, 0.05)
	_dash_cooldown_remaining = maxf(_dash_cooldown_remaining - delta, 0.0)
	dash_cooldown_changed.emit(_dash_cooldown_remaining, total)
	if _dash_cooldown_remaining <= 0.0:
		can_dash = true


func consume_stamina(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	current_stamina = maxf(current_stamina - amount, 0.0)
	_stamina_regen_delay_timer = maxf(stamina_regen_delay, 0.0)
	stamina_changed.emit(current_stamina, max_stamina, is_guard_broken)
	if current_stamina <= 0.0 and is_blocking:
		trigger_guard_break()


func restore_stamina(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	current_stamina = minf(current_stamina + amount, max_stamina)
	if is_guard_broken and current_stamina >= min_block_stamina:
		is_guard_broken = false
	stamina_changed.emit(current_stamina, max_stamina, is_guard_broken)


func on_shield_absorbed_hit(was_parry: bool) -> void:
	if was_parry:
		restore_stamina(stamina_parry_refund)
	else:
		consume_stamina(stamina_block_hit_cost)


func trigger_guard_break() -> void:
	if is_dead or is_guard_broken:
		return
	is_guard_broken = true
	block_input_active = false
	stop_block()
	_stamina_regen_delay_timer = maxf(stamina_regen_delay, 0.0)
	add_camera_shake(8.0)

	var scene := get_tree().current_scene
	if scene != null:
		FLOATING_DAMAGE.spawn(
			scene,
			global_position,
			"GUARD BREAK!",
			Color(1.0, 0.38, 0.18, 1.0),
			18
		)

	stamina_changed.emit(current_stamina, max_stamina, is_guard_broken)
	if is_instance_valid(state_machine) and not state_machine.is_in_state("Dead"):
		state_machine.transition_to(
			"Hurt",
			{"duration": maxf(guard_break_stun_duration, 0.15)}
		)


func _update_stamina_regen(delta: float) -> void:
	if is_dead or is_blocking:
		return
	if _stamina_regen_delay_timer > 0.0:
		_stamina_regen_delay_timer = maxf(_stamina_regen_delay_timer - delta, 0.0)
		return
	if current_stamina < max_stamina:
		current_stamina = minf(current_stamina + stamina_regen_per_second * delta, max_stamina)
		if is_guard_broken and current_stamina >= min_block_stamina:
			is_guard_broken = false
		stamina_changed.emit(current_stamina, max_stamina, is_guard_broken)


func swap_weapon() -> void:
	if is_dead or weapon_loadout.size() <= 1 or not is_instance_valid(state_machine):
		return
	if (
		state_machine.is_in_state("Attack")
		or state_machine.is_in_state("Hurt")
		or state_machine.is_in_state("Dash")
		or state_machine.is_in_state("Dead")
	):
		return

	var next_index := (current_weapon_index + 1) % weapon_loadout.size()
	equip_weapon_index(next_index, true)
	AudioManager.play_button_click()


func equip_weapon_index(index: int, show_popup: bool = true) -> void:
	if weapon_loadout.is_empty() or index < 0 or index >= weapon_loadout.size():
		return
	var target_scene: PackedScene = weapon_loadout[index]
	if target_scene == null:
		return

	current_weapon_index = index
	equip_right_hand(target_scene)
	if is_blocking and is_instance_valid(right_hand_item):
		right_hand_item.call("block")

	var w_name := "Weapon"
	var w_icon: Texture2D = null
	if is_instance_valid(right_hand_item):
		var name_val: Variant = right_hand_item.get("item_name")
		if name_val != null:
			w_name = String(name_val)
		w_icon = right_hand_item.get("weapon_icon") as Texture2D

	weapon_changed.emit(w_name, w_icon, current_weapon_index, weapon_loadout.size())
	_sync_joystick_weapon_visual()
	if show_popup and is_inside_tree():
		var scene := get_tree().current_scene
		if scene != null:
			FLOATING_DAMAGE.spawn(
				scene,
				global_position,
				w_name.to_upper(),
				Color(0.95, 0.95, 0.95, 1.0),
				14
			)


func add_camera_shake(amount: float) -> void:
	_camera_shake_strength = clampf(maxf(_camera_shake_strength, amount), 0.0, 24.0)


func _update_camera_shake(delta: float) -> void:
	if not is_instance_valid(player_camera):
		return
	if _camera_shake_strength <= 0.05:
		_camera_shake_strength = 0.0
		player_camera.offset = Vector2.ZERO
		return
	player_camera.offset = Vector2(
		randf_range(-_camera_shake_strength, _camera_shake_strength),
		randf_range(-_camera_shake_strength, _camera_shake_strength)
	)
	_camera_shake_strength = move_toward(_camera_shake_strength, 0.0, camera_shake_decay * delta)


func _transition_to_locomotion() -> void:
	if not is_instance_valid(state_machine):
		return

	state_machine.transition_to(
		_get_locomotion_state_name()
	)


func _get_locomotion_state_name() -> StringName:
	if (
		get_movement_direction().length_squared() > 0.001
		or knockback_timer > 0.0
	):
		return &"Move"

	return &"Idle"


# ==================================================
# MOVEMENT HELPERS USED BY STATES
# ==================================================

func _apply_state_movement(
	delta: float,
	update_facing: bool = true
) -> void:
	var direction: Vector2 = get_movement_direction()

	if knockback_timer > 0.0:
		knockback_timer = maxf(
			knockback_timer - delta,
			0.0
		)

		velocity = knockback_velocity

		knockback_velocity = knockback_velocity.move_toward(
			Vector2.ZERO,
			maxf(knockback_force * knockback_decay, 0.0) * delta
		)

		if knockback_timer <= 0.0:
			knockback_velocity = Vector2.ZERO
	else:
		if _attack_lunge_timer > 0.0:
			_attack_lunge_timer = maxf(_attack_lunge_timer - delta, 0.0)
			velocity = direction * (SPEED * 0.45) + _attack_lunge_velocity
			_attack_lunge_velocity = _attack_lunge_velocity.move_toward(Vector2.ZERO, 1600.0 * delta)
		else:
			var target_vel := direction * SPEED
			var accel := 2500.0 if direction.length_squared() > 0.001 else 2800.0
			velocity = velocity.move_toward(target_vel, accel * delta)
			if direction.length_squared() > 0.01 and is_inside_tree():
				_footstep_dust_timer += delta
				if _footstep_dust_timer >= 0.24:
					_footstep_dust_timer = 0.0
					var scene := get_tree().current_scene
					if scene != null:
						COMBAT_VFX.spawn_footstep_dust(scene, global_position)
			else:
				_footstep_dust_timer = 0.12

	if is_instance_valid(body_pivot) and not combo_active:
		var target_tilt := clampf(velocity.x / maxf(SPEED, 1.0), -1.0, 1.0) * 0.075
		body_pivot.rotation = lerp_angle(body_pivot.rotation, target_tilt, 1.0 - exp(-14.0 * delta))

	if (
		update_facing
		and direction.length_squared() > 0.001
		and not combo_active
	):
		facing_direction = direction.normalized()

		if not is_blocking:
			_update_hands(delta)

	move_and_slide()


func _apply_knockback_movement(delta: float) -> void:
	if knockback_timer > 0.0:
		knockback_timer = maxf(
			knockback_timer - delta,
			0.0
		)

		velocity = knockback_velocity

		knockback_velocity = knockback_velocity.move_toward(
			Vector2.ZERO,
			maxf(knockback_force * knockback_decay, 0.0) * delta
		)

		if knockback_timer <= 0.0:
			knockback_velocity = Vector2.ZERO
	else:
		velocity = Vector2.ZERO

	move_and_slide()


func _play_current_locomotion_animation() -> void:
	if combo_active or is_dead:
		return

	var direction: Vector2 = get_movement_direction()

	if direction.length_squared() > 0.001 or knockback_timer > 0.0:
		_play_animation("move")
	else:
		_play_animation("idle")


# ==================================================
# SMOOTH HAND ROTATION
# ==================================================

func _get_rotation_weight(delta: float) -> float:
	# Frame-rate-independent smoothing. This prevents abrupt snapping
	# and produces consistent rotation at different frame rates.
	return 1.0 - exp(-maxf(hand_rotation_speed, 0.0) * delta)


func _update_hands(delta: float) -> void:
	var target_angle: float = facing_direction.angle() + PI / 2.0
	var weight: float = _get_rotation_weight(delta)

	left_hand_pivot.rotation = lerp_angle(
		left_hand_pivot.rotation,
		target_angle,
		weight
	)

	right_hand_pivot.rotation = lerp_angle(
		right_hand_pivot.rotation,
		target_angle,
		weight
	)


func _set_hand_pivots_for_facing_direction() -> void:
	# Retained for compatibility with existing state scripts that use
	# this helper when they explicitly need an immediate orientation.
	var target_angle: float = facing_direction.angle() + PI / 2.0

	left_hand_pivot.rotation = target_angle
	right_hand_pivot.rotation = target_angle


func _update_blocking_rotation(delta: float) -> void:
	# Rotate the hands smoothly using the same method as normal movement.
	_update_hands(delta)

	# Then smoothly align the Shield with the current facing direction.
	_orient_blocking_shield(delta)


# ==================================================
# AIM LOCK
# ==================================================

func _acquire_aim_lock_target() -> Node2D:
	if not aim_lock_enabled:
		return null

	var nearest_enemy: Node2D = null
	var effective_range := aim_lock_range
	if is_instance_valid(right_hand_item) and right_hand_item.has_method("get_effective_aim_range"):
		effective_range = float(right_hand_item.call("get_effective_aim_range", aim_lock_range))
	var nearest_distance: float = maxf(effective_range, 0.0)

	for candidate in get_tree().get_nodes_in_group("enemy"):
		if not candidate is Node2D:
			continue

		var enemy := candidate as Node2D

		if enemy == self or enemy.is_queued_for_deletion():
			continue

		if not enemy.has_method("take_damage"):
			continue

		var enemy_is_dead: bool = false

		for property_info in enemy.get_property_list():
			if StringName(property_info["name"]) == &"is_dead":
				enemy_is_dead = bool(enemy.get("is_dead"))
				break

		if enemy_is_dead:
			continue

		var distance: float = global_position.distance_to(
			enemy.global_position
		)

		if distance <= nearest_distance:
			nearest_distance = distance
			nearest_enemy = enemy

	return nearest_enemy


func _update_aim_lock() -> void:
	if (
		not is_instance_valid(locked_target)
		or locked_target.is_queued_for_deletion()
	):
		locked_target = null
		return

	var target_direction: Vector2 = (
		locked_target.global_position - global_position
	)

	if target_direction.length_squared() < 0.001:
		return

	facing_direction = target_direction.normalized()

	# During a combo, maintain aim while allowing the animation to
	# control local hand/sword poses.
	if not is_blocking:
		_set_hand_pivots_for_facing_direction()


func _clear_aim_lock() -> void:
	locked_target = null


# ==================================================
# EQUIPMENT
# ==================================================

func equip_right_hand(scene: PackedScene) -> void:
	if is_instance_valid(right_hand_item):
		if right_hand_item.has_method("stop_action"):
			right_hand_item.call("stop_action")
		if right_hand_item.get_parent() == right_socket:
			right_socket.remove_child(right_hand_item)
		right_hand_item.queue_free()
		right_hand_item = null

	if scene == null:
		return

	var item := scene.instantiate() as Node2D

	if item == null or not is_instance_of(item, EQUIPMENT_SCRIPT):
		push_error("Right-hand item must extend the Equipment class.")
		if item != null:
			item.queue_free()
		return

	right_socket.add_child(item)
	right_hand_item = item
	item.call("reset_pose")


func equip_left_hand(scene: PackedScene) -> void:
	if is_instance_valid(left_hand_item):
		if left_hand_item.has_method("stop_action"):
			left_hand_item.call("stop_action")
		if left_hand_item.get_parent() == left_socket:
			left_socket.remove_child(left_hand_item)
		left_hand_item.queue_free()
		left_hand_item = null

	if scene == null:
		return

	var item := scene.instantiate() as Node2D

	if item == null or not is_instance_of(item, EQUIPMENT_SCRIPT):
		push_error("Left-hand item must extend the Equipment class.")
		if item != null:
			item.queue_free()
		return

	left_socket.add_child(item)
	left_hand_item = item
	item.call("reset_pose")


func _get_item_animation_player(item: Node) -> AnimationPlayer:
	if not is_instance_valid(item):
		return null

	return item.get_node_or_null("AnimationPlayer") as AnimationPlayer


func _capture_combo_animation_speeds() -> void:
	_body_speed_before_combo = animation_player.speed_scale

	var sword_player := _get_item_animation_player(right_hand_item)

	if sword_player != null:
		_sword_speed_before_combo = sword_player.speed_scale

	var shield_player := _get_item_animation_player(left_hand_item)

	if shield_player != null:
		_shield_speed_before_combo = shield_player.speed_scale


func _restore_combo_animation_speeds() -> void:
	if is_instance_valid(animation_player):
		animation_player.speed_scale = _body_speed_before_combo

	var sword_player := _get_item_animation_player(right_hand_item)

	if sword_player != null:
		sword_player.speed_scale = _sword_speed_before_combo

	var shield_player := _get_item_animation_player(left_hand_item)

	if shield_player != null:
		shield_player.speed_scale = _shield_speed_before_combo


# ==================================================
# COMBO ANIMATION HELPERS USED BY ATTACK STATE
# ==================================================

func _play_combo_step(step: int) -> void:
	var animation_name: StringName = _get_combo_animation_name(step)

	# The Player body may use the generic attack animation for steps 2 and 3.
	# The Sword and Shield have their own combo-specific animations.
	var body_animation: StringName = animation_name

	if not animation_player.has_animation(body_animation):
		body_animation = &"attack"

	if animation_player.has_animation(body_animation):
		animation_player.speed_scale = _get_attack_speed_mult()
		animation_player.play(body_animation, 0.025)

	_play_equipment_animation(
		right_hand_item,
		animation_name,
		&"attack",
		step
	)

	if step == 3:
		_play_equipment_animation(
			left_hand_item,
			&"attack_3",
			&"",
			3
		)


func _get_combo_animation_name(step: int) -> StringName:
	match step:
		1:
			return &"attack"
		2:
			return &"attack_2"
		3:
			return &"attack_3"
		_:
			return &""


func _play_equipment_animation(
	item: Node,
	preferred_animation: StringName,
	fallback_animation: StringName,
	combo_number: int
) -> void:
	if not is_instance_valid(item):
		return

	var item_player := _get_item_animation_player(item)

	if item_player == null:
		return

	var animation_to_play: StringName = preferred_animation

	if not item_player.has_animation(animation_to_play):
		if (
			fallback_animation != &""
			and item_player.has_animation(fallback_animation)
		):
			animation_to_play = fallback_animation
		else:
			return

	item_player.speed_scale = _get_attack_speed_mult()

	if item.has_method("set_combo_step"):
		item.call("set_combo_step", combo_number)

	item_player.play(animation_to_play, 0.025)


func _get_attack_speed_mult() -> float:
	if is_inside_tree():
		var mm := get_node_or_null("/root/ModMenu")
		if mm != null and mm.get("attack_speed_mult") != null:
			return clampf(float(mm.get("attack_speed_mult")), 1.0, 4.0)
	return 1.0


func _get_combo_step_duration(step: int) -> float:
	var animation_name: StringName = _get_combo_animation_name(step)
	var duration: float = 0.05

	var body_animation: StringName = animation_name

	if not animation_player.has_animation(body_animation):
		body_animation = &"attack"

	if animation_player.has_animation(body_animation):
		duration = maxf(
			duration,
			animation_player.get_animation(body_animation).length
		)

	var sword_player := _get_item_animation_player(right_hand_item)

	if sword_player != null:
		var sword_animation: StringName = animation_name

		if not sword_player.has_animation(sword_animation):
			sword_animation = &"attack"

		if sword_player.has_animation(sword_animation):
			duration = maxf(
				duration,
				sword_player.get_animation(sword_animation).length
			)

	if step == 3:
		var shield_player := _get_item_animation_player(left_hand_item)

		if (
			shield_player != null
			and shield_player.has_animation(&"attack_3")
		):
			duration = maxf(
				duration,
				shield_player.get_animation(&"attack_3").length
			)

	return duration / maxf(_get_attack_speed_mult(), 0.5)


# ==================================================
# SHIELD BLOCK / ORIENTATION
# ==================================================

func _orient_blocking_shield(delta: float = 0.016) -> void:
	if not is_instance_valid(left_hand_item):
		return

	var shield_pivot := (
		left_hand_item.get_node_or_null("ShieldPivot") as Node2D
	)

	if shield_pivot == null:
		return

	var target_rotation: float = (
		facing_direction.angle()
		+ deg_to_rad(shield_forward_offset_degrees)
	)

	var weight: float = _get_rotation_weight(delta)

	shield_pivot.global_rotation = lerp_angle(
		shield_pivot.global_rotation,
		target_rotation,
		weight
	)


func stop_equipment_action() -> void:
	if is_instance_valid(right_hand_item):
		right_hand_item.stop_action()

	if is_instance_valid(left_hand_item):
		left_hand_item.stop_action()


# ==================================================
# DAMAGE / SHIELD CHECK
# ==================================================

func _try_block_incoming_damage(attacker: Node2D = null) -> bool:
	if not is_blocking or not is_instance_valid(left_hand_item):
		return false

	if not left_hand_item.has_method("try_block_melee_attack"):
		return false

	var blocked: bool = bool(
		left_hand_item.call(
			"try_block_melee_attack",
			attacker
		)
	)

	if not blocked:
		return false

	if (
		is_instance_valid(attacker)
		and attacker.has_method("on_blocked_by_shield")
	):
		attacker.call(
			"on_blocked_by_shield",
			left_hand_item
		)

	return true


func take_damage(
	amount: int,
	attacker: Node2D = null,
	bypass_invulnerability: bool = false,
	apply_hit_knockback: bool = true
) -> bool:
	if is_dead or amount <= 0 or is_dash_invulnerable:
		return false

	var mm := get_node_or_null("/root/ModMenu")
	if mm != null and bool(mm.get("god_mode")):
		return false

	if _try_block_incoming_damage(attacker):
		return false

	if is_invulnerable and not bypass_invulnerability:
		return false

	current_health = maxi(current_health - amount, 0)

	health_changed.emit(current_health, max_health)
	add_camera_shake(7.5)
	_trigger_hit_haptic()

	var scene := get_tree().current_scene
	if scene != null:
		FLOATING_DAMAGE.spawn(
			scene,
			global_position,
			"-%d" % amount,
			Color(1.0, 0.28, 0.28, 1.0),
			18
		)

	print(
		"Player took %d damage. Health: %d/%d"
		% [amount, current_health, max_health]
	)

	_play_damage_flash()

	if current_health <= 0:
		_die()
		return true

	if apply_hit_knockback:
		_apply_knockback(attacker)

	if not bypass_invulnerability:
		_start_invulnerability()

	# Only enter Hurt if a real damaging hit was applied.
	if (
		is_instance_valid(state_machine)
		and not state_machine.is_in_state("Hurt")
	):
		state_machine.transition_to(
			"Hurt",
			{"duration": hurt_state_duration}
		)

	return true


func _apply_knockback(attacker: Node2D = null) -> void:
	var direction: Vector2

	if is_instance_valid(attacker):
		direction = (
			global_position - attacker.global_position
		).normalized()
	else:
		direction = -facing_direction

	if direction.length_squared() < 0.001:
		direction = -facing_direction

	knockback_velocity = direction * knockback_force
	knockback_timer = maxf(knockback_duration, 0.0)


# ==================================================
# DAMAGE FLASH
# ==================================================

func _trigger_hit_haptic() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_player_hurt"):
		am.call("play_player_hurt")
	if hit_haptic_enabled:
		Input.vibrate_handheld(hit_haptic_duration_ms, hit_haptic_amplitude)


func _play_damage_flash() -> void:
	var shader_material := body_sprite.material as ShaderMaterial

	if shader_material == null:
		return

	if damage_tween != null and damage_tween.is_valid():
		damage_tween.kill()

	damage_tween = create_tween()

	var single_duration: float = (
		damage_flash_duration
		/ float(maxi(damage_flash_count * 2, 1))
	)

	shader_material.set_shader_parameter("damage_flash", 0.0)

	for _index in range(damage_flash_count):
		damage_tween.tween_method(
			_set_damage_flash,
			0.0,
			1.0,
			single_duration
		)

		damage_tween.tween_method(
			_set_damage_flash,
			1.0,
			0.0,
			single_duration
		)

	damage_tween.tween_callback(
		func() -> void:
			_set_damage_flash(0.0)
	)


func _set_damage_flash(value: float) -> void:
	var shader_material := body_sprite.material as ShaderMaterial

	if shader_material != null:
		shader_material.set_shader_parameter("damage_flash", value)


func _start_invulnerability() -> void:
	is_invulnerable = true

	await get_tree().create_timer(
		invulnerability_duration
	).timeout

	if is_inside_tree() and not is_dead:
		is_invulnerable = false


# ==================================================
# HURT / DEATH STATE HELPERS
# ==================================================

func play_hurt_animation_if_available() -> void:
	if animation_player.has_animation(&"hurt"):
		animation_player.play(&"hurt", 0.02)


func _die() -> void:
	if is_dead:
		return

	if (
		is_instance_valid(state_machine)
		and state_machine.is_initialized
	):
		state_machine.transition_to("Dead")
	else:
		_enter_dead_state()


func _enter_dead_state() -> void:
	if _dead_cleanup_started:
		return

	_dead_cleanup_started = true
	is_dead = true
	is_invulnerable = true
	is_dash_invulnerable = false
	_counter_empower_timer = 0.0
	if is_instance_valid(_aim_chevron):
		_aim_chevron.visible = false
	if is_instance_valid(_target_diamond):
		_target_diamond.visible = false
	block_input_active = false
	is_blocking = false
	combo_active = false
	combo_window_open = false
	combo_input_queued = false
	can_attack = false
	can_dash = false
	_reset_dash_visuals()

	_clear_aim_lock()

	velocity = Vector2.ZERO
	knockback_velocity = Vector2.ZERO
	knockback_timer = 0.0

	stop_equipment_action()

	if animation_player.has_animation(&"death"):
		animation_player.play(&"death", 0.02)

	if damage_tween != null and damage_tween.is_valid():
		damage_tween.kill()

	_set_damage_flash(0.0)

	collision_layer = 0
	collision_mask = 0

	if is_instance_valid(right_hand_item):
		right_hand_item.queue_free()
		right_hand_item = null

	if is_instance_valid(left_hand_item):
		left_hand_item.queue_free()
		left_hand_item = null

	_finish_death_after_delay()
	player_died.emit()


func _finish_death_after_delay() -> void:
	await get_tree().create_timer(0.75).timeout

	if not is_inside_tree():
		return

	var has_death_handler := not player_died.get_connections().is_empty()
	var is_online := NetworkClient.is_connected_to_server()
	queue_free()

	if is_online or not has_death_handler:
		SceneManager.call_deferred("go_to_menu")


func heal(amount: int) -> void:
	if is_dead or amount <= 0:
		return

	var before := current_health
	current_health = mini(
		current_health + amount,
		max_health
	)

	health_changed.emit(current_health, max_health)

	var healed := current_health - before
	var scene := get_tree().current_scene
	if scene != null and healed > 0:
		FLOATING_DAMAGE.spawn(
			scene,
			global_position,
			"+%d HP" % healed,
			Color(0.35, 0.95, 0.45, 1.0),
			16
		)
		COMBAT_VFX.spawn_hit_sparks(scene, global_position, Vector2.UP, Color(0.35, 0.95, 0.48, 1.0), 6, 0.34)

	print(
		"Player healed. Health: %d/%d"
		% [current_health, max_health]
	)


# ==================================================
# ANIMATION HELPERS
# ==================================================

func _play_animation(animation_name: String) -> void:
	if (
		not is_instance_valid(animation_player)
		or combo_active
		or is_dead
	):
		return

	if not animation_player.has_animation(animation_name):
		return

	if (
		animation_player.current_animation != animation_name
		or not animation_player.is_playing()
	):
		animation_player.play(animation_name)


func get_facing_direction() -> Vector2:
	return facing_direction


func trigger_attack_lunge(lunge_spd: float, duration: float = 0.11) -> void:
	if lunge_spd <= 0.0 or facing_direction.length_squared() < 0.001:
		return
	_attack_lunge_velocity = facing_direction.normalized() * lunge_spd
	_attack_lunge_timer = duration


func clear_attack_lunge() -> void:
	_attack_lunge_velocity = Vector2.ZERO
	_attack_lunge_timer = 0.0


func spawn_dash_afterimage() -> void:
	var scene := get_tree().current_scene
	if scene != null and is_instance_valid(body_sprite):
		COMBAT_VFX.spawn_dash_ghost(
			scene,
			body_sprite,
			body_sprite.global_position,
			body_sprite.global_rotation,
			body_sprite.global_scale
		)


func _sync_joystick_weapon_visual() -> void:
	if not is_instance_valid(joystick_node) or not is_instance_valid(right_hand_item):
		return
	if joystick_node.has_method("set_attack_weapon_visual"):
		var w_name := String(right_hand_item.get("item_name")) if right_hand_item.get("item_name") != null else "Weapon"
		var w_icon := right_hand_item.get("weapon_icon") as Texture2D
		var a_label := String(right_hand_item.get("action_label")) if right_hand_item.get("action_label") != null else "ATTACK"
		var tint_val: Variant = right_hand_item.get("button_tint")
		var tint: Color = tint_val if tint_val is Color else Color.WHITE
		joystick_node.call("set_attack_weapon_visual", w_name, w_icon, a_label, tint)


func _sync_joystick_attack_ready(is_ready: bool) -> void:
	if is_instance_valid(joystick_node) and joystick_node.has_method("set_attack_ready_visual"):
		joystick_node.call("set_attack_ready_visual", is_ready)


func grant_counter_empower(duration: float = 2.8) -> void:
	if is_dead:
		return
	_counter_empower_timer = maxf(_counter_empower_timer, duration)
	if is_instance_valid(body_sprite):
		body_sprite.modulate = Color(0.75, 1.0, 1.0, 1.0)
	var scene := get_tree().current_scene if is_inside_tree() else null
	if scene != null:
		FLOATING_DAMAGE.spawn(scene, global_position + Vector2(0.0, -34.0), "COUNTER READY!", Color(0.45, 0.95, 1.0, 1.0), 15)


func consume_counter_empower() -> bool:
	if _counter_empower_timer <= 0.0:
		return false
	_counter_empower_timer = 0.0
	if is_instance_valid(body_sprite):
		body_sprite.modulate = Color.WHITE
	return true


func _update_counter_empower(delta: float) -> void:
	if _counter_empower_timer <= 0.0:
		return
	_counter_empower_timer = maxf(_counter_empower_timer - delta, 0.0)
	if is_instance_valid(body_sprite):
		if _counter_empower_timer <= 0.0:
			body_sprite.modulate = Color.WHITE
		else:
			var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.018)
			body_sprite.modulate = Color(0.65 + 0.35 * pulse, 1.0, 1.0, 1.0)


func _setup_aim_indicators() -> void:
	_aim_chevron = Polygon2D.new()
	_aim_chevron.name = "AimChevron"
	_aim_chevron.polygon = PackedVector2Array([
		Vector2(-6.0, -6.0),
		Vector2(10.0, 0.0),
		Vector2(-6.0, 6.0),
		Vector2(-2.0, 0.0),
	])
	_aim_chevron.color = Color(1.0, 1.0, 1.0, 0.72)
	_aim_chevron.z_index = 95
	add_child(_aim_chevron)

	_target_diamond = Polygon2D.new()
	_target_diamond.name = "TargetLockDiamond"
	_target_diamond.top_level = true
	_target_diamond.polygon = PackedVector2Array([
		Vector2(0.0, -14.0),
		Vector2(14.0, 0.0),
		Vector2(0.0, 14.0),
		Vector2(-14.0, 0.0),
	])
	_target_diamond.color = Color(1.0, 0.32, 0.25, 0.68)
	_target_diamond.z_index = 140
	_target_diamond.visible = false
	add_child(_target_diamond)


func _update_aim_indicators(delta: float) -> void:
	if is_dead:
		return
	var dir := facing_direction.normalized() if facing_direction.length_squared() > 0.001 else Vector2.DOWN
	if is_instance_valid(_aim_chevron):
		_aim_chevron.visible = true
		_aim_chevron.position = dir * 62.0
		_aim_chevron.rotation = dir.angle()
		if is_instance_valid(right_hand_item):
			var tint_val: Variant = right_hand_item.get("button_tint")
			var tint: Color = tint_val if tint_val is Color else Color.WHITE
			_aim_chevron.color = Color(tint.r, tint.g, tint.b, 0.75)

	if is_instance_valid(_target_diamond):
		var preview_target := locked_target if is_instance_valid(locked_target) else _acquire_aim_lock_target()
		if is_instance_valid(preview_target):
			_target_diamond.visible = true
			_target_diamond.global_position = preview_target.global_position + Vector2(0.0, -28.0)
			_target_diamond.rotation += delta * 2.8
		else:
			_target_diamond.visible = false
