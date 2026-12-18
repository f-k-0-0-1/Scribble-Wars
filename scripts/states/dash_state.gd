class_name DashState
extends State

var _dash_elapsed: float = 0.0
var _dash_direction: Vector2 = Vector2.DOWN
var _ghost_timer: float = 0.0


func enter(_previous_state_name: String, _data: Dictionary = {}) -> void:
	if not is_instance_valid(player) or player.is_dead:
		transition_to("Idle")
		return

	_dash_elapsed = 0.0
	var input_dir: Vector2 = player.get_movement_direction()
	if input_dir.length_squared() > 0.001:
		_dash_direction = input_dir.normalized()
	elif player.facing_direction.length_squared() > 0.001:
		_dash_direction = player.facing_direction.normalized()
	else:
		_dash_direction = Vector2.DOWN

	player.facing_direction = _dash_direction
	player._set_hand_pivots_for_facing_direction()
	player.is_dash_invulnerable = player.dash_invulnerable
	player.can_dash = false
	player.stop_equipment_action()
	player.clear_attack_lunge()
	player._play_dash_visuals()
	_ghost_timer = 0.0
	player.spawn_dash_afterimage()
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_dash_whoosh"):
		am.call("play_dash_whoosh")


func physics_update(delta: float) -> void:
	if not is_instance_valid(player) or player.is_dead:
		return

	_dash_elapsed += delta
	_ghost_timer += delta
	if _ghost_timer >= 0.045:
		_ghost_timer = 0.0
		player.spawn_dash_afterimage()
	player.velocity = _dash_direction * player.dash_speed
	player.move_and_slide()

	if _dash_elapsed >= maxf(player.dash_duration, 0.05):
		player.open_dash_attack_window(0.22)
		if player.block_input_active:
			transition_to("Block")
		elif player.get_movement_direction().length_squared() > 0.001:
			transition_to("Move")
		else:
			transition_to("Idle")


func handle_input(event: InputEvent) -> void:
	if not is_instance_valid(player) or player.is_dead:
		return
	if event.is_action_pressed("attack") and _dash_elapsed >= maxf(player.dash_duration, 0.05) * 0.4:
		if is_instance_valid(player.right_hand_item) and player.right_hand_item.has_method("set_dash_attack"):
			transition_to("Attack", {"dash_attack": true})


func exit() -> void:
	if not is_instance_valid(player):
		return

	player.is_dash_invulnerable = false
	player.velocity = Vector2.ZERO
	player._reset_dash_visuals()
	player._start_dash_cooldown()
