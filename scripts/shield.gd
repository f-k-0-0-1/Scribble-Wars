extends "res://scripts/equipment.gd"

const FLOATING_DAMAGE := preload("res://scripts/floating_damage.gd")
const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")

signal melee_attack_blocked(attacker: Node2D)
signal attack_parried(attacker: Node2D)

@export var parry_window: float = 0.22

@onready var shield_hitbox: Area2D = $ShieldPivot/ShieldHitbox

var blocking_active: bool = false
var _block_started_msec: int = 0


func _ready() -> void:
	super._ready()

	shield_hitbox.add_to_group("shield_hitboxes")
	shield_hitbox.monitoring = true

	if not shield_hitbox.area_entered.is_connected(_on_shield_area_entered):
		shield_hitbox.area_entered.connect(_on_shield_area_entered)


func block() -> void:
	if not blocking_active:
		_block_started_msec = Time.get_ticks_msec()
	blocking_active = true
	super.block()


func stop_action() -> void:
	blocking_active = false
	super.stop_action()


func is_blocking() -> bool:
	return blocking_active


func is_parry_window_active() -> bool:
	if not blocking_active:
		return false
	var elapsed_sec := float(Time.get_ticks_msec() - _block_started_msec) / 1000.0
	return elapsed_sec <= maxf(parry_window, 0.0)


func try_block_melee_attack(attacker: Node2D) -> bool:
	if not blocking_active or not is_instance_valid(attacker):
		return false

	# Only block attacks from the shield's forward-facing half.
	var to_attacker := attacker.global_position - global_position
	if to_attacker.length_squared() < 0.001:
		return false

	var shield_forward := Vector2.RIGHT.rotated(global_rotation)
	if shield_forward.dot(to_attacker.normalized()) < 0.0:
		return false

	var is_parry := is_parry_window_active()
	melee_attack_blocked.emit(attacker)
	var owner_actor := _get_owner_actor()
	if is_instance_valid(owner_actor) and owner_actor.has_method("on_shield_absorbed_hit"):
		owner_actor.call("on_shield_absorbed_hit", is_parry)
	if is_parry:
		attack_parried.emit(attacker)
		_spawn_feedback("PARRY!", Color(0.35, 0.9, 1.0, 1.0), 20)
		if is_instance_valid(owner_actor) and owner_actor.has_method("grant_counter_empower"):
			owner_actor.call("grant_counter_empower", 2.8)
		var scene := get_tree().current_scene
		if scene != null:
			COMBAT_VFX.spawn_hit_sparks(scene, global_position, shield_forward, Color(0.35, 0.95, 1.0, 1.0), 10, 0.48)
		COMBAT_VFX.hitstop(get_tree(), 0.05, 0.12)
		if attacker.has_method("on_parried_by_shield"):
			attacker.call("on_parried_by_shield", owner_actor)
		_trigger_owner_shake(5.5)
	else:
		_spawn_feedback("BLOCKED", Color(0.75, 0.88, 1.0, 1.0), 14)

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
	if is_parry and area.has_method("reflect_by_shield"):
		area.call("reflect_by_shield", owner_actor)
		_spawn_feedback("PARRY!", Color(0.35, 0.9, 1.0, 1.0), 20)
		if is_instance_valid(owner_actor) and owner_actor.has_method("grant_counter_empower"):
			owner_actor.call("grant_counter_empower", 2.8)
		var scene := get_tree().current_scene
		if scene != null:
			COMBAT_VFX.spawn_hit_sparks(scene, global_position, (area.global_position - global_position).normalized(), Color(0.35, 0.95, 1.0, 1.0), 9, 0.42)
		COMBAT_VFX.hitstop(get_tree(), 0.045, 0.12)
		_trigger_owner_shake(4.5)
	elif area.has_method("block_by_shield"):
		area.call("block_by_shield")
		_spawn_feedback("BLOCKED", Color(0.75, 0.88, 1.0, 1.0), 14)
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
