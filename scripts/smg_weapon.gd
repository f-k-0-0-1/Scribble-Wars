extends "res://scripts/gun_weapon.gd"
## Scrapfire SMG: full-auto 24-round spray weapon with Overdrive active-reload magazine.

@export var fire_interval: float = 0.095
var supports_auto_fire: bool = true
var overdrive_mag: bool = false


func _ready() -> void:
	max_ammo = 24
	bullet_damage = 11
	bullet_speed = 1040.0
	spread_degrees = 5.5
	shot_camera_shake = 1.4
	reload_duration = 1.05
	super._ready()


func _process(delta: float) -> void:
	super._process(delta)
	if overdrive_mag and not is_reloading and is_instance_valid(gun_sprite):
		var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.036)
		gun_sprite.modulate = Color(1.0, 0.72, 0.28, 1.0).lerp(Color.WHITE, pulse * 0.35)


func get_effective_fire_interval(speed_mult: float = 1.0) -> float:
	var base := maxf(fire_interval, 0.055)
	if overdrive_mag:
		base *= 0.72
	return maxf(base / maxf(speed_mult, 0.5), 0.045)


func _finish_reload(was_active_reload: bool) -> void:
	overdrive_mag = was_active_reload
	super._finish_reload(was_active_reload)


func get_action_badge_text() -> String:
	if is_reloading:
		return "RELOAD [TAP!]" if _is_in_active_window() else "RELOAD..."
	if overdrive_mag:
		return "OVERDRIVE %d/%d!" % [current_ammo, max_ammo]
	return "SPRAY %d/%d" % [current_ammo, max_ammo]


func fire_bullet() -> void:
	if overdrive_mag:
		next_shot_overcharged = true
	super.fire_bullet()
	if current_ammo <= 0:
		overdrive_mag = false
