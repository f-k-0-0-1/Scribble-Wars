extends "res://scripts/equipment.gd"

const FLOATING_DAMAGE := preload("res://scripts/floating_damage.gd")
const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")

signal melee_attack_blocked(attacker: Node2D)
signal attack_parried(attacker: Node2D)

@export var parry_window: float = 0.22

@onready var shield_pivot: Node2D = $ShieldPivot
@onready var shield_sprite: Sprite2D = $ShieldPivot/Sprite2D
@onready var shield_hitbox: Area2D = $ShieldPivot/ShieldHitbox

var blocking_active: bool = false
var _block_started_msec: int = 0
var _impact_flash: float = 0.0
var _impact_was_parry: bool = false


func _ready() -> void:
	super._ready()

	shield_hitbox.add_to_group("shield_hitboxes")
	shield_hitbox.monitoring = true

	if not shield_hitbox.area_entered.is_connected(_on_shield_area_entered):
		shield_hitbox.area_entered.connect(_on_shield_area_entered)


func _process(delta: float) -> void:
	if not is_instance_valid(shield_sprite):
		return

	if _impact_flash > 0.0:
		_impact_flash = maxf(_impact_flash - delta * 6.5, 0.0)

	if not blocking_active:
		if _impact_flash > 0.01:
			shield_sprite.modulate = Color.WHITE.lerp(Color(0.55, 0.96, 1.0, 1.0), _impact_flash)
		else:
			shield_sprite.modulate = Color.WHITE
		return

	var base_mod := Color(1.0, 1.0, 1.0, 1.0)
	if is_parry_window_active():
		var pulse := 0.55 + 0.45 * sin(float(Time.get_ticks_msec()) * 0.032)
		base_mod = Color(0.65, 1.0, 1.0, 1.0).lerp(Color(1.0, 0.96, 0.65, 1.0), pulse * 0.45)
	else:
		var owner_actor := _get_owner_actor()
		if is_instance_valid(owner_actor) and owner_actor.get("current_stamina") != null and owner_actor.get("max_stamina") != null:
			var stam_ratio := float(owner_actor.get("current_stamina")) / maxf(float(owner_actor.get("max_stamina")), 1.0)
			if stam_ratio < 0.30:
				var warn := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.045)
				base_mod = Color.WHITE.lerp(Color(1.0, 0.52, 0.25, 1.0), warn * 0.65)

	if _impact_flash > 0.01:
		var flash_col := Color(0.45, 0.98, 1.0, 1.0) if _impact_was_parry else Color(1.35, 1.35, 1.35, 1.0)
		shield_sprite.modulate = base_mod.lerp(flash_col, _impact_flash)
	else:
		shield_sprite.modulate = base_mod


func block() -> void:
	if not blocking_active:
		_block_started_msec = Time.get_ticks_msec()
	blocking_active = true
	super.block()


func stop_action() -> void:
	blocking_active = false
	if animation_player:
		animation_player.stop()
	# Let PlayerAnimator smoothly return ShieldPivot & LeftHand to resting guard;
	# reset only if outside a running tree/player animator.
	if not is_inside_tree():
		super.stop_action()


func is_blocking() -> bool:
	return blocking_active


func is_parry_window_active() -> bool:
	if not blocking_active:
		return false
	var eff_window := maxf(parry_window, 0.0)
	var sm := get_node_or_null("/root/SceneManager")
	if sm != null and sm.has_method("has_run_perk") and bool(sm.call("has_run_perk", "iron_parry")):
		eff_window += 0.14
	var scene := get_tree().current_scene if is_inside_tree() else null
	if scene != null and scene.has_method("get_style_tier") and int(scene.call("get_style_tier")) >= 3:
		eff_window += 0.08
	var elapsed_sec := float(Time.get_ticks_msec() - _block_started_msec) / 1000.0
	return elapsed_sec <= eff_window


func try_block_melee_attack(attacker: Node2D) -> bool:
	if not blocking_active or not is_instance_valid(attacker):
		return false

	# Check forward arc against the actual shield facing normal (local -Y rotated by ShieldPivot).
	var owner_actor := _get_owner_actor()
	var origin_pos := owner_actor.global_position if is_instance_valid(owner_actor) else global_position
	var to_attacker := attacker.global_position - origin_pos
	if to_attacker.length_squared() < 0.001:
		return false

	var shield_forward := Vector2.UP.rotated(shield_pivot.global_rotation) if is_instance_valid(shield_pivot) else Vector2.UP.rotated(global_rotation)
	if shield_forward.dot(to_attacker.normalized()) < -0.2:
		return false

	var is_parry := is_parry_window_active()
	melee_attack_blocked.emit(attacker)
	if is_instance_valid(owner_actor) and owner_actor.has_method("on_shield_absorbed_hit"):
		owner_actor.call("on_shield_absorbed_hit", is_parry)
	if is_instance_valid(owner_actor) and owner_actor.has_method("on_shield_impact_visual"):
		owner_actor.call("on_shield_impact_visual", is_parry)
	_impact_flash = 1.0
	_impact_was_parry = is_parry
	if is_parry:
		attack_parried.emit(attacker)
		_spawn_feedback("PARRY!", Color(0.35, 0.9, 1.0, 1.0), 20)
		if is_instance_valid(owner_actor) and owner_actor.has_method("grant_counter_empower"):
			owner_actor.call("grant_counter_empower", 2.8)
		var scene := get_tree().current_scene
		if scene != null:
			COMBAT_VFX.spawn_parry_ring(scene, global_position, shield_forward, Color(0.38, 0.96, 1.0, 0.95))
			COMBAT_VFX.spawn_hit_sparks(scene, global_position, shield_forward, Color(0.35, 0.95, 1.0, 1.0), 10, 0.48)
		COMBAT_VFX.hitstop(get_tree(), 0.05, 0.12)
		if attacker.has_method("on_parried_by_shield"):
			attacker.call("on_parried_by_shield", owner_actor)
		_trigger_owner_shake(5.5)
	else:
		_spawn_feedback("BLOCKED", Color(0.75, 0.88, 1.0, 1.0), 14)
		var scene := get_tree().current_scene
		if scene != null:
			COMBAT_VFX.spawn_hit_sparks(scene, global_position, shield_forward, Color(0.78, 0.9, 1.0, 0.9), 6, 0.28)
		_trigger_owner_shake(2.6)

	_play_block_impact(is_parry)
	return true


func _on_shield_area_entered(area: Area2D) -> void:
	if not blocking_active or not is_instance_valid(area):
		return

	if not area.is_in_group("enemy_projectiles"):
		return

	if area.get("has_hit") == true or area.get("is_reflected") == true:
		return

	var is_parry := is_parry_window_active()
	var owner_actor := _get_owner_actor()
	if is_instance_valid(owner_actor) and owner_actor.has_method("on_shield_absorbed_hit"):
		owner_actor.call("on_shield_absorbed_hit", is_parry)
	if is_instance_valid(owner_actor) and owner_actor.has_method("on_shield_impact_visual"):
		owner_actor.call("on_shield_impact_visual", is_parry)
	_impact_flash = 1.0
	_impact_was_parry = is_parry
	var shield_forward := Vector2.UP.rotated(shield_pivot.global_rotation) if is_instance_valid(shield_pivot) else (area.global_position - global_position).normalized()
	if is_parry and area.has_method("reflect_by_shield"):
		area.call("reflect_by_shield", owner_actor)
		_spawn_feedback("PARRY!", Color(0.35, 0.9, 1.0, 1.0), 20)
		if is_instance_valid(owner_actor) and owner_actor.has_method("grant_counter_empower"):
			owner_actor.call("grant_counter_empower", 2.8)
		var scene := get_tree().current_scene
		if scene != null:
			COMBAT_VFX.spawn_parry_ring(scene, global_position, shield_forward, Color(0.38, 0.96, 1.0, 0.95))
			COMBAT_VFX.spawn_hit_sparks(scene, global_position, (area.global_position - global_position).normalized(), Color(0.35, 0.95, 1.0, 1.0), 9, 0.42)
		COMBAT_VFX.hitstop(get_tree(), 0.045, 0.12)
		_trigger_owner_shake(4.5)
	elif area.has_method("block_by_shield"):
		area.call("block_by_shield")
		_spawn_feedback("BLOCKED", Color(0.75, 0.88, 1.0, 1.0), 14)
		var scene := get_tree().current_scene
		if scene != null:
			COMBAT_VFX.spawn_hit_sparks(scene, global_position, shield_forward, Color(0.78, 0.9, 1.0, 0.9), 5, 0.25)
		_trigger_owner_shake(2.2)
	else:
		area.queue_free()

	_play_block_impact(is_parry)


func _get_owner_actor() -> Node2D:
	var current: Node = get_parent()
	while is_instance_valid(current):
		if current.is_in_group("player") and current is Node2D:
			return current as Node2D
		current = current.get_parent()
	return self


func _trigger_owner_shake(amount: float) -> void:
	var owner_actor := _get_owner_actor()
	if is_instance_valid(owner_actor) and owner_actor.has_method("add_camera_shake"):
		owner_actor.call("add_camera_shake", amount)


func _spawn_feedback(text: String, color: Color, size: int) -> void:
	var scene := get_tree().current_scene
	if scene != null:
		FLOATING_DAMAGE.spawn(scene, global_position, text, color, size)


func _play_block_impact(is_parry: bool = false) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if is_parry and am != null and am.has_method("play_parry_chime"):
		am.call("play_parry_chime")
	if AudioManager.shield_impact_player != null and AudioManager.shield_impact_player.stream != null:
		AudioManager.shield_impact_player.pitch_scale = 1.32 if is_parry else randf_range(0.95, 1.05)
		AudioManager.shield_impact_player.play()
		return
	AudioManager.play_shield_impact()
