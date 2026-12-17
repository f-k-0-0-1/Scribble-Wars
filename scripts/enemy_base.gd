class_name EnemyBase
extends CharacterBody2D
## Shared base class for dungeon enemies: health, overhead bar, damage flash shader,
## knockback, line-of-sight, Path2D patrol helpers, and network authority.

const FLOATING_DAMAGE := preload("res://scripts/floating_damage.gd")
const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")

signal enemy_defeated(enemy: Node2D)

@export_group("Networking")
@export var network_enemy_id: int = 0

@export_group("Health")
@export var max_health: int = 100

@export_group("Knockback")
@export var knockback_force: float = 260.0
@export var knockback_duration: float = 0.16
@export var knockback_decay: float = 1400.0

@export_group("Damage Visuals")
@export var body_sprite_path: NodePath = ^"BodyPivot/BodySprite"
@export var damage_flash_count: int = 3
@export var damage_flash_duration: float = 0.3

var _network_authority_enabled: bool = true

var current_health: int = 100
var is_dead: bool = false
var damage_tween: Tween
var knockback_velocity: Vector2 = Vector2.ZERO
var knockback_timer: float = 0.0

var patrol_follower: PathFollow2D
var original_path: Path2D
var patrol_direction: float = 1.0
var patrol_active: bool = true

var _health_bar_anchor: Node2D
var _health_bar: ProgressBar

@onready var body_sprite: Sprite2D = get_node_or_null(body_sprite_path)


func _process(_delta: float) -> void:
	_update_health_bar_transform()


func set_network_authority(is_authority: bool) -> void:
	_network_authority_enabled = is_authority
	if not is_node_ready():
		return
	var detection := get_node_or_null("DetectionRange") as Area2D
	if is_instance_valid(detection):
		detection.set_deferred("monitoring", is_authority)
	if is_authority:
		_sync_patrol_follower_to_global_position()


func _get_network_client() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/NetworkClient")


func _network_can_simulate() -> bool:
	var network_client := _get_network_client()
	if network_client == null or not bool(network_client.call("is_connected_to_server")):
		return true
	return _network_authority_enabled and bool(network_client.call("is_enemy_authority"))


func _sync_patrol_follower_to_global_position() -> void:
	# Non-authority interpolation sets actor.global_position directly, which
	# creates a local offset under PathFollow2D. Re-project onto the curve on
	# authority handoff so patrol resumes from the synced world position.
	if not is_instance_valid(patrol_follower) or get_parent() != patrol_follower:
		return
	var path := patrol_follower.get_parent() as Path2D
	if path == null or path.curve == null:
		return
	var local_pos := path.to_local(global_position)
	patrol_follower.progress = path.curve.get_closest_offset(local_pos)
	position = Vector2.ZERO


func _init_health() -> void:
	max_health = maxi(max_health, 1)
	current_health = max_health
	_setup_health_bar()


func _setup_health_bar() -> void:
	if is_instance_valid(_health_bar_anchor):
		return

	_health_bar_anchor = Node2D.new()
	_health_bar_anchor.name = "OverheadHealthBar"
	_health_bar_anchor.top_level = true
	_health_bar_anchor.z_index = 150
	_health_bar_anchor.visible = false

	_health_bar = ProgressBar.new()
	_health_bar.show_percentage = false
	_health_bar.position = Vector2(-24.0, -4.0)
	_health_bar.size = Vector2(48.0, 7.0)
	_health_bar.min_value = 0.0
	_health_bar.max_value = max_health
	_health_bar.value = current_health

	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.12, 0.12, 0.12, 0.78)
	bg_style.border_width_left = 1
	bg_style.border_width_top = 1
	bg_style.border_width_right = 1
	bg_style.border_width_bottom = 1
	bg_style.border_color = Color(0.0, 0.0, 0.0, 0.9)
	bg_style.corner_radius_top_left = 3
	bg_style.corner_radius_top_right = 3
	bg_style.corner_radius_bottom_right = 3
	bg_style.corner_radius_bottom_left = 3

	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = Color(0.88, 0.24, 0.24, 1.0)
	fill_style.corner_radius_top_left = 2
	fill_style.corner_radius_top_right = 2
	fill_style.corner_radius_bottom_right = 2
	fill_style.corner_radius_bottom_left = 2

	_health_bar.add_theme_stylebox_override("background", bg_style)
	_health_bar.add_theme_stylebox_override("fill", fill_style)
	_health_bar_anchor.add_child(_health_bar)
	add_child(_health_bar_anchor)


func _update_health_bar_transform() -> void:
	if not is_instance_valid(_health_bar_anchor) or not is_instance_valid(_health_bar):
		return
	if is_dead or current_health >= max_health or current_health <= 0:
		_health_bar_anchor.visible = false
		return
	_health_bar_anchor.visible = true
	_health_bar_anchor.global_position = global_position + Vector2(0.0, -34.0)
	_health_bar_anchor.global_rotation = 0.0
	_health_bar.max_value = max_health
	_health_bar.value = current_health


func _on_enemy_damaged(amount: int) -> void:
	_update_health_bar_transform()
	var scene := get_tree().current_scene
	if scene != null and amount > 0:
		var color := Color(1.0, 0.55, 0.15, 1.0) if amount >= 30 else Color(1.0, 0.92, 0.35, 1.0)
		var size := 20 if amount >= 30 else 16
		FLOATING_DAMAGE.spawn(scene, global_position, str(amount), color, size)


func on_parried_by_shield(parrier: Node2D) -> void:
	if is_dead:
		return
	_apply_knockback(parrier, 1.6)


func _is_valid_living_player(candidate: Node) -> bool:
	if not is_instance_valid(candidate) or not candidate is Node2D:
		return false
	if candidate.is_queued_for_deletion():
		return false
	if candidate.get("is_dead") == true:
		return false
	return true


func _find_living_player() -> Node2D:
	for candidate in get_tree().get_nodes_in_group("player"):
		if _is_valid_living_player(candidate):
			return candidate as Node2D
	return null


func _has_line_of_sight_to(
	origin: Vector2,
	target: Node2D,
	collision_mask: int
) -> bool:
	if not _is_valid_living_player(target):
		return false

	var query := PhysicsRayQueryParameters2D.create(
		origin,
		target.global_position,
		collision_mask
	)
	query.exclude = [get_rid()]
	query.collide_with_bodies = true
	query.collide_with_areas = false

	var result := get_world_2d().direct_space_state.intersect_ray(query)
	if result.is_empty():
		return false

	var collider: Object = result.get("collider")
	if not is_instance_valid(collider):
		return false
	if collider == target:
		return true
	if collider is Node and target.is_ancestor_of(collider as Node):
		return true
	return false


func _advance_patrol_follower(speed: float, delta: float) -> void:
	if not is_instance_valid(patrol_follower):
		return
	var path := patrol_follower.get_parent() as Path2D
	if path == null or path.curve == null:
		return
	var path_length := path.curve.get_baked_length()
	if path_length <= 0.0 or speed <= 0.0:
		return

	patrol_follower.progress += speed * delta * patrol_direction
	if patrol_follower.progress >= path_length:
		patrol_follower.progress = path_length
		patrol_direction = -1.0
	elif patrol_follower.progress <= 0.0:
		patrol_follower.progress = 0.0
		patrol_direction = 1.0


func _sample_patrol_direction(sample_distance: float = 2.0) -> Vector2:
	if not is_instance_valid(patrol_follower):
		return Vector2.ZERO
	var path := patrol_follower.get_parent() as Path2D
	if path == null or path.curve == null:
		return Vector2.ZERO
	var curve := path.curve
	var path_length := curve.get_baked_length()
	if path_length <= 0.0:
		return Vector2.ZERO

	var current_distance := patrol_follower.progress
	var next_distance := clampf(
		current_distance + sample_distance * patrol_direction,
		0.0,
		path_length
	)
	var current_point := curve.sample_baked(current_distance)
	var next_point := curve.sample_baked(next_distance)
	var local_direction := next_point - current_point

	if local_direction.length_squared() < 0.001:
		next_distance = clampf(
			current_distance - sample_distance * patrol_direction,
			0.0,
			path_length
		)
		next_point = curve.sample_baked(next_distance)
		local_direction = next_point - current_point

	if local_direction.length_squared() < 0.001:
		return Vector2.ZERO

	var world_current := path.to_global(current_point)
	var world_next := path.to_global(current_point + local_direction)
	var world_direction := world_next - world_current
	if world_direction.length_squared() < 0.001:
		return Vector2.ZERO
	return world_direction.normalized()


func _setup_damage_shader() -> void:
	if body_sprite == null:
		push_warning("%s: BodySprite not found at '%s'." % [name, str(body_sprite_path)])
		return

	var shader_material := body_sprite.material as ShaderMaterial
	if shader_material == null:
		push_warning("%s: BodySprite needs a ShaderMaterial with 'damage_flash'." % name)
		return

	# Duplicate the material so each enemy flashes independently.
	body_sprite.material = shader_material.duplicate()
	(body_sprite.material as ShaderMaterial).set_shader_parameter("damage_flash", 0.0)


func play_remote_damage_flash() -> void:
	_play_damage_flash()


func _play_damage_flash() -> void:
	if not is_instance_valid(body_sprite):
		return
	var shader_material := body_sprite.material as ShaderMaterial
	if shader_material == null:
		return

	_cleanup_damage_tween()
	damage_tween = create_tween()

	var flash_count := maxi(damage_flash_count, 1)
	var half_duration := maxf(damage_flash_duration, 0.01) / float(flash_count * 2)
	shader_material.set_shader_parameter("damage_flash", 0.0)

	for _i in range(flash_count):
		damage_tween.tween_method(_set_damage_flash, 0.0, 1.0, half_duration)
		damage_tween.tween_method(_set_damage_flash, 1.0, 0.0, half_duration)

	damage_tween.tween_callback(func() -> void: _set_damage_flash(0.0))


func _set_damage_flash(value: float) -> void:
	if not is_instance_valid(body_sprite):
		return
	var shader_material := body_sprite.material as ShaderMaterial
	if shader_material != null:
		shader_material.set_shader_parameter("damage_flash", value)


func _cleanup_damage_tween() -> void:
	if damage_tween != null and damage_tween.is_valid():
		damage_tween.kill()


func _apply_knockback(attacker: Node2D = null, multiplier: float = 1.0) -> void:
	var source := attacker
	if not is_instance_valid(source):
		source = _find_living_player()

	var direction := Vector2.ZERO
	if is_instance_valid(source):
		direction = global_position - source.global_position
	if direction.length_squared() < 0.001:
		direction = Vector2.RIGHT.rotated(global_rotation)

	knockback_velocity = direction.normalized() * maxf(knockback_force, 0.0) * multiplier
	knockback_timer = maxf(knockback_duration, 0.0)


func _process_standard_knockback(delta: float) -> void:
	knockback_timer = maxf(knockback_timer - delta, 0.0)
	velocity = knockback_velocity
	move_and_slide()
	knockback_velocity = knockback_velocity.move_toward(
		Vector2.ZERO,
		maxf(knockback_decay, 0.0) * delta
	)
	if knockback_timer <= 0.0:
		knockback_velocity = Vector2.ZERO


func _find_shield_owner(area: Area2D, stop_node: Node = null) -> Node2D:
	var current_node: Node = area
	while is_instance_valid(current_node):
		if _has_property(current_node, &"blocking_active"):
			return current_node as Node2D
		if stop_node != null and current_node == stop_node:
			break
		current_node = current_node.get_parent()
	return null


func _has_property(object: Object, property_name: StringName) -> bool:
	for property_info in object.get_property_list():
		if StringName(property_info["name"]) == property_name:
			return true
	return false


func _play_shield_block_sound(enabled: bool = true) -> void:
	if not enabled:
		return
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("play_shield_impact"):
		audio_manager.call("play_shield_impact")


func _notify_network_death() -> void:
	var network_client := _get_network_client()
	if network_client != null and bool(network_client.call("is_connected_to_server")) and _network_can_simulate():
		network_client.call("send_enemy_remove", network_enemy_id)


func _on_enemy_died() -> void:
	_notify_network_death()
	if is_instance_valid(_health_bar_anchor):
		_health_bar_anchor.visible = false
	var scene := get_tree().current_scene if is_inside_tree() else null
	if scene != null:
		COMBAT_VFX.spawn_hit_sparks(scene, global_position, Vector2.UP, Color(1.0, 0.45, 0.22, 1.0), 9, 0.46)
	enemy_defeated.emit(self)
