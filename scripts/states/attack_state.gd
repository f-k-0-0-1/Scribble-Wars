class_name AttackState
extends State

var _run_id: int = 0
var _is_charging_shot: bool = false
var _is_dash_attack: bool = false


func enter(_previous_state_name: String, data: Dictionary = {}) -> void:
	if not is_instance_valid(player) or player.is_dead:
		transition_to("Idle")
		return

	if not is_instance_valid(player.right_hand_item):
		player.can_attack = true
		transition_to("Idle")
		return

	_run_id += 1
	_is_charging_shot = false
	_is_dash_attack = bool(data.get("dash_attack", false)) or player.consume_dash_attack_window()
	if player.right_hand_item.has_method("set_dash_attack"):
		player.right_hand_item.call("set_dash_attack", _is_dash_attack)
	else:
		_is_dash_attack = false

	player.combo_active = true
	player.can_attack = false
	player._sync_joystick_attack_ready(false)
	player.combo_step = 0
	player.combo_window_open = false
	player.combo_input_queued = false
	player._capture_combo_animation_speeds()

	player.locked_target = player._acquire_aim_lock_target()
	if is_instance_valid(player.locked_target):
		var toward_target: Vector2 = (
			player.locked_target.global_position - player.global_position
		)
		if toward_target.length_squared() > 0.001:
			player.facing_direction = toward_target.normalized()
			player._set_hand_pivots_for_facing_direction()

	var is_charge_weapon: bool = player.right_hand_item.get("supports_charge_shot") == true
	if is_charge_weapon and player.attack_button_held and player.right_hand_item.has_method("begin_charge"):
		_is_charging_shot = true
		player.right_hand_item.call("begin_charge")
		player._sync_weapon_badge()
		return

	if player.right_hand_item.get("supports_auto_fire") == true:
		_run_auto_fire_loop(_run_id)
		return

	if String(player.right_hand_item.get("item_name")) == "Battle Axe":
		AudioManager.play_sfx("axe_windup")

	_run_combo_sequence(_run_id)


func _run_auto_fire_loop(run_id: int) -> void:
	while _is_run_valid(run_id):
		if not is_instance_valid(player.right_hand_item):
			break
		if player.right_hand_item.has_method("can_fire") and not bool(player.right_hand_item.call("can_fire")):
			break
		player.right_hand_item.call("fire_bullet")
		var w_ap: AnimationPlayer = player._get_item_animation_player(player.right_hand_item)
		if w_ap != null and w_ap.has_animation(&"attack"):
			w_ap.stop()
			w_ap.play(&"attack")
		player._sync_weapon_badge()
		var interval := 0.095
		if player.right_hand_item.has_method("get_effective_fire_interval"):
			interval = float(player.right_hand_item.call("get_effective_fire_interval", player._get_attack_speed_mult()))
		await get_tree().create_timer(interval).timeout
		if not _is_run_valid(run_id):
			return
		if not player.attack_button_held:
			break

	if not _is_run_valid(run_id):
		return

	player._restore_combo_animation_speeds()
	player.combo_window_open = false
	player.combo_input_queued = false
	player.combo_step = 0
	player.can_attack = true
	player._sync_joystick_attack_ready(true)
	player.clear_attack_lunge()
	player._clear_aim_lock()

	var direction: Vector2 = player.get_movement_direction()
	if player.block_input_active:
		transition_to("Block")
	elif direction.length_squared() > 0.001:
		transition_to("Move")
	else:
		transition_to("Idle")


func handle_input(event: InputEvent) -> void:
	if not is_instance_valid(player):
		return

	if event.is_action_pressed("attack"):
		queue_combo_input()
	elif event.is_action_released("attack") and _is_charging_shot:
		release_charge_attack()
	elif event.is_action_pressed("dash"):
		player.dash()


func release_charge_attack() -> void:
	if not _is_charging_shot:
		return
	_is_charging_shot = false
	if is_instance_valid(player) and is_instance_valid(player.right_hand_item):
		if player.right_hand_item.has_method("release_charge"):
			player.right_hand_item.call("release_charge")
		player._sync_weapon_badge()
	_run_combo_sequence(_run_id)


func queue_combo_input() -> void:
	if not is_instance_valid(player):
		return
	var max_steps := _get_max_combo_steps()
	if (
		player.combo_active
		and player.combo_window_open
		and player.combo_step < max_steps
	):
		player.combo_input_queued = true


func _get_max_combo_steps() -> int:
	if is_instance_valid(player) and is_instance_valid(player.right_hand_item):
		var steps_val: Variant = player.right_hand_item.get("max_combo_steps")
		if steps_val != null:
			return clampi(int(steps_val), 1, 3)
	return 3


func physics_update(delta: float) -> void:
	if not is_instance_valid(player) or player.is_dead:
		return

	if _is_charging_shot:
		var direction: Vector2 = player.get_movement_direction()
		if is_instance_valid(player.locked_target):
			player._update_aim_lock()
		elif direction.length_squared() > 0.001:
			player.facing_direction = direction.normalized()
			player._set_hand_pivots_for_facing_direction()
		if is_instance_valid(player.right_hand_item) and player.right_hand_item.has_method("update_charge"):
			player.right_hand_item.call("update_charge", delta, player.facing_direction)
			player._sync_weapon_badge()
		player.velocity = direction * (player.SPEED * 0.55)
		player.move_and_slide()
		if not player.attack_button_held:
			release_charge_attack()
		return

	if is_instance_valid(player.locked_target):
		player._update_aim_lock()
	else:
		var direction: Vector2 = player.get_movement_direction()
		if direction.length_squared() > 0.001:
			player.facing_direction = direction.normalized()
			player._set_hand_pivots_for_facing_direction()

	player._apply_state_movement(delta, false)


func _run_combo_sequence(run_id: int) -> void:
	var max_steps := _get_max_combo_steps()
	for step in range(1, max_steps + 1):
		if not _is_run_valid(run_id):
			return

		player.combo_step = step
		player.combo_window_open = false
		player.combo_input_queued = false
		player._play_combo_step(step)
		if is_instance_valid(player.right_hand_item):
			var lunge_val: Variant = player.right_hand_item.get("lunge_speed")
			if _is_dash_attack and step == 1:
				player.trigger_attack_lunge(maxf(float(lunge_val if lunge_val != null else 200.0) * 1.75, 340.0), 0.14)
				var sc_hint: Node = player.get_tree().current_scene if player.is_inside_tree() else null
				if sc_hint != null and sc_hint.has_method("notify_hint_action"):
					sc_hint.call("notify_hint_action", "dash_attack")
			elif lunge_val != null and float(lunge_val) > 0.0:
				var mult := 1.25 if step >= 3 else 1.0
				player.trigger_attack_lunge(float(lunge_val) * mult, 0.11)

		var duration: float = player._get_combo_step_duration(step)
		duration = maxf(duration, maxf(player.attack_cooldown, 0.05))

		var window_start: float = clampf(
			duration * player.combo_window_start_ratio,
			0.05,
			maxf(duration - 0.02, 0.05)
		)

		await get_tree().create_timer(window_start).timeout
		if not _is_run_valid(run_id):
			return

		player.combo_window_open = step < max_steps

		var remaining: float = maxf(duration - window_start, 0.02)
		await get_tree().create_timer(remaining).timeout
		if not _is_run_valid(run_id):
			return

		player.combo_window_open = false
		if step >= max_steps or not player.combo_input_queued:
			break

	if not _is_run_valid(run_id):
		return

	if player.combo_recovery_time > 0.0:
		await get_tree().create_timer(player.combo_recovery_time).timeout
	if not _is_run_valid(run_id):
		return

	player._restore_combo_animation_speeds()
	player.combo_window_open = false
	player.combo_input_queued = false
	player.combo_step = 0
	player.can_attack = true
	player._sync_joystick_attack_ready(true)
	player.clear_attack_lunge()
	player._clear_aim_lock()

	var direction: Vector2 = player.get_movement_direction()
	if player.block_input_active:
		transition_to("Block")
	elif direction.length_squared() > 0.001:
		transition_to("Move")
	else:
		transition_to("Idle")


func _is_run_valid(run_id: int) -> bool:
	return (
		is_inside_tree()
		and is_instance_valid(player)
		and not player.is_dead
		and player.combo_active
		and _run_id == run_id
		and state_machine.current_state == self
	)


func exit() -> void:
	_run_id += 1
	_is_charging_shot = false
	_is_dash_attack = false

	if not is_instance_valid(player):
		return

	if is_instance_valid(player.right_hand_item) and player.right_hand_item.has_method("set_dash_attack"):
		player.right_hand_item.call("set_dash_attack", false)

	player.combo_active = false
	player.combo_window_open = false
	player.combo_input_queued = false
	player.combo_step = 0
	player.can_attack = true
	player._sync_joystick_attack_ready(true)
	player.clear_attack_lunge()
	player._clear_aim_lock()
	player._restore_combo_animation_speeds()
	if player.get("_animator") != null:
		player.get("_animator").call("clear_attack")

	# Ensure a cancelled attack cannot leave the sword hitbox enabled.
	if is_instance_valid(player.right_hand_item):
		player.right_hand_item.stop_action()

	# On interruption, stop the finisher animation too; on normal completion
	# this simply returns the shield to its resting pose.
	if is_instance_valid(player.left_hand_item):
		var shield_player: AnimationPlayer = (
			player._get_item_animation_player(player.left_hand_item)
		)
		if shield_player and shield_player.current_animation == "attack_3":
			player.left_hand_item.stop_action()
