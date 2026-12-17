extends Node
## Phase 1 multiplayer enemy synchronization.
## Existing enemies are scene-authored and receive stable IDs in dungeon_01.tscn.
## Only the designated authority runs their AI. Other clients interpolate snapshots.

const SNAPSHOT_INTERVAL: float = 0.05 # 20 Hz
const INTERPOLATION_DELAY: float = 0.10 # 100 ms
const MAX_EXTRAPOLATION: float = 0.05
const MAX_BUFFERED_SNAPSHOTS: int = 8

var _enemies: Dictionary = {} # enemy_id -> Node2D
var _send_sequences: Dictionary = {}
var _last_received_sequences: Dictionary = {}
var _time_origins: Dictionary = {}
var _buffers: Dictionary = {} # enemy_id -> Array[Dictionary]
var _last_animation_by_enemy: Dictionary = {}
var _last_known_health: Dictionary = {}
var _send_elapsed: float = 0.0
var _registered: bool = false


func _ready() -> void:
	if not NetworkClient.authority_changed.is_connected(_on_authority_changed):
		NetworkClient.authority_changed.connect(_on_authority_changed)
	if not NetworkClient.enemy_snapshot_received.is_connected(_on_enemy_snapshot_received):
		NetworkClient.enemy_snapshot_received.connect(_on_enemy_snapshot_received)
	if not NetworkClient.enemy_removed_received.is_connected(_on_enemy_removed_received):
		NetworkClient.enemy_removed_received.connect(_on_enemy_removed_received)
	call_deferred("_register_scene_enemies")


func _register_scene_enemies() -> void:
	_registered = true
	var scene_enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
	scene_enemies.sort_custom(func(a: Node, b: Node) -> bool:
		return String(a.get_path()) < String(b.get_path())
	)
	for value in scene_enemies:
		if not value is Node2D:
			continue
		var actor: Node2D = value as Node2D
		var id_value: Variant = actor.get("network_enemy_id")
		if id_value == null or int(id_value) <= 0:
			push_warning("EnemyManager: %s has no valid network_enemy_id." % actor.get_path())
			continue
		var enemy_id: int = int(id_value)
		if _enemies.has(enemy_id):
			push_error("EnemyManager: duplicate network enemy ID %d." % enemy_id)
			continue
		_enemies[enemy_id] = actor
		var initial_health: Variant = actor.get("current_health")
		if initial_health != null:
			_last_known_health[enemy_id] = int(initial_health)
		_set_actor_authority(actor, _should_simulate_locally())

	# Apply removals first so a late joiner does not keep an enemy already killed.
	for enemy_id in NetworkClient.get_removed_enemy_ids():
		_remove_enemy_locally(enemy_id)
	for state in NetworkClient.get_cached_enemy_snapshots():
		_on_enemy_snapshot_received(state)

	if NetworkClient.is_connected_to_server():
		NetworkClient.request_enemy_sync()
		if NetworkClient.is_enemy_authority():
			_send_all_snapshots()


func _process(delta: float) -> void:
	if not NetworkClient.is_connected_to_server():
		return
	if NetworkClient.is_enemy_authority():
		_send_elapsed += delta
		while _send_elapsed >= SNAPSHOT_INTERVAL:
			_send_elapsed -= SNAPSHOT_INTERVAL
			_send_all_snapshots()
	else:
		_render_remote_enemies()


func _should_simulate_locally() -> bool:
	# Offline mode keeps the original single-player AI enabled.
	if not NetworkClient.is_connected_to_server():
		return true
	return NetworkClient.is_enemy_authority()


func _set_actor_authority(actor: Node2D, is_authority: bool) -> void:
	if is_instance_valid(actor) and actor.has_method("set_network_authority"):
		actor.call("set_network_authority", is_authority)


func _on_authority_changed(_authority_id: int) -> void:
	_send_elapsed = 0.0
	_last_received_sequences.clear()
	_time_origins.clear()
	_buffers.clear()
	_last_animation_by_enemy.clear()
	_last_known_health.clear()
	for value in _enemies.values():
		if value is Node2D and is_instance_valid(value):
			var actor: Node2D = value as Node2D
			var health_val: Variant = actor.get("current_health")
			var id_val: Variant = actor.get("network_enemy_id")
			if health_val != null and id_val != null:
				_last_known_health[int(id_val)] = int(health_val)
			_set_actor_authority(actor, _should_simulate_locally())
	if NetworkClient.is_enemy_authority():
		_send_all_snapshots()


func _send_all_snapshots() -> void:
	if not NetworkClient.is_enemy_authority():
		return
	for key in _enemies.keys():
		var enemy_id: int = int(key)
		var value: Variant = _enemies[key]
		if not is_instance_valid(value) or not value is Node2D:
			_enemies.erase(enemy_id)
			continue
		var actor: Node2D = value as Node2D
		if actor.is_queued_for_deletion():
			continue
		var seq: int = int(_send_sequences.get(enemy_id, 0)) + 1
		_send_sequences[enemy_id] = seq
		var health_value: Variant = actor.get("current_health")
		var dead_value: Variant = actor.get("is_dead")
		var health: int = int(health_value) if health_value != null else 0
		var dead: bool = bool(dead_value) if dead_value != null else false
		var animation_name := "idle"
		var animation_time := 0.0
		var animator := actor.get_node_or_null("AnimationPlayer") as AnimationPlayer
		if is_instance_valid(animator) and animator.is_playing():
			var current_name := String(animator.current_animation)
			if not current_name.is_empty() and not current_name.contains(" "):
				animation_name = current_name
			animation_time = maxf(animator.current_animation_position, 0.0)
		var aim_rotation: float = actor.global_rotation
		for pivot_name in ["BowPivot", "GunPivot"]:
			var pivot := actor.get_node_or_null(NodePath(pivot_name)) as Node2D
			if is_instance_valid(pivot):
				aim_rotation = pivot.global_rotation
				break
		NetworkClient.send_enemy_snapshot(
			enemy_id, seq, actor.global_position, actor.global_rotation,
			aim_rotation, health, dead, animation_name, animation_time
		)


func _on_enemy_snapshot_received(state: Dictionary) -> void:
	if not _registered:
		return
	if NetworkClient.is_enemy_authority():
		return
	var enemy_id: int = int(state.get("id", 0))
	var sequence: int = int(state.get("sequence", -1))
	if enemy_id <= 0 or sequence < 0 or not _enemies.has(enemy_id):
		return
	if not is_instance_valid(_enemies[enemy_id]):
		return
	var last_sequence: int = int(_last_received_sequences.get(enemy_id, -1))
	if sequence <= last_sequence:
		return
	_last_received_sequences[enemy_id] = sequence
	var now: float = _now_seconds()
	if not _time_origins.has(enemy_id):
		_time_origins[enemy_id] = {"sequence": sequence, "time": now}
	var origin: Dictionary = _time_origins[enemy_id]
	var sample_time: float = float(origin["time"]) + float(sequence - int(origin["sequence"])) * SNAPSHOT_INTERVAL
	var buffer: Array = _buffers.get(enemy_id, [])
	buffer.append({
		"sequence": sequence,
		"time": sample_time,
		"position": state["position"],
		"rotation": float(state["rotation"]),
		"aim_rotation": float(state["aim_rotation"]),
		"health": int(state["health"]),
		"dead": bool(state["dead"]),
		"animation": String(state["animation"]),
		"animation_time": float(state["animation_time"])
	})
	while buffer.size() > MAX_BUFFERED_SNAPSHOTS:
		buffer.pop_front()
	_buffers[enemy_id] = buffer


func _render_remote_enemies() -> void:
	var render_time: float = _now_seconds() - INTERPOLATION_DELAY
	for key in _buffers.keys():
		var enemy_id: int = int(key)
		if not _enemies.has(enemy_id) or not is_instance_valid(_enemies[enemy_id]):
			continue
		var buffer: Array = _buffers[enemy_id]
		if buffer.is_empty():
			continue
		var a: Dictionary = buffer[0]
		var b: Dictionary = buffer[0]
		var found_pair := false
		if buffer.size() >= 2:
			for i in range(buffer.size() - 1):
				var left: Dictionary = buffer[i]
				var right: Dictionary = buffer[i + 1]
				if render_time >= float(left["time"]) and render_time <= float(right["time"]):
					a = left
					b = right
					found_pair = true
					break
		if found_pair:
			var span: float = maxf(float(b["time"]) - float(a["time"]), 0.0001)
			var t: float = clampf((render_time - float(a["time"])) / span, 0.0, 1.0)
			var position: Vector2 = (a["position"] as Vector2).lerp(b["position"] as Vector2, t)
			var root_rotation: float = lerp_angle(float(a["rotation"]), float(b["rotation"]), t)
			var aim_rotation: float = lerp_angle(float(a["aim_rotation"]), float(b["aim_rotation"]), t)
			_apply_remote_state(enemy_id, position, root_rotation, aim_rotation, b)
		elif render_time < float(buffer[0]["time"]) or buffer.size() == 1:
			var first_position: Vector2 = buffer[0]["position"]
			_apply_remote_state(enemy_id, first_position, float(buffer[0]["rotation"]), float(buffer[0]["aim_rotation"]), buffer[0])
		else:
			# Briefly extrapolate from the last two snapshots; then hold the latest state.
			var latest: Dictionary = buffer[buffer.size() - 1]
			var position: Vector2 = latest["position"]
			var root_rotation: float = float(latest["rotation"])
			if buffer.size() >= 2:
				var previous: Dictionary = buffer[buffer.size() - 2]
				var dt: float = maxf(float(latest["time"]) - float(previous["time"]), 0.0001)
				var extra: float = clampf(render_time - float(latest["time"]), 0.0, MAX_EXTRAPOLATION)
				var velocity: Vector2 = ((latest["position"] as Vector2) - (previous["position"] as Vector2)) / dt
				position += velocity * extra
			_apply_remote_state(enemy_id, position, root_rotation, float(latest["aim_rotation"]), latest)


func _apply_remote_state(
	enemy_id: int,
	position: Vector2,
	root_rotation: float,
	aim_rotation: float,
	state: Dictionary
) -> void:
	var actor: Node2D = _enemies[enemy_id] as Node2D
	if not is_instance_valid(actor) or actor.is_queued_for_deletion():
		return
	actor.global_position = position
	actor.global_rotation = root_rotation
	for pivot_name in ["BowPivot", "GunPivot"]:
		var pivot := actor.get_node_or_null(NodePath(pivot_name)) as Node2D
		if is_instance_valid(pivot):
			pivot.global_rotation = aim_rotation
			break
	var new_health: int = int(state.get("health", 0))
	var prev_health: int = int(_last_known_health.get(enemy_id, new_health))
	_last_known_health[enemy_id] = new_health
	if actor.get("current_health") != null:
		actor.set("current_health", new_health)
	if new_health < prev_health and actor.has_method("play_remote_damage_flash"):
		actor.call("play_remote_damage_flash")

	var remote_dead: bool = bool(state.get("dead", false))
	if actor.get("is_dead") != null:
		actor.set("is_dead", remote_dead)

	var animation_name: String = String(state.get("animation", "idle"))
	var animation_time: float = float(state.get("animation_time", 0.0))
	var animator := actor.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if is_instance_valid(animator):
		if remote_dead:
			animator.stop()
		elif animator.has_animation(animation_name):
			var clip := animator.get_animation(animation_name)
			var clip_length: float = clip.length if clip != null else 0.0
			var clamped_time: float = clampf(animation_time, 0.0, clip_length) if clip_length > 0.0 else 0.0
			if String(animator.current_animation) != animation_name:
				animator.play(animation_name)
				if clip_length > 0.0:
					animator.seek(clamped_time, true)
			elif clip != null and clip.loop_mode == Animation.LOOP_NONE:
				if absf(animator.current_animation_position - clamped_time) > 0.28:
					animator.seek(clamped_time, true)
			_last_animation_by_enemy[enemy_id] = animation_name


func _on_enemy_removed_received(enemy_id: int) -> void:
	_remove_enemy_locally(enemy_id)


func _remove_enemy_locally(enemy_id: int) -> void:
	_buffers.erase(enemy_id)
	_time_origins.erase(enemy_id)
	_last_received_sequences.erase(enemy_id)
	_last_animation_by_enemy.erase(enemy_id)
	_last_known_health.erase(enemy_id)
	_send_sequences.erase(enemy_id)
	var value: Variant = _enemies.get(enemy_id, null)
	_enemies.erase(enemy_id)
	if is_instance_valid(value) and value is Node:
		var node: Node = value as Node
		if not node.is_queued_for_deletion():
			node.queue_free()


func _now_seconds() -> float:
	return float(Time.get_ticks_usec()) / 1000000.0
