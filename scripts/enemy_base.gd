class_name EnemyBase
extends CharacterBody2D
## Shared base class for dungeon enemies: health, overhead bar, damage flash shader,
## knockback, line-of-sight, Path2D patrol helpers, and network authority.

const FLOATING_DAMAGE := preload("res://scripts/floating_damage.gd")
const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")
const SQUAD_TACTICS := preload("res://scripts/squad_tactics.gd")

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

var is_elite: bool = false
var is_boss: bool = false
var difficulty_scaled: bool = false
var is_staggered: bool = false
var ink_blot_stacks: int = 0
var _elite_aura: Polygon2D = null
var _elite_crown: Sprite2D = null
var _stagger_timer: float = 0.0
var _stagger_tween: Tween = null
var _base_body_scale: Vector2 = Vector2.ONE
var _squash_tween: Tween = null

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
	if is_inside_tree():
		var mm := get_node_or_null("/root/ModMenu")
		if mm != null and bool(mm.get("ai_freeze")):
			return false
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


func apply_difficulty_scaling(hp_mult: float, dmg_mult: float, atk_spd_mult: float) -> void:
	if difficulty_scaled:
		return
	difficulty_scaled = true
	if absf(hp_mult - 1.0) > 0.01:
		max_health = maxi(roundi(float(max_health) * hp_mult), 1)
		current_health = max_health
		if is_instance_valid(_health_bar):
			_health_bar.max_value = max_health
			_health_bar.value = current_health
	if absf(dmg_mult - 1.0) > 0.01:
		for prop in [&"attack_damage", &"bullet_damage"]:
			var cur_val: Variant = get(prop)
			if cur_val != null:
				set(prop, maxi(roundi(float(cur_val) * dmg_mult), 1))
	if absf(atk_spd_mult - 1.0) > 0.01:
		for cd_prop in [&"attack_cooldown", &"fire_interval", &"burst_telegraph_time"]:
			var cur_cd: Variant = get(cd_prop)
			if cur_cd != null:
				set(cd_prop, maxf(float(cur_cd) / maxf(atk_spd_mult, 0.5), 0.16))


func promote_to_elite() -> void:
	if is_elite or is_boss or is_dead:
		return
	is_elite = true
	add_to_group("elite")
	set_meta("is_elite", true)
	max_health = maxi(roundi(float(max_health) * 1.85), 1)
	current_health = max_health
	knockback_force *= 0.60
	scale *= 1.18
	for prop in [&"attack_damage", &"bullet_damage"]:
		var cur_val: Variant = get(prop)
		if cur_val != null:
			set(prop, maxi(ceili(float(cur_val) * 1.25), 1))
	if is_instance_valid(_health_bar):
		_health_bar.size = Vector2(62.0, 9.0)
		_health_bar.position = Vector2(-31.0, -5.0)
		_health_bar.max_value = max_health
		_health_bar.value = current_health
		var fill_sb := _health_bar.get_theme_stylebox("fill")
		if fill_sb is StyleBoxFlat:
			(fill_sb as StyleBoxFlat).bg_color = Color(1.0, 0.68, 0.14, 1.0)

	# Baked crimson/gold elite floor ring + crown badge (zero dynamic lights)
	_elite_aura = Polygon2D.new()
	_elite_aura.name = "EliteAuraRing"
	_elite_aura.z_index = -2
	var pts := PackedVector2Array()
	for i in range(20):
		var ang := TAU * float(i) / 20.0
		pts.append(Vector2(cos(ang) * 32.0, sin(ang) * 20.0 + 10.0))
	_elite_aura.polygon = pts
	_elite_aura.color = Color(1.0, 0.68, 0.12, 0.28)
	add_child(_elite_aura)

	var hat_tex := load("res://assets/PNG/other (128px)/item_hat.png") as Texture2D
	if hat_tex != null:
		_elite_crown = Sprite2D.new()
		_elite_crown.name = "EliteCrown"
		_elite_crown.texture = hat_tex
		_elite_crown.scale = Vector2(0.32, 0.32)
		_elite_crown.position = Vector2(0.0, -34.0)
		_elite_crown.modulate = Color(1.0, 0.85, 0.22, 1.0)
		_elite_crown.z_index = 10
		add_child(_elite_crown)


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
		if _health_bar_anchor.visible:
			_health_bar_anchor.visible = false
		return
	if not _health_bar_anchor.visible:
		_health_bar_anchor.visible = true
	_health_bar_anchor.global_position = global_position + Vector2(0.0, -34.0)
	_health_bar_anchor.global_rotation = 0.0
	if _health_bar.max_value != max_health:
		_health_bar.max_value = max_health
	if _health_bar.value != current_health:
		_health_bar.value = current_health


func _on_enemy_damaged(amount: int, is_crit: bool = false) -> void:
	_update_health_bar_transform()
	_play_hit_squash()
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("play_enemy_hit"):
		audio_manager.call("play_enemy_hit", is_crit)
	var scene := get_tree().current_scene
	if scene != null and amount > 0:
		var color := Color(1.0, 0.35, 0.1, 1.0) if (is_crit or amount >= 30) else Color(1.0, 0.92, 0.35, 1.0)
		var size := 21 if (is_crit or amount >= 30) else 16
		var txt := "%d!" % amount if is_crit else str(amount)
		FLOATING_DAMAGE.spawn(scene, global_position, txt, color, size)


func compute_incoming_damage(raw_amount: int, attacker: Node2D) -> Dictionary:
	var final_dmg := maxi(raw_amount, 0)
	var is_crit := false
	if is_staggered and final_dmg > 0:
		final_dmg = roundi(float(final_dmg) * 1.35)
		is_crit = true
	if is_instance_valid(attacker) and attacker.has_method("consume_counter_empower"):
		if bool(attacker.call("consume_counter_empower")):
			var sm_c := get_node_or_null("/root/SceneManager")
			var riposte_mult := 1.85 if (sm_c != null and sm_c.has_method("has_run_perk") and bool(sm_c.call("has_run_perk", "riposte_overload"))) else 1.4
			final_dmg = roundi(float(final_dmg) * riposte_mult)
			is_crit = true
	if is_inside_tree() and final_dmg > 0:
		var mm := get_node_or_null("/root/ModMenu")
		if mm != null:
			if bool(mm.get("one_hit_kill")):
				return {"damage": 99999, "is_crit": true}
			var mult := float(mm.get("damage_mult"))
			if absf(mult - 1.0) > 0.01:
				final_dmg = maxi(roundi(float(final_dmg) * mult), 1)
				if mult > 1.0:
					is_crit = true
	return {"damage": final_dmg, "is_crit": is_crit}


func add_ink_blot(stacks: int = 1) -> void:
	if is_dead or stacks <= 0:
		return
	ink_blot_stacks = clampi(ink_blot_stacks + stacks, 0, 5)
	if is_instance_valid(body_sprite):
		var t := float(ink_blot_stacks) / 5.0
		body_sprite.modulate = Color(1.0 - 0.35 * t, 1.0 - 0.45 * t, 1.0, 1.0)


func detonate_ink_blots(attacker: Node2D = null, spread: bool = false) -> int:
	if is_dead or ink_blot_stacks <= 0:
		return 0
	var stacks := ink_blot_stacks
	ink_blot_stacks = 0
	if is_instance_valid(body_sprite):
		body_sprite.modulate = Color.WHITE
	var boom_dmg := 14 * stacks
	var scene := get_tree().current_scene if is_inside_tree() else null
	if scene != null:
		COMBAT_VFX.spawn_explosion_blast(scene, global_position, 115.0, Color("#7B4AE2"))
		FLOATING_DAMAGE.spawn(scene, global_position + Vector2(0.0, -34.0), "INK DETONATE x%d!" % stacks, Color("#7B4AE2"), 16)
	var tree := get_tree()
	if is_instance_valid(tree):
		for cand in tree.get_nodes_in_group("enemy"):
			if not is_instance_valid(cand) or not (cand is Node2D) or cand.is_queued_for_deletion():
				continue
			var en := cand as Node2D
			if en.get("is_dead") == true:
				continue
			if en.global_position.distance_to(global_position) <= 120.0:
				if en.has_method("take_damage"):
					en.call("take_damage", boom_dmg, attacker)
				if spread and en != self and en.has_method("add_ink_blot"):
					en.call("add_ink_blot", 2)
	if spread and is_instance_valid(attacker) and attacker.has_method("heal"):
		attacker.call("heal", 2)
	return boom_dmg


func apply_stagger(duration: float = 1.1) -> void:
	if is_dead or duration <= 0.0:
		return
	SQUAD_TACTICS.release_attack_slot(self)
	is_staggered = true
	_stagger_timer = maxf(_stagger_timer, duration)
	if is_instance_valid(_health_bar):
		_health_bar.modulate = Color(1.0, 0.85, 0.35, 1.0)
	var scene := get_tree().current_scene if is_inside_tree() else null
	if scene != null:
		FLOATING_DAMAGE.spawn(scene, global_position + Vector2(0.0, -24.0), "STAGGER!", Color(1.0, 0.85, 0.25, 1.0), 17)
		COMBAT_VFX.spawn_hit_sparks(scene, global_position, Vector2.UP, Color(1.0, 0.88, 0.35, 1.0), 7, 0.36)
	if is_instance_valid(body_sprite):
		if _stagger_tween != null and _stagger_tween.is_valid():
			_stagger_tween.kill()
		_stagger_tween = create_tween().set_loops()
		_stagger_tween.tween_property(body_sprite, "modulate", Color(1.0, 0.82, 0.42, 1.0), 0.14)
		_stagger_tween.tween_property(body_sprite, "modulate", Color.WHITE, 0.14)


func update_stagger(delta: float) -> bool:
	if not is_staggered:
		return false
	_stagger_timer = maxf(_stagger_timer - delta, 0.0)
	velocity = knockback_velocity if knockback_timer > 0.0 else Vector2.ZERO
	if knockback_timer > 0.0:
		_process_standard_knockback(delta)
	if _stagger_timer <= 0.0:
		_end_stagger()
	return true


func _end_stagger() -> void:
	is_staggered = false
	_stagger_timer = 0.0
	if _stagger_tween != null and _stagger_tween.is_valid():
		_stagger_tween.kill()
	if is_instance_valid(body_sprite):
		body_sprite.modulate = Color.WHITE
	if is_instance_valid(_health_bar):
		_health_bar.modulate = Color.WHITE


func show_telegraph_glint(color: Color = Color("#D9383A"), text: String = "!") -> void:
	AudioManager.play_sfx("enemy_telegraph_ping")
	var scene := get_tree().current_scene if is_inside_tree() else null
	if scene != null:
		FLOATING_DAMAGE.spawn(scene, global_position + Vector2(0.0, -32.0), text, color, 20)
		COMBAT_VFX.spawn_hit_sparks(scene, global_position + Vector2(0.0, -18.0), Vector2.UP, color, 5, 0.26)
	if is_instance_valid(body_sprite):
		var tw := create_tween()
		body_sprite.modulate = Color("#D9383A").lightened(0.2)
		tw.tween_property(body_sprite, "modulate", Color.WHITE, 0.24)


func show_aim_telegraph(origin: Vector2, target_pos: Vector2, duration: float = 0.26, color: Color = Color(1.0, 0.22, 0.18, 0.78)) -> void:
	var scene := get_tree().current_scene if is_inside_tree() else null
	if scene == null:
		return
	var line := Line2D.new()
	line.top_level = true
	line.z_index = 120
	line.width = 4.0
	line.default_color = color
	line.add_point(origin)
	line.add_point(target_pos)
	scene.add_child(line)
	var tw := line.create_tween().set_parallel(true)
	tw.tween_property(line, "width", 1.2, maxf(duration, 0.05))
	tw.tween_property(line, "default_color:a", 0.05, maxf(duration, 0.05))
	tw.chain().tween_callback(line.queue_free)


func on_parried_by_shield(parrier: Node2D) -> void:
	if is_dead:
		return
	_apply_knockback(parrier, 1.75)
	apply_stagger(1.2)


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
	_base_body_scale = body_sprite.scale

	var shader_material := body_sprite.material as ShaderMaterial
	if shader_material == null:
		push_warning("%s: BodySprite needs a ShaderMaterial with 'damage_flash'." % name)
		return

	# Duplicate the material so each enemy flashes independently.
	body_sprite.material = shader_material.duplicate()
	(body_sprite.material as ShaderMaterial).set_shader_parameter("damage_flash", 0.0)


func _play_hit_squash() -> void:
	if not is_instance_valid(body_sprite):
		return
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	body_sprite.scale = Vector2(_base_body_scale.x * 1.18, _base_body_scale.y * 0.82)
	_squash_tween = create_tween()
	_squash_tween.tween_property(body_sprite, "scale", _base_body_scale, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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
	return property_name in object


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


func _compute_squad_flank_velocity(target: Node2D, wait_radius: float, orbit_speed: float) -> Vector2:
	return SQUAD_TACTICS.compute_flank_and_separation(self, target, wait_radius, orbit_speed, 76.0)


func _on_enemy_died() -> void:
	SQUAD_TACTICS.release_attack_slot(self)
	_end_stagger()
	_notify_network_death()
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("play_enemy_death"):
		audio_manager.call("play_enemy_death")
	if is_instance_valid(_health_bar_anchor):
		_health_bar_anchor.visible = false
	var scene := get_tree().current_scene if is_inside_tree() else null
	if scene != null:
		COMBAT_VFX.spawn_hit_sparks(scene, global_position, Vector2.UP, Color(1.0, 0.45, 0.22, 1.0), 10, 0.48)
		if is_instance_valid(body_sprite) and body_sprite.texture != null:
			var corpse := Sprite2D.new()
			corpse.texture = body_sprite.texture
			corpse.top_level = true
			corpse.global_position = body_sprite.global_position
			corpse.global_rotation = body_sprite.global_rotation
			corpse.global_scale = body_sprite.global_scale
			corpse.modulate = Color(1.0, 0.55, 0.45, 0.9)
			corpse.z_index = 60
			scene.add_child(corpse)
			var tw := corpse.create_tween().set_parallel(true)
			tw.tween_property(corpse, "scale", corpse.global_scale * 0.2, 0.2)
			tw.tween_property(corpse, "rotation", corpse.global_rotation + 0.8, 0.2)
			tw.tween_property(corpse, "modulate:a", 0.0, 0.2)
			tw.chain().tween_callback(corpse.queue_free)
	enemy_defeated.emit(self)
