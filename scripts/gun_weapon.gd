extends "res://scripts/equipment.gd"

const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")
const FLOATING_DAMAGE := preload("res://scripts/floating_damage.gd")

signal ammo_changed(current_ammo: int, max_ammo: int, is_reloading: bool, active_window: bool)

@export var bullet_scene: PackedScene
@export var bullet_damage: int = 19
@export var bullet_speed: float = 960.0
@export var spread_degrees: float = 2.5
@export var shot_camera_shake: float = 2.4
@export var max_ammo: int = 7
@export var reload_duration: float = 0.95

var current_ammo: int = 7
var is_reloading: bool = false
var _reload_elapsed: float = 0.0
var next_shot_overcharged: bool = false

@onready var muzzle: Marker2D = $GripPivot/Muzzle
@onready var gun_sprite: Sprite2D = $GripPivot/GunSprite


func _ready() -> void:
	super._ready()
	current_ammo = maxi(max_ammo, 1)


func _process(delta: float) -> void:
	if is_instance_valid(gun_sprite):
		if is_reloading and _is_in_active_window():
			var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.04)
			gun_sprite.modulate = Color(1.0, 0.92, 0.55, 1.0).lerp(Color(1.0, 1.0, 1.0, 1.0), pulse * 0.45)
		elif next_shot_overcharged or (not is_reloading and current_ammo == 1):
			var g_pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.024)
			gun_sprite.modulate = Color(1.0, 0.88, 0.35, 1.0).lerp(Color.WHITE, g_pulse * 0.35)
		else:
			gun_sprite.modulate = Color.WHITE

	if not is_reloading:
		return
	var effective_reload := reload_duration
	var wielder := _get_wielder()
	if is_instance_valid(wielder) and wielder.get("_hero_atk_speed_mult") != null:
		effective_reload = reload_duration / maxf(float(wielder.get("_hero_atk_speed_mult")), 1.0)
	_reload_elapsed += delta
	var ratio := clampf(_reload_elapsed / maxf(effective_reload, 0.2), 0.0, 1.0)
	if ratio >= 1.0:
		_finish_reload(false)
	else:
		ammo_changed.emit(current_ammo, max_ammo, true, _is_in_active_window(ratio))


func _is_in_active_window(ratio: float = -1.0) -> bool:
	if not is_reloading:
		return false
	var r := ratio
	if r < 0.0:
		r = clampf(_reload_elapsed / maxf(reload_duration, 0.2), 0.0, 1.0)
	return r >= 0.30 and r <= 0.72


func can_fire() -> bool:
	return not is_reloading and current_ammo > 0


func start_reload() -> void:
	if is_reloading:
		return
	is_reloading = true
	_reload_elapsed = 0.0
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_trap_tick"):
		am.call("play_trap_tick")
	ammo_changed.emit(current_ammo, max_ammo, true, false)


func try_active_reload() -> bool:
	if not is_reloading:
		return false
	if _is_in_active_window():
		_finish_reload(true)
		return true
	return false


func _finish_reload(was_active_reload: bool) -> void:
	is_reloading = false
	_reload_elapsed = 0.0
	current_ammo = maxi(max_ammo, 1)
	if was_active_reload:
		next_shot_overcharged = true
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_parry_chime"):
			am.call("play_parry_chime")
		var scene := get_tree().current_scene if is_inside_tree() else null
		var wielder := _get_wielder()
		if scene != null and is_instance_valid(wielder):
			FLOATING_DAMAGE.spawn(scene, wielder.global_position + Vector2(0, -28), "FAST RELOAD!", Color(1.0, 0.88, 0.28, 1.0), 16)
			if scene.has_method("notify_hint_action"):
				scene.call("notify_hint_action", "active_reload")
	else:
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_button_click"):
			am.call("play_button_click")
	ammo_changed.emit(current_ammo, max_ammo, false, false)


func get_action_badge_text() -> String:
	if is_reloading:
		return "RELOAD [TAP!]" if _is_in_active_window() else "RELOAD..."
	if current_ammo == 1 or next_shot_overcharged:
		return "OVERCHARGE!"
	return "SHOOT %d/%d" % [current_ammo, max_ammo]


func set_combo_step(_step: int) -> void:
	pass


func fire_bullet() -> void:
	if is_reloading or current_ammo <= 0:
		if not is_reloading:
			start_reload()
		return

	var is_overcharged := (current_ammo == 1) or next_shot_overcharged
	next_shot_overcharged = false
	current_ammo = maxi(current_ammo - 1, 0)

	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("play_gun_shot"):
		audio_manager.call("play_gun_shot")

	if bullet_scene == null:
		return

	var target_parent: Node = get_tree().current_scene
	if target_parent == null:
		target_parent = get_tree().root
	if target_parent == null:
		return

	var wielder := _get_wielder()
	var spawn_pos := muzzle.global_position if is_instance_valid(muzzle) else global_position
	var aim_dir := Vector2.UP.rotated(global_rotation)

	if is_instance_valid(wielder):
		var locked: Variant = wielder.get("locked_target")
		if is_instance_valid(locked) and locked is Node2D:
			var to_target: Vector2 = (locked as Node2D).global_position - spawn_pos
			if to_target.length_squared() > 0.001:
				aim_dir = to_target.normalized()
		else:
			var facing: Variant = wielder.get("facing_direction")
			if facing is Vector2 and (facing as Vector2).length_squared() > 0.001:
				aim_dir = (facing as Vector2).normalized()

	var eff_spread := spread_degrees * (0.4 if is_overcharged else 1.0)
	if eff_spread > 0.0:
		aim_dir = aim_dir.rotated(deg_to_rad(randf_range(-eff_spread, eff_spread)))

	var dmg := float(bullet_damage) * (1.85 if is_overcharged else 1.0)
	var spd := float(bullet_speed) * (1.2 if is_overcharged else 1.0)
	var bounces := 0

	if is_instance_valid(wielder) and wielder.get("_hero_ranged_dmg_mult") != null:
		dmg *= float(wielder.get("_hero_ranged_dmg_mult"))

	var sm := get_node_or_null("/root/SceneManager")
	if sm != null and sm.has_method("has_run_perk"):
		if bool(sm.call("has_run_perk", "ricochet_rounds")):
			bounces = 1
			dmg *= 1.2
		if bool(sm.call("has_run_perk", "heavy_caliber")):
			dmg *= 1.25

	var wid_gun := WeaponCatalog.id_from_item_name(item_name)
	if WeaponCatalog.is_weapon_overclocked(wid_gun, self):
		if (wid_gun == "pistol" and is_overcharged) or (wid_gun == "smg" and get("overdrive_mag") == true):
			bounces = maxi(bounces, 1)

	var bullet := bullet_scene.instantiate()
	if bullet == null:
		return
	bullet.set("damage", maxi(roundi(dmg), 1))
	bullet.set("speed", spd)
	bullet.set("bounces_remaining", bounces)
	bullet.set("is_overcharged", is_overcharged)
	target_parent.add_child(bullet)
	if bullet.has_method("launch"):
		bullet.call("launch", spawn_pos, aim_dir, wielder)

	var flash_col := Color(1.0, 0.85, 0.25, 1.0) if is_overcharged else Color(1.0, 0.92, 0.55, 1.0)
	COMBAT_VFX.spawn_muzzle_flash(target_parent, spawn_pos, aim_dir, flash_col)
	var eject_right := Vector2(-aim_dir.y, aim_dir.x)
	var breech_pos := gun_sprite.global_position if is_instance_valid(gun_sprite) else spawn_pos
	COMBAT_VFX.spawn_shell_casing(target_parent, breech_pos, eject_right - aim_dir * 0.25, flash_col)
	if is_overcharged:
		FLOATING_DAMAGE.spawn(target_parent, spawn_pos + Vector2(0, -18), "OVERCHARGE!", Color(1.0, 0.86, 0.28, 1.0), 15)

	if is_instance_valid(wielder):
		if wielder.has_method("add_camera_shake"):
			wielder.call("add_camera_shake", 4.0 if is_overcharged else shot_camera_shake)
		if wielder.has_method("on_ranged_shot_recoil"):
			wielder.call("on_ranged_shot_recoil", is_overcharged)

	if current_ammo <= 0:
		start_reload()
	else:
		ammo_changed.emit(current_ammo, max_ammo, false, false)


func _get_wielder() -> Node2D:
	var current: Node = get_parent()
	while is_instance_valid(current):
		if current.is_in_group("player") and current is Node2D:
			return current as Node2D
		current = current.get_parent()
	return null
