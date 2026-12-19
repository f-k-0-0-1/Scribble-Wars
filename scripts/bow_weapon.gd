extends "res://scripts/equipment.gd"

const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")
const FLOATING_DAMAGE := preload("res://scripts/floating_damage.gd")

@export var arrow_scene: PackedScene
@export var arrow_damage: int = 24
@export var arrow_speed: float = 640.0
@export var charge_duration: float = 0.55

var supports_charge_shot: bool = true
var is_charging: bool = false
var charge_elapsed: float = 0.0

var _charge_line: Line2D = null
var _bowstring_line: Line2D = null
var _ready_chime_played: bool = false
var _next_power_shot: bool = false
var _string_twang_timer: float = 0.0

@onready var grip_pivot: Node2D = $GripPivot
@onready var bow_with_arrow: Sprite2D = $GripPivot/BowWithArrow
@onready var bow_without_arrow: Sprite2D = $GripPivot/BowWithoutArrow
@onready var muzzle: Marker2D = $GripPivot/Muzzle


func _ready() -> void:
	super._ready()
	_set_arrow_loaded(true)
	_setup_charge_line()
	_setup_bowstring()


func _process(delta: float) -> void:
	if _string_twang_timer > 0.0:
		_string_twang_timer = maxf(_string_twang_timer - delta, 0.0)
		_update_bowstring_points(0.0, sin(_string_twang_timer * 65.0) * (_string_twang_timer / 0.22) * 7.0)
	elif not is_charging:
		_update_bowstring_points(0.0, 0.0)


func _setup_bowstring() -> void:
	if not is_instance_valid(grip_pivot):
		return
	_bowstring_line = Line2D.new()
	_bowstring_line.name = "BowstringLine"
	_bowstring_line.width = 2.0
	_bowstring_line.default_color = Color(0.92, 0.94, 0.98, 0.85)
	_bowstring_line.z_index = 2
	grip_pivot.add_child(_bowstring_line)
	_update_bowstring_points(0.0, 0.0)


func _update_bowstring_points(draw_ratio: float, twang_offset: float) -> void:
	if not is_instance_valid(_bowstring_line):
		return
	_bowstring_line.clear_points()
	var flex := clampf(draw_ratio, 0.0, 1.0)
	var upper_tip := Vector2(-42.0 + flex * 5.0, -24.0 + flex * 4.0)
	var lower_tip := Vector2(18.0 - flex * 5.0, -24.0 + flex * 4.0)
	var notch := Vector2(-12.0, -20.0 + flex * 22.0 + twang_offset)
	_bowstring_line.add_point(upper_tip)
	_bowstring_line.add_point(notch)
	_bowstring_line.add_point(lower_tip)
	_bowstring_line.default_color = (
		Color(1.0, 0.92, 0.42, 0.95)
		if _next_power_shot and draw_ratio > 0.05
		else Color(0.92, 0.94, 0.98, 0.82)
	)


func _setup_charge_line() -> void:
	_charge_line = Line2D.new()
	_charge_line.name = "ChargeAimLine"
	_charge_line.top_level = true
	_charge_line.z_index = 125
	_charge_line.width = 2.5
	_charge_line.default_color = Color(0.48, 1.0, 0.58, 0.55)
	_charge_line.visible = false
	add_child(_charge_line)


func set_combo_step(_step: int) -> void:
	pass


func _set_arrow_loaded(loaded: bool) -> void:
	if is_instance_valid(bow_with_arrow):
		bow_with_arrow.visible = loaded
	if is_instance_valid(bow_without_arrow):
		bow_without_arrow.visible = not loaded


func begin_charge() -> void:
	is_charging = true
	charge_elapsed = 0.0
	_ready_chime_played = false
	_next_power_shot = false
	_set_arrow_loaded(true)
	AudioManager.play_sfx("bow_draw")
	if is_instance_valid(bow_with_arrow):
		bow_with_arrow.modulate = Color.WHITE


func update_charge(delta: float, aim_dir: Vector2) -> float:
	if not is_charging:
		return 0.0
	var mm := get_node_or_null("/root/ModMenu")
	if mm != null and bool(mm.get("instant_bow_charge")):
		charge_elapsed = maxf(charge_elapsed + delta, charge_duration)
	else:
		charge_elapsed += delta
	var ratio := clampf(charge_elapsed / maxf(charge_duration, 0.1), 0.0, 1.0)
	_next_power_shot = ratio >= 0.78

	if _next_power_shot and not _ready_chime_played:
		_ready_chime_played = true
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_trap_tick"):
			am.call("play_trap_tick")

	if is_instance_valid(bow_with_arrow):
		var jitter := randf_range(-0.02, 0.02) if _next_power_shot else 0.0
		bow_with_arrow.scale = Vector2(0.85 * (1.0 + 0.14 * ratio + jitter), 0.85 * (1.0 - 0.16 * ratio))
		bow_with_arrow.modulate = Color(1.0, 0.9, 0.35, 1.0) if _next_power_shot else Color.WHITE
	if is_instance_valid(grip_pivot):
		grip_pivot.position = Vector2(randf_range(-0.8, 0.8) if _next_power_shot else 0.0, 10.0 * ratio)
	_update_bowstring_points(ratio, 0.0)

	if is_instance_valid(_charge_line) and is_instance_valid(muzzle):
		_charge_line.visible = true
		_charge_line.clear_points()
		var dir := aim_dir.normalized() if aim_dir.length_squared() > 0.001 else Vector2.RIGHT
		var start := muzzle.global_position
		var length := lerpf(90.0, 360.0, ratio)
		_charge_line.add_point(start)
		_charge_line.add_point(start + dir * length)
		_charge_line.width = lerpf(2.0, 4.5, ratio)
		_charge_line.default_color = Color(1.0, 0.88, 0.28, 0.85) if _next_power_shot else Color(0.48, 1.0, 0.58, 0.45)

	return ratio


func release_charge() -> bool:
	var mm := get_node_or_null("/root/ModMenu")
	var was_power := _next_power_shot or (mm != null and bool(mm.get("instant_bow_charge")))
	is_charging = false
	charge_elapsed = 0.0
	_ready_chime_played = false
	if is_instance_valid(_charge_line):
		_charge_line.visible = false
	if is_instance_valid(bow_with_arrow):
		bow_with_arrow.scale = Vector2(0.85, 0.85)
		bow_with_arrow.modulate = Color.WHITE
	if is_instance_valid(bow_without_arrow):
		bow_without_arrow.scale = Vector2(0.85, 0.85)
	if is_instance_valid(grip_pivot):
		grip_pivot.position = Vector2.ZERO
	_update_bowstring_points(0.0, 0.0)
	if was_power and is_inside_tree():
		var sc := get_tree().current_scene
		if sc != null and sc.has_method("notify_hint_action"):
			sc.call("notify_hint_action", "bow_charge")
	return was_power


func set_power_shot(enabled: bool) -> void:
	_next_power_shot = enabled


func get_action_badge_text() -> String:
	if is_charging:
		return "FULL!" if _next_power_shot else "DRAW..."
	return "LOOSE"


func fire_arrow() -> void:
	var is_power := _next_power_shot
	_next_power_shot = false
	if is_instance_valid(_charge_line):
		_charge_line.visible = false
	if is_instance_valid(bow_with_arrow):
		bow_with_arrow.modulate = Color.WHITE

	_set_arrow_loaded(false)
	if is_power:
		AudioManager.play_sfx("bow_power_shot")
		AudioManager.play_haptic(35)
	else:
		AudioManager.play_sfx("bow_release")
		AudioManager.play_haptic(18)

	if arrow_scene == null:
		return

	var target_parent: Node = get_tree().current_scene
	if target_parent == null:
		target_parent = get_tree().root
	if target_parent == null:
		return

	var wielder := _get_wielder()
	var aim_dir := Vector2.UP.rotated(global_rotation)
	if is_instance_valid(wielder):
		var locked: Variant = wielder.get("locked_target")
		if is_instance_valid(locked) and locked is Node2D:
			var to_target: Vector2 = (locked as Node2D).global_position - muzzle.global_position
			if to_target.length_squared() > 0.001:
				aim_dir = to_target.normalized()
		else:
			var facing: Variant = wielder.get("facing_direction")
			if facing is Vector2 and (facing as Vector2).length_squared() > 0.001:
				aim_dir = (facing as Vector2).normalized()

	var dmg := float(arrow_damage) * (1.95 if is_power else 1.0)
	var spd := float(arrow_speed) * (1.55 if is_power else 1.0)
	var pierce := 2 if is_power else 0

	if is_instance_valid(wielder) and wielder.get("_hero_ranged_dmg_mult") != null:
		dmg *= float(wielder.get("_hero_ranged_dmg_mult"))

	var sm := get_node_or_null("/root/SceneManager")
	if sm != null and sm.has_method("has_run_perk"):
		if bool(sm.call("has_run_perk", "piercing_arrows")):
			pierce += 2
			spd *= 1.25
		if bool(sm.call("has_run_perk", "heavy_caliber")):
			dmg *= 1.25

	var is_wake := is_power and WeaponCatalog.is_weapon_overclocked("bow", self)
	if is_wake:
		pierce += 1

	var arrow := arrow_scene.instantiate()
	if arrow == null:
		return
	arrow.set("damage", maxi(roundi(dmg), 1))
	arrow.set("speed", spd)
	arrow.set("pierce_count", pierce)
	arrow.set("is_power_shot", is_power)
	arrow.set("is_overclock_wake", is_wake)
	target_parent.add_child(arrow)
	if arrow.has_method("launch"):
		arrow.call("launch", muzzle.global_position, aim_dir, wielder)

	_string_twang_timer = 0.22
	if is_instance_valid(bow_without_arrow):
		bow_without_arrow.scale = Vector2(0.92, 0.78)
		var tw := bow_without_arrow.create_tween()
		tw.tween_property(bow_without_arrow, "scale", Vector2(0.85, 0.85), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var spark_col := Color(1.0, 0.88, 0.28, 1.0) if is_power else Color(0.65, 1.0, 0.75, 1.0)
	COMBAT_VFX.spawn_hit_sparks(target_parent, muzzle.global_position, aim_dir, spark_col, 7 if is_power else 4, 0.34 if is_power else 0.22)
	if is_power:
		FLOATING_DAMAGE.spawn(target_parent, muzzle.global_position + Vector2(0, -18), "POWER SHOT!", Color(1.0, 0.88, 0.28, 1.0), 15)
	if is_instance_valid(wielder):
		if wielder.has_method("add_camera_shake"):
			wielder.call("add_camera_shake", 3.6 if is_power else 1.8)
		if wielder.has_method("on_ranged_shot_recoil"):
			wielder.call("on_ranged_shot_recoil", is_power)


func reload_arrow() -> void:
	_set_arrow_loaded(true)


func stop_action() -> void:
	release_charge()
	_set_arrow_loaded(true)
	super.stop_action()


func _get_wielder() -> Node2D:
	var current: Node = get_parent()
	while is_instance_valid(current):
		if current.is_in_group("player") and current is Node2D:
			return current as Node2D
		current = current.get_parent()
	return null
