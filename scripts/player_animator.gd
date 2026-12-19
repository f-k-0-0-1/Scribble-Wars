class_name PlayerAnimator
extends RefCounted
## Procedural AAA animation & secondary-motion rig for Player.
## Drives weapon holding stances, locomotion stride/bob, shield blocking/parry/recoil,
## dash stretch, weapon-specific attack choreography, ground shadow, and micro-gauge.

var player: CharacterBody2D = null

var _drop_shadow: Polygon2D = null
var _gauge_bg: Polygon2D = null
var _gauge_fill: Polygon2D = null
var _gauge_sweet: Polygon2D = null

# Continuous motion state
var _walk_phase: float = 0.0
var _idle_time: float = 0.0

# Spring impulses
var _swap_spring: float = 0.0
var _dash_recover_spring: float = 0.0
var _hurt_spring: float = 0.0
var _shield_impact_spring: float = 0.0
var _shield_impact_parry: bool = false
var _ranged_recoil_spring: float = 0.0
var _ranged_recoil_heavy: bool = false
var _bow_release_snap: float = 0.0
var _bow_release_heavy: bool = false
var _block_blend: float = 0.0
var _dash_blend: float = 0.0

# Attack envelope
var _atk_active: bool = false
var _atk_weapon: String = "Sword"
var _atk_step: int = 1
var _atk_elapsed: float = 0.0
var _atk_duration: float = 0.42
var _atk_is_dash: bool = false

# Smoothed bone states
var _cur_body_pos: Vector2 = Vector2.ZERO
var _cur_body_scale: Vector2 = Vector2.ONE
var _cur_body_rot: float = 0.0
var _hat_offset: Vector2 = Vector2.ZERO
var _hat_rot: float = 0.0

var _cur_r_hand_pos: Vector2 = Vector2(45.0, -33.0)
var _cur_r_hand_rot: float = PI * 0.5
var _cur_r_hand_scale: Vector2 = Vector2(0.75, 0.75)
var _cur_r_sock_pos: Vector2 = Vector2(45.0, -37.0)
var _cur_r_sock_rot: float = -0.5235988
var _cur_r_pivot_off: float = 0.0

var _cur_l_hand_pos: Vector2 = Vector2(-45.0, -33.0)
var _cur_l_hand_rot: float = 0.0
var _cur_l_hand_scale: Vector2 = Vector2(0.75, 0.75)
var _cur_l_sock_pos: Vector2 = Vector2(-46.0, -50.0)
var _cur_l_sock_rot: float = 0.0
var _cur_l_pivot_off: float = 0.0

var _cur_shield_pos: Vector2 = Vector2.ZERO
var _cur_shield_scale: Vector2 = Vector2(0.7, 0.7)
var _cur_shield_rot_world: float = 0.0
var _shield_rot_initialized: bool = false


func setup(owner_player: CharacterBody2D) -> void:
	player = owner_player
	if not is_instance_valid(player):
		return

	# Stop BodyPivot/AnimationPlayer from overwriting procedural hand/body tracks;
	# clip durations remain intact in player.tscn for combo timing queries.
	var ap := player.get_node_or_null("BodyPivot/AnimationPlayer") as AnimationPlayer
	if is_instance_valid(ap):
		ap.stop()

	_setup_drop_shadow()
	_setup_micro_gauge()
	_snap_to_rest()


func _setup_drop_shadow() -> void:
	if is_instance_valid(_drop_shadow):
		return
	_drop_shadow = Polygon2D.new()
	_drop_shadow.name = "DropShadow"
	var pts := PackedVector2Array()
	for i in range(18):
		var a := float(i) / 18.0 * TAU
		pts.append(Vector2(cos(a) * 32.0, sin(a) * 14.0))
	_drop_shadow.polygon = pts
	_drop_shadow.color = Color(0.05, 0.06, 0.09, 0.34)
	_drop_shadow.position = Vector2(0.0, 26.0)
	_drop_shadow.z_index = -5
	player.add_child(_drop_shadow)


func _setup_micro_gauge() -> void:
	if is_instance_valid(_gauge_bg):
		return
	_gauge_bg = Polygon2D.new()
	_gauge_bg.name = "WeaponMicroGauge"
	_gauge_bg.polygon = PackedVector2Array([
		Vector2(-23.0, -4.5), Vector2(23.0, -4.5),
		Vector2(23.0, 4.5), Vector2(-23.0, 4.5),
	])
	_gauge_bg.color = Color("#1C1E26")
	_gauge_bg.position = Vector2(0.0, -56.0)
	_gauge_bg.z_index = 120
	_gauge_bg.visible = false
	player.add_child(_gauge_bg)

	var track := Polygon2D.new()
	track.name = "Track"
	track.polygon = PackedVector2Array([
		Vector2(-21.0, -2.8), Vector2(21.0, -2.8),
		Vector2(21.0, 2.8), Vector2(-21.0, 2.8),
	])
	track.color = Color("#F4F1EA")
	_gauge_bg.add_child(track)

	_gauge_sweet = Polygon2D.new()
	_gauge_sweet.name = "SweetSpot"
	# Active reload sweet-spot bracket [0.30 .. 0.72] mapped across [-20..+20] in COBALT_INK
	var x0 := lerpf(-20.0, 20.0, 0.30)
	var x1 := lerpf(-20.0, 20.0, 0.72)
	_gauge_sweet.polygon = PackedVector2Array([
		Vector2(x0, -2.5), Vector2(x1, -2.5),
		Vector2(x1, 2.5), Vector2(x0, 2.5),
	])
	_gauge_sweet.color = Color(0.176, 0.424, 0.875, 0.58)
	_gauge_sweet.visible = false
	_gauge_bg.add_child(_gauge_sweet)

	_gauge_fill = Polygon2D.new()
	_gauge_fill.name = "Fill"
	_gauge_fill.polygon = PackedVector2Array([
		Vector2(0.0, -2.2), Vector2(1.0, -2.2),
		Vector2(1.0, 2.2), Vector2(0.0, 2.2),
	])
	_gauge_fill.position = Vector2(-20.0, 0.0)
	_gauge_fill.color = Color("#2D6CDF")
	_gauge_bg.add_child(_gauge_fill)


func _snap_to_rest() -> void:
	var profile := _get_stance_profile(_get_weapon_name())
	_cur_r_hand_pos = profile["r_hand_pos"]
	_cur_r_hand_rot = profile["r_hand_rot"]
	_cur_r_sock_pos = profile["r_sock_pos"]
	_cur_r_sock_rot = profile["r_sock_rot"]
	_cur_l_hand_pos = profile["l_hand_pos"]
	_cur_l_hand_rot = profile["l_hand_rot"]
	_cur_l_sock_pos = profile["l_sock_pos"]
	_cur_l_sock_rot = profile["l_sock_rot"]
	_cur_shield_scale = Vector2.ONE * float(profile["shield_scale"])


func trigger_weapon_swap() -> void:
	_swap_spring = 1.0
	_atk_active = false
	_ranged_recoil_spring = 0.0


func trigger_dash_start() -> void:
	_dash_blend = 1.0
	_atk_active = false


func trigger_dash_end() -> void:
	_dash_recover_spring = 1.0


func trigger_hurt() -> void:
	_hurt_spring = 1.0
	_atk_active = false


func trigger_shield_impact(was_parry: bool) -> void:
	_shield_impact_spring = 1.0
	_shield_impact_parry = was_parry


func trigger_ranged_recoil(is_heavy: bool) -> void:
	if _get_weapon_name() == "Bow":
		_bow_release_snap = 1.0
		_bow_release_heavy = is_heavy
	else:
		_ranged_recoil_spring = 1.0
		_ranged_recoil_heavy = is_heavy


func trigger_attack(weapon_name: String, step: int, duration: float, is_dash_attack: bool) -> void:
	_atk_active = true
	_atk_weapon = weapon_name
	_atk_step = clampi(step, 1, 3)
	_atk_elapsed = 0.0
	_atk_duration = maxf(duration, 0.08)
	_atk_is_dash = is_dash_attack


func clear_attack() -> void:
	_atk_active = false


func _get_weapon_name() -> String:
	if is_instance_valid(player) and is_instance_valid(player.get("right_hand_item")):
		var item: Node = player.get("right_hand_item")
		var nm: Variant = item.get("item_name")
		if nm != null:
			return String(nm)
	return "Sword"


func _get_stance_profile(weapon_name: String) -> Dictionary:
	match weapon_name:
		"Spear":
			return {
				"r_hand_pos": Vector2(40.0, -24.0),
				"r_hand_rot": PI * 0.5 + 0.04,
				"r_sock_pos": Vector2(40.0, -28.0),
				"r_sock_rot": -0.44, # slight athletic hoplite cant
				"l_hand_pos": Vector2(-42.0, -37.0),
				"l_hand_rot": 0.06,
				"l_sock_pos": Vector2(-42.0, -53.0),
				"l_sock_rot": -0.06,
				"shield_scale": 0.76,
			}
		"Pistol":
			return {
				"r_hand_pos": Vector2(28.0, -34.0),
				"r_hand_rot": PI * 0.5,
				"r_sock_pos": Vector2(36.0, -36.0),
				"r_sock_rot": -0.5235988, # dead-straight along aim vector
				"l_hand_pos": Vector2(-38.0, -23.0),
				"l_hand_rot": -0.22,
				"l_sock_pos": Vector2(-40.0, -36.0),
				"l_sock_rot": -0.34,
				"shield_scale": 0.62,
			}
		"SMG":
			return {
				"r_hand_pos": Vector2(26.0, -30.0),
				"r_hand_rot": PI * 0.5,
				"r_sock_pos": Vector2(33.0, -34.0),
				"r_sock_rot": -0.5235988,
				"l_hand_pos": Vector2(-12.0, -40.0), # Two-handed forward barrel support!
				"l_hand_rot": 0.35,
				"l_sock_pos": Vector2(-36.0, -30.0),
				"l_sock_rot": -0.42,
				"shield_scale": 0.56,
			}
		"Bow":
			return {
				"r_hand_pos": Vector2(30.0, -35.0),
				"r_hand_rot": PI * 0.5 - 0.06,
				"r_sock_pos": Vector2(35.0, -35.0),
				"r_sock_rot": -0.46,
				"l_hand_pos": Vector2(-36.0, -24.0),
				"l_hand_rot": -0.20,
				"l_sock_pos": Vector2(-39.0, -38.0),
				"l_sock_rot": -0.30,
				"shield_scale": 0.60,
			}
		_:
			return {
				"r_hand_pos": Vector2(44.0, -34.0),
				"r_hand_rot": PI * 0.5 + 0.06,
				"r_sock_pos": Vector2(45.0, -38.0),
				"r_sock_rot": -0.48,
				"l_hand_pos": Vector2(-44.0, -33.0),
				"l_hand_rot": -0.05,
				"l_sock_pos": Vector2(-46.0, -49.0),
				"l_sock_rot": -0.14,
				"shield_scale": 0.72,
			}


func update(delta: float, aim_base_angle: float) -> void:
	if not is_instance_valid(player):
		return

	var body_sprite := player.get("body_sprite") as Sprite2D
	var body_pivot := player.get("body_pivot") as Node2D
	var hat_sprite := player.get("_hat_sprite") as Sprite2D
	var l_pivot := player.get("left_hand_pivot") as Node2D
	var r_pivot := player.get("right_hand_pivot") as Node2D
	var l_sock := player.get("left_socket") as Marker2D
	var r_sock := player.get("right_socket") as Marker2D
	var l_hand := player.get_node_or_null("LeftHandPivot/LeftHandSprite") as Sprite2D
	var r_hand := player.get_node_or_null("RightHandPivot/RightHandSprite") as Sprite2D
	var left_item := player.get("left_hand_item") as Node2D
	var right_item := player.get("right_hand_item") as Node2D

	if player.get("is_dead") == true:
		_update_dead_pose(delta, body_sprite, hat_sprite)
		return

	# Decay springs cleanly
	_idle_time += delta
	_swap_spring = move_toward(_swap_spring, 0.0, delta * 4.8)
	_dash_recover_spring = move_toward(_dash_recover_spring, 0.0, delta * 6.0)
	_hurt_spring = move_toward(_hurt_spring, 0.0, delta * 4.5)
	_shield_impact_spring = move_toward(_shield_impact_spring, 0.0, delta * 5.8)
	_ranged_recoil_spring = move_toward(_ranged_recoil_spring, 0.0, delta * 7.2)
	_bow_release_snap = move_toward(_bow_release_snap, 0.0, delta * 6.5)

	var is_dashing: bool = player.get("is_dash_invulnerable") == true or (player.get("state_machine") != null and player.get("state_machine").is_in_state("Dash"))
	var is_blocking: bool = player.get("is_blocking") == true
	var is_charging_bow: bool = is_instance_valid(right_item) and right_item.get("is_charging") == true
	var is_reloading_gun: bool = is_instance_valid(right_item) and right_item.get("is_reloading") == true
	var speed_ratio: float = clampf(player.velocity.length() / maxf(float(player.get("SPEED")), 1.0), 0.0, 1.4)

	_dash_blend = move_toward(_dash_blend, 1.0 if is_dashing else 0.0, delta * (20.0 if is_dashing else 11.0))
	_block_blend = move_toward(_block_blend, 1.0 if is_blocking else 0.0, delta * (20.0 if is_blocking else 13.0))

	if speed_ratio > 0.06 and not is_dashing:
		var stride_rate := 14.5 * clampf(speed_ratio, 0.55, 1.25)
		if is_blocking:
			stride_rate *= 0.85
		_walk_phase += delta * stride_rate
	else:
		# Softly settle toward nearest neutral pi-multiple for crisp stops
		_walk_phase = lerp(_walk_phase, roundf(_walk_phase / PI) * PI, 1.0 - exp(-10.0 * delta))

	if _atk_active:
		_atk_elapsed += delta
		if _atk_elapsed >= _atk_duration:
			_atk_active = false

	var weapon_name := _get_weapon_name()
	var profile := _get_stance_profile(weapon_name)

	# --------------------------------------------------
	# TARGET BODY TRANSFORMS
	# --------------------------------------------------
	var breath := sin(_idle_time * 3.1)
	var step_wave := sin(_walk_phase)
	var bounce_wave := absf(sin(_walk_phase))

	var t_body_pos := Vector2(0.0, lerpf(breath * -1.4, -bounce_wave * 3.8, clampf(speed_ratio, 0.0, 1.0)))
	var t_body_scale := Vector2(
		1.0 + breath * 0.022 * (1.0 - speed_ratio) - bounce_wave * 0.045 * speed_ratio,
		1.0 - breath * 0.022 * (1.0 - speed_ratio) + bounce_wave * 0.055 * speed_ratio
	)
	var t_body_rot := clampf(player.velocity.x / maxf(float(player.get("SPEED")), 1.0), -1.0, 1.0) * 0.085
	t_body_rot += step_wave * 0.032 * speed_ratio

	# Block defensive crouch
	if _block_blend > 0.01:
		t_body_scale = t_body_scale.lerp(Vector2(1.06, 0.94), _block_blend * 0.7)
		t_body_pos.y += 2.0 * _block_blend

	# Dash aerodynamic stretch & dash recovery cushion
	if _dash_blend > 0.01:
		t_body_scale = t_body_scale.lerp(Vector2(1.22, 0.80), _dash_blend)
		t_body_pos.y -= 2.5 * _dash_blend
	if _dash_recover_spring > 0.01:
		t_body_scale += Vector2(0.11, -0.10) * _dash_recover_spring

	# Hurt recoil squish
	if _hurt_spring > 0.01:
		t_body_scale += Vector2(0.15, -0.14) * _hurt_spring
		t_body_rot -= 0.14 * _hurt_spring * signf(player.facing_direction.x if absf(player.facing_direction.x) > 0.1 else 1.0)

	# --------------------------------------------------
	# TARGET RIGHT HAND & WEAPON SOCKET
	# --------------------------------------------------
	var t_r_hand_pos: Vector2 = profile["r_hand_pos"]
	var t_r_hand_rot: float = float(profile["r_hand_rot"])
	var t_r_hand_scale := Vector2(0.75, 0.75)
	var t_r_sock_pos: Vector2 = profile["r_sock_pos"]
	var t_r_sock_rot: float = float(profile["r_sock_rot"])
	var t_r_pivot_off: float = 0.0

	# Locomotion arm sway (stabilized gimbal for Pistol/Bow/SMG!)
	var aim_stable := 0.25 if (weapon_name == "Pistol" or weapon_name == "Bow" or weapon_name == "SMG") else 1.0
	var idle_sway := Vector2(cos(_idle_time * 1.9) * 1.2, sin(_idle_time * 3.1) * 1.8)
	var walk_sway := Vector2(
		step_wave * 3.2 * aim_stable,
		cos(_walk_phase * 2.0) * 2.2 * aim_stable - bounce_wave * 1.5
	) * clampf(speed_ratio, 0.0, 1.0)

	t_r_hand_pos += idle_sway * (1.0 - speed_ratio) + walk_sway
	t_r_sock_pos += idle_sway * (1.0 - speed_ratio) + walk_sway
	t_r_sock_rot += step_wave * 0.045 * speed_ratio * aim_stable

	# Weapon equip / swap flourish
	if _swap_spring > 0.01:
		var pop := sin(_swap_spring * PI)
		t_r_sock_pos += Vector2(-6.0 * pop, -10.0 * pop)
		t_r_hand_pos += Vector2(-6.0 * pop, -10.0 * pop)
		t_r_sock_rot -= 0.36 * pop
		t_r_hand_scale *= 1.0 + 0.14 * pop

	# --------------------------------------------------
	# TARGET LEFT HAND & SHIELD SOCKET
	# --------------------------------------------------
	var t_l_hand_pos: Vector2 = profile["l_hand_pos"]
	var t_l_hand_rot: float = float(profile["l_hand_rot"])
	var t_l_hand_scale := Vector2(0.75, 0.75)
	var t_l_sock_pos: Vector2 = profile["l_sock_pos"]
	var t_l_sock_rot: float = float(profile["l_sock_rot"])
	var t_l_pivot_off: float = 0.0
	var t_shield_scale: float = float(profile["shield_scale"])
	var t_shield_pos := Vector2.ZERO

	# Counter-swing off-hand shield on locomotion
	var l_walk_sway := Vector2(
		-step_wave * 3.4,
		-cos(_walk_phase * 2.0) * 2.0 - bounce_wave * 1.2
	) * clampf(speed_ratio, 0.0, 1.0)
	t_l_hand_pos += idle_sway * 0.85 * (1.0 - speed_ratio) + l_walk_sway
	t_l_sock_pos += idle_sway * 0.85 * (1.0 - speed_ratio) + l_walk_sway

	# Bow 2-Arm Draw-and-Loose Choreography
	if weapon_name == "Bow" and is_charging_bow:
		var dur := maxf(float(right_item.get("charge_duration")), 0.1)
		var c_ratio := clampf(float(right_item.get("charge_elapsed")) / dur, 0.0, 1.0)
		var tremble := Vector2(randf_range(-1.2, 1.2), randf_range(-1.0, 1.0)) if c_ratio >= 0.78 else Vector2.ZERO
		# Right arm steadies bow in front
		t_r_hand_pos = Vector2(28.0, -40.0) + tremble * 0.6
		t_r_sock_pos = Vector2(33.0, -37.0) + tremble * 0.6
		t_r_sock_rot = -0.5235988
		# Left hand pulls bowstring back smoothly!
		t_l_hand_pos = Vector2(-10.0, lerpf(-34.0, -14.0, c_ratio)) + tremble
		t_l_hand_rot = lerpf(0.25, 0.55, c_ratio)
		t_l_sock_pos = Vector2(-36.0, -28.0)
		t_l_sock_rot = -0.45
		t_shield_scale = 0.54
		t_body_rot -= 0.08 * c_ratio
		t_body_scale = Vector2(1.0 + 0.04 * c_ratio, 1.0 - 0.04 * c_ratio)

	if _bow_release_snap > 0.01:
		var snap := _bow_release_snap
		var kick := 1.45 if _bow_release_heavy else 1.0
		t_r_hand_pos += Vector2(0.0, 6.0 * snap * kick)
		t_r_sock_pos += Vector2(0.0, 5.0 * snap * kick)
		t_l_hand_pos += Vector2(-14.0 * snap, -10.0 * snap)
		t_body_pos += Vector2(0.0, 3.0 * snap)

	# Pistol / SMG Recoil & Active Reload Cylinder Spin
	if weapon_name == "Pistol" or weapon_name == "SMG":
		if _ranged_recoil_spring > 0.01:
			var rec := _ranged_recoil_spring
			var rec_mult := (1.45 if _ranged_recoil_heavy else 1.0) * (0.65 if weapon_name == "SMG" else 1.0)
			t_r_hand_pos += Vector2(0.0, 11.0 * rec * rec_mult)
			t_r_sock_pos += Vector2(0.0, 10.0 * rec * rec_mult)
			t_r_sock_rot += 0.24 * rec * rec_mult
			t_r_hand_rot += 0.16 * rec * rec_mult
			if weapon_name == "SMG":
				t_l_hand_pos += Vector2(0.0, 6.0 * rec * rec_mult)
			t_body_scale += Vector2(0.07 * rec, -0.06 * rec)
			t_body_rot -= 0.06 * rec
		elif is_reloading_gun:
			var rel_spin := sin(_idle_time * 18.0)
			t_r_hand_pos += Vector2(-10.0, 8.0 + rel_spin * 2.5)
			t_r_sock_pos += Vector2(-9.0, 8.0 + rel_spin * 2.5)
			t_r_sock_rot -= 0.52 - rel_spin * 0.22
			t_l_hand_pos = Vector2(-16.0, -30.0) # off-hand assists reload near chest
			t_l_sock_pos = Vector2(-32.0, -34.0)

	# Attack Pose Envelopes (Sword Combo 1/2/3, Spear Thrust 1/2/3, Dash-Attack)
	if _atk_active:
		var t := clampf(_atk_elapsed / _atk_duration, 0.0, 1.0)
		var d_mult := 1.25 if _atk_is_dash else 1.0
		if _atk_weapon == "Sword":
			if _atk_step == 1:
				var swing := _eval_punch_curve(t, 0.24, 0.58)
				t_r_pivot_off += swing * 0.36 * d_mult
				t_r_hand_pos += Vector2(swing * 11.0, -swing * 8.0)
				t_r_sock_pos += Vector2(swing * 6.0, -swing * 5.0)
				t_body_rot += swing * 0.11
				t_body_scale += Vector2(absf(swing) * 0.09, -absf(swing) * 0.08)
				t_l_hand_pos += Vector2(-swing * 4.0, swing * 3.0)
			elif _atk_step == 2:
				var backhand := _eval_punch_curve(t, 0.25, 0.60)
				t_r_pivot_off -= backhand * 0.40 * d_mult
				t_r_hand_pos += Vector2(-backhand * 12.0, -backhand * 9.0)
				t_r_sock_pos += Vector2(-backhand * 7.0, -backhand * 5.0)
				t_body_rot -= backhand * 0.13
				t_body_scale += Vector2(absf(backhand) * 0.10, -absf(backhand) * 0.09)
				t_l_hand_pos += Vector2(backhand * 5.0, backhand * 2.0)
			else:
				var heavy := _eval_punch_curve(t, 0.30, 0.66)
				t_r_pivot_off += heavy * 0.48 * d_mult
				t_r_hand_pos += Vector2(heavy * 13.0, -heavy * 12.0)
				t_r_sock_pos += Vector2(heavy * 8.0, -heavy * 7.0)
				t_body_rot += heavy * 0.15
				t_body_scale += Vector2(heavy * 0.12, -heavy * 0.11)
				# Left shield bashes forward in combo finisher!
				var bash := maxf(heavy, 0.0)
				t_l_hand_pos += Vector2(14.0 * bash, -16.0 * bash)
				t_l_sock_pos += Vector2(16.0 * bash, -18.0 * bash)
				t_shield_scale += 0.16 * bash
		elif _atk_weapon == "Spear":
			var thrust := _eval_punch_curve(t, 0.24, 0.58)
			var fin_mult := 1.42 if _atk_step >= 3 else 1.0
			var side_sign := -1.0 if _atk_step == 2 else 1.0
			t_r_hand_pos += Vector2(-thrust * 4.0 * side_sign, -thrust * 18.0 * fin_mult * d_mult)
			t_r_sock_pos += Vector2(-thrust * 3.0 * side_sign, -thrust * 14.0 * fin_mult * d_mult)
			t_r_hand_rot -= thrust * 0.10 * side_sign
			t_body_rot -= thrust * 0.09 * side_sign
			t_body_scale += Vector2(-thrust * 0.06, thrust * 0.11 * fin_mult)
			# Hoplite shield braces slightly forward during spear jab
			var brace := maxf(thrust, 0.0)
			t_l_hand_pos += Vector2(5.0 * brace, -9.0 * brace)
			t_l_sock_pos += Vector2(5.0 * brace, -9.0 * brace)

	# Smooth Guard / Shield Block Stance (Sweeps shield centered in front of torso!)
	if _block_blend > 0.01:
		var tremor := Vector2.ZERO
		var stam_ratio := float(player.get("current_stamina")) / maxf(float(player.get("max_stamina")), 1.0)
		if is_blocking and stam_ratio < 0.30:
			tremor = Vector2(randf_range(-2.2, 2.2), randf_range(-1.6, 1.6))

		var block_l_hand := Vector2(-12.0, -44.0) + tremor
		var block_l_sock := Vector2(-12.0, -56.0) + tremor
		t_l_hand_pos = t_l_hand_pos.lerp(block_l_hand, _block_blend)
		t_l_sock_pos = t_l_sock_pos.lerp(block_l_sock, _block_blend)
		t_l_hand_rot = lerpf(t_l_hand_rot, 0.24, _block_blend)
		t_l_sock_rot = lerpf(t_l_sock_rot, 0.0, _block_blend)
		t_l_pivot_off = lerpf(t_l_pivot_off, 0.12, _block_blend)
		t_shield_scale = lerpf(t_shield_scale, 1.14, _block_blend)
		t_shield_pos += Vector2(0.0, -8.0) * _block_blend

		# Tuck weapon arm safely behind shield ready to counter
		t_r_hand_pos = t_r_hand_pos.lerp(Vector2(42.0, -24.0), _block_blend * 0.85)
		t_r_sock_pos = t_r_sock_pos.lerp(Vector2(43.0, -26.0), _block_blend * 0.85)
		t_r_sock_rot = lerpf(t_r_sock_rot, float(profile["r_sock_rot"]) - 0.32, _block_blend)

	# Shield Absorb / Parry Impact Recoil Impulse
	if _shield_impact_spring > 0.01:
		var imp := _shield_impact_spring
		var imp_mult := 1.45 if _shield_impact_parry else 1.0
		t_shield_pos += Vector2(0.0, 12.0 * imp * imp_mult)
		t_shield_scale += 0.18 * imp * imp_mult
		t_l_hand_pos += Vector2(0.0, 8.0 * imp * imp_mult)
		t_body_pos += Vector2(0.0, 4.0 * imp)
		t_body_scale += Vector2(0.09 * imp, -0.08 * imp)

	# Dash Streamline Pose (tuck shield & sweep weapon smoothly)
	if _dash_blend > 0.01:
		t_l_hand_pos = t_l_hand_pos.lerp(Vector2(-34.0, -22.0), _dash_blend)
		t_l_sock_pos = t_l_sock_pos.lerp(Vector2(-36.0, -34.0), _dash_blend)
		t_l_sock_rot = lerpf(t_l_sock_rot, -0.45, _dash_blend)
		t_shield_scale = lerpf(t_shield_scale, 0.58, _dash_blend)
		t_r_hand_pos = t_r_hand_pos.lerp(Vector2(42.0, -20.0), _dash_blend)
		t_r_sock_pos = t_r_sock_pos.lerp(Vector2(42.0, -22.0), _dash_blend)
		t_r_sock_rot = lerpf(t_r_sock_rot, float(profile["r_sock_rot"]) + 0.42, _dash_blend)

	# --------------------------------------------------
	# SMOOTH EXPONENTIAL DAMP & APPLY TO RIG NODES
	# --------------------------------------------------
	var w_fast := 1.0 - exp(-26.0 * delta)
	var w_med := 1.0 - exp(-18.0 * delta)

	_cur_body_pos = _cur_body_pos.lerp(t_body_pos, w_fast)
	_cur_body_scale = _cur_body_scale.lerp(t_body_scale, w_fast)
	_cur_body_rot = lerp_angle(_cur_body_rot, t_body_rot, w_fast)

	_cur_r_hand_pos = _cur_r_hand_pos.lerp(t_r_hand_pos, w_fast)
	_cur_r_hand_rot = lerp_angle(_cur_r_hand_rot, t_r_hand_rot, w_fast)
	_cur_r_hand_scale = _cur_r_hand_scale.lerp(t_r_hand_scale, w_fast)
	_cur_r_sock_pos = _cur_r_sock_pos.lerp(t_r_sock_pos, w_fast)
	_cur_r_sock_rot = lerp_angle(_cur_r_sock_rot, t_r_sock_rot, w_fast)
	_cur_r_pivot_off = lerp(_cur_r_pivot_off, t_r_pivot_off, w_fast)

	_cur_l_hand_pos = _cur_l_hand_pos.lerp(t_l_hand_pos, w_med)
	_cur_l_hand_rot = lerp_angle(_cur_l_hand_rot, t_l_hand_rot, w_med)
	_cur_l_hand_scale = _cur_l_hand_scale.lerp(t_l_hand_scale, w_med)
	_cur_l_sock_pos = _cur_l_sock_pos.lerp(t_l_sock_pos, w_med)
	_cur_l_sock_rot = lerp_angle(_cur_l_sock_rot, t_l_sock_rot, w_med)
	_cur_l_pivot_off = lerp(_cur_l_pivot_off, t_l_pivot_off, w_med)

	_cur_shield_pos = _cur_shield_pos.lerp(t_shield_pos, w_fast)
	_cur_shield_scale = _cur_shield_scale.lerp(Vector2.ONE * t_shield_scale, w_med)

	if is_instance_valid(body_pivot):
		body_pivot.rotation = _cur_body_rot
	if is_instance_valid(body_sprite):
		body_sprite.position = _cur_body_pos
		body_sprite.scale = _cur_body_scale
		body_sprite.rotation = 0.0

	# Secondary inertia lag on Hero Hat / Helmet
	if is_instance_valid(hat_sprite) and hat_sprite.visible:
		var vel_norm := player.velocity / maxf(float(player.get("SPEED")), 1.0)
		var t_hat := Vector2(0.0, -48.0) + Vector2(-vel_norm.x * 3.5, clampf(-vel_norm.y * 2.5, -3.0, 3.0) - _cur_body_pos.y * 0.45)
		_hat_offset = _hat_offset.lerp(t_hat, 1.0 - exp(-15.0 * delta))
		_hat_rot = lerp(_hat_rot, -_cur_body_rot * 0.9 - vel_norm.x * 0.09, 1.0 - exp(-15.0 * delta))
		hat_sprite.position = _hat_offset
		hat_sprite.rotation = _hat_rot

	if is_instance_valid(r_pivot):
		r_pivot.rotation = aim_base_angle + _cur_r_pivot_off
	if is_instance_valid(r_hand):
		r_hand.position = _cur_r_hand_pos
		r_hand.rotation = _cur_r_hand_rot
		r_hand.scale = _cur_r_hand_scale
	if is_instance_valid(r_sock):
		r_sock.position = _cur_r_sock_pos
		r_sock.rotation = _cur_r_sock_rot

	if is_instance_valid(l_pivot):
		l_pivot.rotation = aim_base_angle + _cur_l_pivot_off
	if is_instance_valid(l_hand):
		l_hand.position = _cur_l_hand_pos
		l_hand.rotation = _cur_l_hand_rot
		l_hand.scale = _cur_l_hand_scale
	if is_instance_valid(l_sock):
		l_sock.position = _cur_l_sock_pos
		l_sock.rotation = _cur_l_sock_rot

	# ShieldPivot smooth world orientation & raise/lower scale (avoids fighting combo finisher attack_3)
	if is_instance_valid(left_item):
		var sh_ap := left_item.get_node_or_null("AnimationPlayer") as AnimationPlayer
		var playing_bash := is_instance_valid(sh_ap) and sh_ap.is_playing() and sh_ap.current_animation == &"attack_3"
		var sh_pivot := left_item.get_node_or_null("ShieldPivot") as Node2D
		if is_instance_valid(sh_pivot) and not playing_bash:
			sh_pivot.position = _cur_shield_pos
			sh_pivot.scale = _cur_shield_scale
			if _block_blend > 0.05:
				var desired_shield_rot: float = player.facing_direction.angle() + deg_to_rad(float(player.get("shield_forward_offset_degrees")))
				if not _shield_rot_initialized:
					_cur_shield_rot_world = sh_pivot.global_rotation
					_shield_rot_initialized = true
				_cur_shield_rot_world = lerp_angle(_cur_shield_rot_world, desired_shield_rot, w_med)
				sh_pivot.global_rotation = _cur_shield_rot_world
			else:
				_shield_rot_initialized = false
				sh_pivot.rotation = lerp_angle(sh_pivot.rotation, 0.0, w_med)

	_update_drop_shadow(speed_ratio, is_dashing)
	_update_micro_gauge(right_item, weapon_name, is_charging_bow, is_reloading_gun)


func _eval_punch_curve(t: float, windup_end: float, hit_end: float) -> float:
	if t < windup_end:
		var u := t / maxf(windup_end, 0.01)
		return -sin(u * PI * 0.5) * 0.55 # coil back negative
	elif t < hit_end:
		var u := (t - windup_end) / maxf(hit_end - windup_end, 0.01)
		return lerpf(-0.55, 1.0, sin(u * PI * 0.5)) # fast explosive snap forward!
	else:
		var u := (t - hit_end) / maxf(1.0 - hit_end, 0.01)
		return lerpf(1.0, 0.0, 1.0 - pow(1.0 - u, 2.0))


func _update_drop_shadow(speed_ratio: float, is_dashing: bool) -> void:
	if not is_instance_valid(_drop_shadow):
		return
	var airborne := clampf(absf(minf(_cur_body_pos.y, 0.0)) / 8.0, 0.0, 1.0)
	var sx := 1.0 - airborne * 0.14 + (0.22 if is_dashing else 0.0) + speed_ratio * 0.06
	var sy := 1.0 - airborne * 0.14 - (0.20 if is_dashing else 0.0)
	_drop_shadow.scale = Vector2(sx, sy)
	_drop_shadow.modulate.a = 0.65 if is_dashing else 1.0


func _update_micro_gauge(right_item: Node2D, weapon_name: String, is_charging_bow: bool, is_reloading_gun: bool) -> void:
	if not is_instance_valid(_gauge_bg) or not is_instance_valid(_gauge_fill):
		return
	if weapon_name == "Bow" and is_charging_bow and is_instance_valid(right_item):
		var dur := maxf(float(right_item.get("charge_duration")), 0.1)
		var ratio := clampf(float(right_item.get("charge_elapsed")) / dur, 0.0, 1.0)
		var is_full := ratio >= 0.78
		_gauge_bg.visible = true
		if is_instance_valid(_gauge_sweet):
			_gauge_sweet.visible = false
		_gauge_bg.scale = Vector2.ONE * (1.0 + 0.08 * sin(float(Time.get_ticks_msec()) * 0.02)) if is_full else Vector2.ONE
		_gauge_fill.scale = Vector2(maxf(40.0 * ratio, 0.5), 1.0)
		_gauge_fill.color = Color("#F4D03F") if is_full else Color("#2D6CDF")
	elif (weapon_name == "Pistol" or weapon_name == "SMG") and is_reloading_gun and is_instance_valid(right_item):
		var reload_dur := maxf(float(right_item.get("reload_duration")), 0.2)
		var atk_spd := maxf(float(player.get("_hero_atk_speed_mult")), 1.0)
		var eff_dur := reload_dur / atk_spd
		var ratio := clampf(float(right_item.get("_reload_elapsed")) / maxf(eff_dur, 0.2), 0.0, 1.0)
		var in_sweet := ratio >= 0.30 and ratio <= 0.72
		_gauge_bg.visible = true
		if is_instance_valid(_gauge_sweet):
			_gauge_sweet.visible = true
		_gauge_bg.scale = Vector2(1.06, 1.15) if in_sweet else Vector2.ONE
		_gauge_fill.scale = Vector2(maxf(40.0 * ratio, 0.5), 1.0)
		_gauge_fill.color = Color("#F4D03F") if in_sweet else Color("#555B6E")
	else:
		_gauge_bg.visible = false
		_gauge_bg.scale = Vector2.ONE


func _update_dead_pose(delta: float, body_sprite: Sprite2D, hat_sprite: Sprite2D) -> void:
	if is_instance_valid(_gauge_bg):
		_gauge_bg.visible = false
	if is_instance_valid(body_sprite):
		body_sprite.scale = body_sprite.scale.lerp(Vector2(1.18, 0.65), 1.0 - exp(-10.0 * delta))
		body_sprite.position = body_sprite.position.lerp(Vector2(0.0, 10.0), 1.0 - exp(-10.0 * delta))
		body_sprite.rotation = lerp_angle(body_sprite.rotation, 0.28, 1.0 - exp(-10.0 * delta))
	if is_instance_valid(hat_sprite):
		hat_sprite.position = hat_sprite.position.lerp(Vector2(12.0, -28.0), 1.0 - exp(-8.0 * delta))
	if is_instance_valid(_drop_shadow):
		_drop_shadow.modulate.a = move_toward(_drop_shadow.modulate.a, 0.0, delta * 3.0)
