extends CanvasLayer
## Developer Mod Menu unlocked with secret code "predator"
## (type "predator" anywhere on keyboard or click DEV -> enter "predator", toggle with F9).

const DEV_CODE := "predator"
const HUD_FONT: Font = preload("res://fonts/EightBitDragon-anqx.ttf")
const UI_THEME := preload("res://scripts/ui_theme.gd")
const PERK_CATALOG := preload("res://scripts/perk_catalog.gd")
const PERK_DRAFT_SCRIPT := preload("res://scripts/perk_draft_overlay.gd")
const SHOP_OVERLAY_SCRIPT := preload("res://scripts/shop_overlay.gd")
const TREASURE_CHEST_SCRIPT := preload("res://scripts/treasure_chest.gd")
const BOSS_WARLORD_SCRIPT := preload("res://scripts/boss_warlord.gd")

const SPEAR_SCENE: PackedScene = preload("res://scenes/SpearEnemy.tscn")
const DUAL_AXE_SCENE: PackedScene = preload("res://scenes/DualAxeEnemy.tscn")
const ARCHER_SCENE: PackedScene = preload("res://scenes/ArcherEnemy.tscn")
const GUNNER_SCENE: PackedScene = preload("res://scenes/GunnerEnemy.tscn")
const HEALTH_PICKUP_SCENE: PackedScene = preload("res://scenes/health_pickup.tscn")
const EXPLOSIVE_BARREL_SCENE: PackedScene = preload("res://scenes/explosive_barrel.tscn")

# Persistent mod flags across scenes/floors
var is_unlocked: bool = false
var god_mode: bool = false
var infinite_stamina: bool = false
var zero_cooldowns: bool = false
var no_knockback: bool = false
var always_counter_crit: bool = false
var one_hit_kill: bool = false
var infinite_ammo: bool = false
var instant_bow_charge: bool = false
var infinite_flasks: bool = false
var noclip: bool = false:
	set(v):
		noclip = v
		_apply_noclip_state()

var infinite_shards: bool = false:
	set(v):
		infinite_shards = v
		_refresh_live_economy_uis()

var infinite_gold: bool = false:
	set(v):
		infinite_gold = v
		_refresh_live_economy_uis()

var loot_mult_10x: bool = false
var pickup_magnet: bool = false

var ai_freeze: bool = false
var disable_traps: bool = false
var ambient_particles: bool = true
var show_fps: bool = false:
	set(v):
		show_fps = v
		if is_instance_valid(_fps_label):
			_fps_label.visible = show_fps
			if show_fps and _fps_label.text.is_empty():
				_fps_label.text = "FPS: %d" % Engine.get_frames_per_second()

var move_speed_mult: float = 1.0
var damage_mult: float = 1.0
var attack_speed_mult: float = 1.0
var time_scale_override: float = 1.0
var camera_zoom: float = 1.0

var _key_buffer: String = ""
var _last_key_msec: int = 0
var _was_paused_before_open: bool = false
var _fps_accum: float = 0.0
var _was_zero_cd: bool = false
var _was_speed_overridden: bool = false
var _was_zoom_overridden: bool = false
var _last_ambient_applied: bool = true
var _last_scene_id: int = 0

# UI nodes
var _backdrop: ColorRect = null
var _panel: PanelContainer = null
var _code_dialog: Control = null
var _code_input: LineEdit = null
var _code_status: Label = null
var _toast_label: Label = null
var _fps_label: Label = null
var _econ_status_lbl: Label = null
var _tab_container: TabContainer = null

# Control bindings for syncing UI state cleanly
var _chk_god: CheckButton
var _chk_stam: CheckButton
var _chk_cd: CheckButton
var _chk_ohk: CheckButton
var _chk_nokb: CheckButton
var _chk_crit: CheckButton
var _chk_ammo: CheckButton
var _chk_bow: CheckButton
var _chk_flask: CheckButton
var _chk_noclip: CheckButton
var _chk_inf_shards: CheckButton
var _chk_inf_gold: CheckButton
var _chk_loot10x: CheckButton
var _chk_magnet: CheckButton
var _chk_freeze: CheckButton
var _chk_traps: CheckButton
var _chk_particles: CheckButton
var _chk_fps: CheckButton

var _sld_speed: HSlider
var _lbl_speed: Label
var _sld_dmg: HSlider
var _lbl_dmg: Label
var _sld_atkspd: HSlider
var _lbl_atkspd: Label
var _sld_time: HSlider
var _lbl_time: Label
var _sld_zoom: HSlider
var _lbl_zoom: Label


func _ready() -> void:
	layer = 120
	if not OS.is_debug_build():
		visible = false
		set_process(false)
		set_process_input(false)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_hide_all()


func _input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if event is InputEventKey:
		var kev := event as InputEventKey
		if not kev.pressed or kev.echo:
			return

		if kev.keycode == KEY_ESCAPE:
			if is_instance_valid(_panel) and _panel.visible:
				close_menu()
				get_viewport().set_input_as_handled()
				return
			if is_instance_valid(_code_dialog) and _code_dialog.visible:
				_close_code_prompt()
				get_viewport().set_input_as_handled()
				return

		if is_unlocked and kev.keycode == KEY_F9:
			toggle_menu()
			get_viewport().set_input_as_handled()
			return

		# Don't capture keystrokes while typing into the code LineEdit
		if is_instance_valid(_code_dialog) and _code_dialog.visible:
			return

		var uni := kev.unicode
		if uni >= 65 and uni <= 90:
			uni += 32
		if uni >= 97 and uni <= 122:
			var now := Time.get_ticks_msec()
			if now - _last_key_msec > 3000:
				_key_buffer = ""
			_last_key_msec = now
			_key_buffer += char(uni)
			if _key_buffer.length() > 16:
				_key_buffer = _key_buffer.substr(_key_buffer.length() - 16)
			if _key_buffer.ends_with(DEV_CODE):
				_key_buffer = ""
				if not is_unlocked:
					is_unlocked = true
					_show_toast("DEV MOD MENU UNLOCKED!")
					var am := get_node_or_null("/root/AudioManager")
					if am != null and am.has_method("play_parry_chime"):
						am.call("play_parry_chime")
				toggle_menu()


func _process(delta: float) -> void:
	if not OS.is_debug_build():
		return
	var tree := get_tree()
	if tree == null:
		return

	if is_instance_valid(_fps_label):
		_fps_label.visible = show_fps
		if show_fps:
			_fps_accum += delta
			if _fps_accum >= 0.20:
				_fps_accum = 0.0
				_fps_label.text = "FPS: %d  |  %.1fms" % [Engine.get_frames_per_second(), delta * 1000.0]

	if not _is_any_popup_visible():
		var target_ts := get_target_time_scale()
		# Preserve active hitstop slowdowns when time_scale is temporarily lowered
		if Engine.time_scale >= target_ts - 0.01 or (absf(Engine.time_scale - target_ts) > 0.05 and Engine.time_scale > 0.35):
			Engine.time_scale = target_ts

	var player := tree.get_first_node_in_group("player") as Node2D
	if is_instance_valid(player) and player.get("is_dead") != true:
		if absf(move_speed_mult - 1.0) > 0.01:
			_was_speed_overridden = true
			var base_spd_val: Variant = player.get("base_move_speed")
			var base_spd: float = float(base_spd_val) if base_spd_val != null else 300.0
			player.set("SPEED", base_spd * move_speed_mult)
		elif _was_speed_overridden:
			_was_speed_overridden = false
			var base_spd_val2: Variant = player.get("base_move_speed")
			player.set("SPEED", float(base_spd_val2) if base_spd_val2 != null else 300.0)

		if infinite_stamina:
			var max_stam: Variant = player.get("max_stamina")
			if max_stam != null:
				player.set("current_stamina", float(max_stam))
				player.set("is_guard_broken", false)

		if zero_cooldowns:
			_was_zero_cd = true
			player.set("_dash_cooldown_remaining", 0.0)
			player.set("can_dash", true)
			player.set("attack_cooldown", 0.05)
		elif _was_zero_cd:
			_was_zero_cd = false
			player.set("attack_cooldown", 0.22)

		if no_knockback:
			player.set("knockback_timer", 0.0)
			player.set("knockback_velocity", Vector2.ZERO)

		if always_counter_crit and float(player.get("_counter_empower_timer")) < 0.5:
			player.set("_counter_empower_timer", 1.5)

		if infinite_ammo:
			var weapon: Variant = player.get("right_hand_item")
			if is_instance_valid(weapon):
				if weapon.get("is_reloading") == true:
					weapon.set("is_reloading", false)
					weapon.set("_reload_elapsed", 0.0)
				var max_a: Variant = weapon.get("max_ammo")
				if max_a != null:
					weapon.set("current_ammo", int(max_a))
					weapon.set("next_shot_overcharged", true)
					if weapon.get("overdrive_mag") != null:
						weapon.set("overdrive_mag", true)
					if player.has_method("_sync_weapon_badge"):
						player.call("_sync_weapon_badge")

		if infinite_flasks:
			var cur_fl: Variant = player.get("flask_charges")
			var max_fl: Variant = player.get("max_flask_charges")
			if cur_fl != null and max_fl != null and int(cur_fl) < int(max_fl):
				player.set("flask_charges", int(max_fl))
				player.emit_signal("flask_changed", int(max_fl), int(max_fl), int(player.get("flask_heal_amount")))

		if noclip:
			_apply_noclip_state_for_player(player)

		if pickup_magnet and not tree.paused:
			_pull_pickups_to_player(tree, player, delta)

		if absf(camera_zoom - 1.0) > 0.01:
			_was_zoom_overridden = true
			var cam := player.get("player_camera") as Camera2D
			if is_instance_valid(cam):
				cam.zoom = Vector2(camera_zoom, camera_zoom)
		elif _was_zoom_overridden:
			_was_zoom_overridden = false
			var cam2 := player.get("player_camera") as Camera2D
			if is_instance_valid(cam2):
				cam2.zoom = Vector2.ONE

	var scene := tree.current_scene
	if is_instance_valid(scene):
		var sid := scene.get_instance_id()
		if sid != _last_scene_id or ambient_particles != _last_ambient_applied:
			_last_scene_id = sid
			_last_ambient_applied = ambient_particles
			var atmo := scene.get_node_or_null("AtmosphereController")
			if is_instance_valid(atmo) and atmo.has_method("set_particles_enabled"):
				atmo.call("set_particles_enabled", ambient_particles)


func _apply_noclip_state() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var player := tree.get_first_node_in_group("player") as Node2D
	if is_instance_valid(player):
		_apply_noclip_state_for_player(player)


func _apply_noclip_state_for_player(player: Node2D) -> void:
	if not is_instance_valid(player) or player.get("is_dead") == true:
		return
	var body := player as CollisionObject2D
	if body == null:
		return
	if noclip:
		if not body.has_meta("_dev_orig_mask"):
			body.set_meta("_dev_orig_mask", body.collision_mask)
		body.collision_mask = 0
	elif body.has_meta("_dev_orig_mask"):
		body.collision_mask = int(body.get_meta("_dev_orig_mask"))
		body.remove_meta("_dev_orig_mask")


func _pull_pickups_to_player(tree: SceneTree, player: Node2D, delta: float) -> void:
	var pull_step := 760.0 * delta
	for c in tree.get_nodes_in_group("currency_pickups"):
		if is_instance_valid(c) and c is Node2D:
			var n := c as Node2D
			n.global_position = n.global_position.move_toward(player.global_position, pull_step)
	var cur_hp: Variant = player.get("current_health")
	var max_hp: Variant = player.get("max_health")
	if cur_hp != null and max_hp != null and int(cur_hp) < int(max_hp):
		for p in tree.get_nodes_in_group("pickups"):
			if is_instance_valid(p) and p is Node2D:
				var pn := p as Node2D
				pn.global_position = pn.global_position.move_toward(player.global_position, pull_step)


func get_target_time_scale() -> float:
	return clampf(time_scale_override, 0.2, 2.5)


func _is_any_popup_visible() -> bool:
	return (
		(is_instance_valid(_panel) and _panel.visible)
		or (is_instance_valid(_code_dialog) and _code_dialog.visible)
	)


func open_code_or_menu() -> void:
	if not OS.is_debug_build():
		return
	if is_unlocked:
		open_menu()
	else:
		open_code_prompt()


func open_code_prompt() -> void:
	if not OS.is_debug_build():
		return
	if is_unlocked:
		open_menu()
		return
	_was_paused_before_open = get_tree().paused
	get_tree().paused = true
	_backdrop.visible = true
	_panel.visible = false
	_code_dialog.visible = true
	_update_panel_bounds()
	_code_status.text = ""
	_code_input.text = ""
	_code_input.grab_focus()


func _close_code_prompt() -> void:
	_code_dialog.visible = false
	_backdrop.visible = false
	get_tree().paused = _was_paused_before_open


func toggle_menu() -> void:
	if not OS.is_debug_build():
		return
	if not is_unlocked:
		open_code_prompt()
		return
	if _panel.visible:
		close_menu()
	else:
		open_menu()


func open_menu() -> void:
	if not OS.is_debug_build():
		return
	if not is_unlocked:
		open_code_prompt()
		return
	if not _code_dialog.visible:
		_was_paused_before_open = get_tree().paused
	_code_dialog.visible = false
	_backdrop.visible = true
	_panel.visible = true
	_update_panel_bounds()
	get_tree().paused = true
	_sync_controls_from_state()
	_refresh_econ_status_label()


func close_menu(force_unpause: bool = false) -> void:
	_panel.visible = false
	_code_dialog.visible = false
	_backdrop.visible = false
	if force_unpause:
		_was_paused_before_open = false
		get_tree().paused = false
		var scene := get_tree().current_scene
		if scene != null:
			var pm := scene.get_node_or_null("PauseMenu")
			if pm != null and pm.has_method("close_menu"):
				pm.call("close_menu")
	else:
		get_tree().paused = _was_paused_before_open
	Engine.time_scale = get_target_time_scale()


func _update_panel_bounds() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var sz := vp.get_visible_rect().size
	if is_instance_valid(_panel):
		var pw := clampf(sz.x * 0.86, 360.0, 620.0)
		var ph := clampf(sz.y * 0.84, 300.0, 445.0)
		_panel.set_anchors_preset(Control.PRESET_CENTER)
		_panel.offset_left = -pw * 0.5
		_panel.offset_top = -ph * 0.5
		_panel.offset_right = pw * 0.5
		_panel.offset_bottom = ph * 0.5
	if is_instance_valid(_code_dialog):
		var cw := clampf(sz.x * 0.80, 280.0, 390.0)
		var ch := clampf(sz.y * 0.55, 195.0, 230.0)
		_code_dialog.set_anchors_preset(Control.PRESET_CENTER)
		_code_dialog.offset_left = -cw * 0.5
		_code_dialog.offset_top = -ch * 0.5
		_code_dialog.offset_right = cw * 0.5
		_code_dialog.offset_bottom = ch * 0.5


func _hide_all() -> void:
	if is_instance_valid(_backdrop):
		_backdrop.visible = false
	if is_instance_valid(_panel):
		_panel.visible = false
	if is_instance_valid(_code_dialog):
		_code_dialog.visible = false


func _on_code_submitted(entered: String = "") -> void:
	var candidate := (entered if not entered.is_empty() else _code_input.text).strip_edges().to_lower()
	if candidate == DEV_CODE:
		is_unlocked = true
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_parry_chime"):
			am.call("play_parry_chime")
		_show_toast("DEV MOD MENU UNLOCKED!")
		_code_dialog.visible = false
		_panel.visible = true
		_update_panel_bounds()
		_sync_controls_from_state()
		_refresh_econ_status_label()
	else:
		_code_status.text = "INVALID CODE"
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_trap_snap"):
			am.call("play_trap_snap")


func reset_all_mods() -> void:
	god_mode = false
	infinite_stamina = false
	zero_cooldowns = false
	no_knockback = false
	always_counter_crit = false
	one_hit_kill = false
	infinite_ammo = false
	instant_bow_charge = false
	infinite_flasks = false
	noclip = false
	infinite_shards = false
	infinite_gold = false
	loot_mult_10x = false
	pickup_magnet = false
	ai_freeze = false
	disable_traps = false
	ambient_particles = true
	show_fps = false
	move_speed_mult = 1.0
	damage_mult = 1.0
	attack_speed_mult = 1.0
	time_scale_override = 1.0
	camera_zoom = 1.0
	Engine.time_scale = 1.0
	_sync_controls_from_state()
	_refresh_econ_status_label()
	_show_toast("ALL MODS RESET")


func _sync_controls_from_state() -> void:
	_chk_god.button_pressed = god_mode
	_chk_stam.button_pressed = infinite_stamina
	_chk_cd.button_pressed = zero_cooldowns
	_chk_ohk.button_pressed = one_hit_kill
	_chk_nokb.button_pressed = no_knockback
	_chk_crit.button_pressed = always_counter_crit
	_chk_ammo.button_pressed = infinite_ammo
	_chk_bow.button_pressed = instant_bow_charge
	_chk_flask.button_pressed = infinite_flasks
	_chk_noclip.button_pressed = noclip
	_chk_inf_shards.button_pressed = infinite_shards
	_chk_inf_gold.button_pressed = infinite_gold
	_chk_loot10x.button_pressed = loot_mult_10x
	_chk_magnet.button_pressed = pickup_magnet
	_chk_freeze.button_pressed = ai_freeze
	_chk_traps.button_pressed = disable_traps
	_chk_particles.button_pressed = ambient_particles
	_chk_fps.button_pressed = show_fps

	_sld_speed.value = move_speed_mult
	_lbl_speed.text = "Move Speed: %.1fx" % move_speed_mult
	_sld_dmg.value = damage_mult
	_lbl_dmg.text = "Damage Mult: %.1fx" % damage_mult
	_sld_atkspd.value = attack_speed_mult
	_lbl_atkspd.text = "Attack Speed: %.1fx" % attack_speed_mult
	_sld_time.value = time_scale_override
	_lbl_time.text = "Game Speed: %.2fx" % time_scale_override
	_sld_zoom.value = camera_zoom
	_lbl_zoom.text = "Camera Zoom: %.2fx" % camera_zoom


func _refresh_econ_status_label() -> void:
	if not is_instance_valid(_econ_status_lbl):
		return
	var sv := get_node_or_null("/root/SaveManager")
	var tree := get_tree()
	var scene := tree.current_scene if tree != null else null
	var shards_txt := "INF" if infinite_shards else str(int(sv.call("get_shards")) if sv != null and sv.has_method("get_shards") else 0)
	var gold_val: int = int(scene.get("_run_gold")) if is_instance_valid(scene) and scene.get("_run_gold") != null else 0
	var gold_txt := "INF" if infinite_gold else str(gold_val)
	var sm := get_node_or_null("/root/SceneManager")
	var perk_count: int = (sm.call("get_run_perks") as Array).size() if sm != null and sm.has_method("get_run_perks") else 0
	var weap_count: int = (sv.call("get_unlocked_weapons") as Array).size() if sv != null and sv.has_method("get_unlocked_weapons") else 1
	_econ_status_lbl.text = "SHARDS: %s   •   GOLD: %s   •   WEAPONS: %d/5   •   PERKS: %d" % [
		shards_txt, gold_txt, weap_count, perk_count
	]


func _refresh_live_economy_uis() -> void:
	_refresh_econ_status_label()
	var tree := get_tree()
	if tree == null:
		return
	var scene := tree.current_scene
	if is_instance_valid(scene):
		if scene.has_method("_refresh_currency_hud"):
			scene.call("_refresh_currency_hud")
		if scene.has_method("_refresh_shop_header"):
			scene.call("_refresh_shop_header")
		var shop := scene.get_node_or_null("ShopOverlay")
		if is_instance_valid(shop) and shop.has_method("refresh"):
			shop.call("refresh")
	for fm in tree.get_nodes_in_group("field_merchant"):
		if is_instance_valid(fm) and fm.has_method("_refresh_bar"):
			fm.call("_refresh_bar")


func _show_toast(msg: String) -> void:
	if not is_instance_valid(_toast_label):
		return
	_toast_label.text = msg
	_toast_label.visible = true
	_toast_label.modulate.a = 1.0
	var tw := _toast_label.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_interval(1.4)
	tw.tween_property(_toast_label, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func() -> void:
		if is_instance_valid(_toast_label):
			_toast_label.visible = false
	)


# ==================================================
# UI CONSTRUCTION
# ==================================================

func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.name = "ModBackdrop"
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.03, 0.04, 0.07, 0.55)
	_backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			if is_instance_valid(_panel) and _panel.visible:
				close_menu()
			elif is_instance_valid(_code_dialog) and _code_dialog.visible:
				_close_code_prompt()
	)
	add_child(_backdrop)

	_toast_label = Label.new()
	_toast_label.name = "ModToast"
	_toast_label.anchor_left = 0.5
	_toast_label.anchor_right = 0.5
	_toast_label.offset_left = -250.0
	_toast_label.offset_top = 34.0
	_toast_label.offset_right = 250.0
	_toast_label.offset_bottom = 72.0
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI_THEME.style_label(_toast_label, 17, UI_THEME.COL_CYAN, UI_THEME.COL_INK_DARK, 5)
	_toast_label.visible = false
	add_child(_toast_label)

	_fps_label = Label.new()
	_fps_label.name = "FpsCounterLabel"
	_fps_label.anchor_left = 0.5
	_fps_label.anchor_right = 0.5
	_fps_label.offset_left = -120.0
	_fps_label.offset_top = 10.0
	_fps_label.offset_right = 120.0
	_fps_label.offset_bottom = 34.0
	_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI_THEME.style_label(_fps_label, 14, UI_THEME.COL_EMERALD, UI_THEME.COL_INK_DARK, 4)
	_fps_label.visible = false
	add_child(_fps_label)

	_build_code_dialog()
	_build_mod_panel()


func _make_panel_style(bg: Color = UI_THEME.COL_SLATE_CARD, border: Color = UI_THEME.COL_CYAN) -> StyleBoxFlat:
	return UI_THEME.make_panel_style(bg, border, 3, 14, 10)


func _build_code_dialog() -> void:
	var box := PanelContainer.new()
	box.name = "DevCodeDialog"
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -195.0
	box.offset_top = -115.0
	box.offset_right = 195.0
	box.offset_bottom = 115.0
	box.add_theme_stylebox_override("panel", _make_panel_style(UI_THEME.COL_SLATE_CARD, UI_THEME.COL_CYAN))
	_backdrop.add_child(box)
	_code_dialog = box

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	box.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	margin.add_child(vb)

	var title := Label.new()
	title.text = "DEVELOPER ACCESS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI_THEME.style_label(title, 18, UI_THEME.COL_CYAN)
	vb.add_child(title)

	_code_input = LineEdit.new()
	_code_input.placeholder_text = "Enter developer code..."
	_code_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_input.add_theme_font_override("font", HUD_FONT)
	_code_input.add_theme_font_size_override("font_size", 15)
	_code_input.text_submitted.connect(_on_code_submitted)
	vb.add_child(_code_input)

	_code_status = Label.new()
	_code_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI_THEME.style_label(_code_status, 13, UI_THEME.COL_CRIMSON)
	vb.add_child(_code_status)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)

	var unlock_btn := _make_action_btn("UNLOCK", func() -> void: _on_code_submitted(), UI_THEME.COL_CYAN, UI_THEME.COL_INK_DARK)
	unlock_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(unlock_btn)

	var cancel_btn := _make_action_btn("CLOSE", _close_code_prompt)
	cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(cancel_btn)


func _build_mod_panel() -> void:
	_panel = PanelContainer.new()
	_panel.name = "ModPanel"
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -305.0
	_panel.offset_top = -220.0
	_panel.offset_right = 305.0
	_panel.offset_bottom = 220.0
	_panel.clip_contents = true
	_panel.add_theme_stylebox_override("panel", _make_panel_style(UI_THEME.COL_SLATE_CARD, UI_THEME.COL_CYAN))
	_backdrop.add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	_panel.add_child(margin)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 8)
	margin.add_child(root_vb)

	# Header
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	root_vb.add_child(header)

	var title := Label.new()
	title.text = "PREDATOR DEV SUITE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI_THEME.style_label(title, 16, UI_THEME.COL_CYAN)
	header.add_child(title)

	header.add_child(_make_action_btn("RESET", reset_all_mods, UI_THEME.COL_CRIMSON, Color.WHITE))
	header.add_child(_make_action_btn("RESUME", func() -> void: close_menu(true), UI_THEME.COL_EMERALD, Color.WHITE))
	header.add_child(_make_action_btn("BACK", func() -> void: close_menu(false)))

	# Live economy telemetry bar
	var econ_bar := PanelContainer.new()
	econ_bar.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(Color(0.08, 0.10, 0.15, 0.96), UI_THEME.COL_GOLD, 2, 8, 2))
	root_vb.add_child(econ_bar)

	var econ_pad := MarginContainer.new()
	econ_pad.add_theme_constant_override("margin_left", 10)
	econ_pad.add_theme_constant_override("margin_right", 10)
	econ_pad.add_theme_constant_override("margin_top", 4)
	econ_pad.add_theme_constant_override("margin_bottom", 4)
	econ_bar.add_child(econ_pad)

	_econ_status_lbl = Label.new()
	_econ_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI_THEME.style_label(_econ_status_lbl, 11, UI_THEME.COL_GOLD)
	econ_pad.add_child(_econ_status_lbl)

	_tab_container = TabContainer.new()
	_tab_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tab_container.add_theme_font_override("font", HUD_FONT)
	_tab_container.add_theme_font_size_override("font_size", 12)
	root_vb.add_child(_tab_container)

	_build_player_tab()
	_build_economy_tab()
	_build_combat_spawn_tab()
	_build_world_warp_tab()


func _make_scroll_page(tab_title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = tab_title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tab_container.add_child(scroll)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	scroll.add_child(vb)
	return vb


func _make_section_label(parent: Control, text_str: String, color: Color = UI_THEME.COL_GOLD) -> void:
	var lbl := Label.new()
	lbl.text = text_str
	UI_THEME.style_label(lbl, 12, color)
	parent.add_child(lbl)


func _make_toggle(parent: Control, label_text: String, initial: bool, on_toggle: Callable) -> CheckButton:
	var cb := CheckButton.new()
	cb.text = label_text
	cb.button_pressed = initial
	cb.focus_mode = Control.FOCUS_NONE
	cb.add_theme_font_override("font", HUD_FONT)
	cb.add_theme_font_size_override("font_size", 12)
	cb.add_theme_color_override("font_color", UI_THEME.COL_PARCHMENT)
	cb.toggled.connect(on_toggle)
	parent.add_child(cb)
	return cb


func _make_slider(parent: Control, label_text: String, min_v: float, max_v: float, step_v: float, init_v: float, on_change: Callable) -> Dictionary:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	parent.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	UI_THEME.style_label(lbl, 12, UI_THEME.COL_PARCHMENT)
	row.add_child(lbl)

	var sld := HSlider.new()
	sld.min_value = min_v
	sld.max_value = max_v
	sld.step = step_v
	sld.value = init_v
	sld.value_changed.connect(on_change)
	row.add_child(sld)
	return {"slider": sld, "label": lbl}


func _make_action_btn(
	label_text: String,
	cb: Callable,
	bg_col: Color = UI_THEME.COL_PARCHMENT_CARD,
	font_col: Color = UI_THEME.COL_INK_DARK
) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(74, 32)
	var hover_c := bg_col.lightened(0.14)
	var press_c := bg_col.darkened(0.14)
	UI_THEME.style_button(btn, bg_col, hover_c, press_c, font_col, 11, UI_THEME.COL_INK_DARK)
	btn.pressed.connect(cb)
	return btn


func _build_player_tab() -> void:
	var vb := _make_scroll_page("PLAYER")

	_make_section_label(vb, "COMBAT & SURVIVAL MODS", UI_THEME.COL_CYAN)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 2)
	vb.add_child(grid)

	_chk_god = _make_toggle(grid, "God Mode (Invincible)", god_mode, func(v: bool) -> void: god_mode = v)
	_chk_stam = _make_toggle(grid, "Infinite Shield Stamina", infinite_stamina, func(v: bool) -> void: infinite_stamina = v)
	_chk_cd = _make_toggle(grid, "Zero Dash/Attack CD", zero_cooldowns, func(v: bool) -> void: zero_cooldowns = v)
	_chk_nokb = _make_toggle(grid, "No Knockback", no_knockback, func(v: bool) -> void: no_knockback = v)
	_chk_crit = _make_toggle(grid, "Always Counter Crit (+40%)", always_counter_crit, func(v: bool) -> void: always_counter_crit = v)
	_chk_ohk = _make_toggle(grid, "One-Hit Kill (9999 DMG)", one_hit_kill, func(v: bool) -> void: one_hit_kill = v)
	_chk_ammo = _make_toggle(grid, "Infinite Ammo + Overcharge", infinite_ammo, func(v: bool) -> void: infinite_ammo = v)
	_chk_bow = _make_toggle(grid, "Instant Bow Power Shot", instant_bow_charge, func(v: bool) -> void: instant_bow_charge = v)
	_chk_flask = _make_toggle(grid, "Infinite Heal Flasks", infinite_flasks, func(v: bool) -> void: infinite_flasks = v)
	_chk_noclip = _make_toggle(grid, "Noclip (Pass Walls)", noclip, func(v: bool) -> void: noclip = v)

	var spd := _make_slider(vb, "Move Speed: 1.0x", 0.5, 3.0, 0.1, move_speed_mult, func(v: float) -> void:
		move_speed_mult = v
		_lbl_speed.text = "Move Speed: %.1fx" % v
	)
	_sld_speed = spd["slider"]
	_lbl_speed = spd["label"]

	var dmg := _make_slider(vb, "Damage Mult: 1.0x", 0.5, 10.0, 0.5, damage_mult, func(v: float) -> void:
		damage_mult = v
		_lbl_dmg.text = "Damage Mult: %.1fx" % v
	)
	_sld_dmg = dmg["slider"]
	_lbl_dmg = dmg["label"]

	var atk := _make_slider(vb, "Attack Speed: 1.0x", 1.0, 3.0, 0.1, attack_speed_mult, func(v: float) -> void:
		attack_speed_mult = v
		_lbl_atkspd.text = "Attack Speed: %.1fx" % v
	)
	_sld_atkspd = atk["slider"]
	_lbl_atkspd = atk["label"]

	var hp_row := HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 8)
	vb.add_child(hp_row)
	hp_row.add_child(_make_action_btn("HEAL FULL HP", _act_heal_full, UI_THEME.COL_EMERALD, Color.WHITE))
	hp_row.add_child(_make_action_btn("+500 MAX HP", _act_boost_max_hp, UI_THEME.COL_GOLD, UI_THEME.COL_INK_DARK))
	hp_row.add_child(_make_action_btn("RESTORE 100 HP", _act_reset_hp))
	hp_row.add_child(_make_action_btn("REFILL FLASKS", _act_refill_flasks, UI_THEME.COL_CYAN, UI_THEME.COL_INK_DARK))


func _build_economy_tab() -> void:
	var vb := _make_scroll_page("ECONOMY & GEAR")

	_make_section_label(vb, "CURRENCY & LOOT CHEATS", UI_THEME.COL_CYAN)
	var e_grid := GridContainer.new()
	e_grid.columns = 2
	e_grid.add_theme_constant_override("h_separation", 12)
	e_grid.add_theme_constant_override("v_separation", 2)
	vb.add_child(e_grid)

	_chk_inf_shards = _make_toggle(e_grid, "Infinite Ink Shards", infinite_shards, func(v: bool) -> void: infinite_shards = v)
	_chk_inf_gold = _make_toggle(e_grid, "Infinite Run Gold", infinite_gold, func(v: bool) -> void: infinite_gold = v)
	_chk_loot10x = _make_toggle(e_grid, "10x Shard & Gold Drops", loot_mult_10x, func(v: bool) -> void: loot_mult_10x = v)
	_chk_magnet = _make_toggle(e_grid, "Pickup Vacuum Magnet", pickup_magnet, func(v: bool) -> void: pickup_magnet = v)

	var curr_row := HBoxContainer.new()
	curr_row.add_theme_constant_override("separation", 8)
	vb.add_child(curr_row)
	curr_row.add_child(_make_action_btn("+1,000 SHARDS", _act_grant_shards, UI_THEME.COL_CYAN, UI_THEME.COL_INK_DARK))
	curr_row.add_child(_make_action_btn("+1,000 GOLD", _act_grant_gold, UI_THEME.COL_GOLD, UI_THEME.COL_INK_DARK))
	curr_row.add_child(_make_action_btn("RESET SHARDS (0)", _act_reset_shards, UI_THEME.COL_CRIMSON, Color.WHITE))
	curr_row.add_child(_make_action_btn("OPEN ARMORY SHOP", _act_open_armory_shop, UI_THEME.COL_EMERALD, Color.WHITE))

	_make_section_label(vb, "ARMORY & ROGUELITE PROGRESSION", UI_THEME.COL_GOLD)
	var prog_grid := GridContainer.new()
	prog_grid.columns = 2
	prog_grid.add_theme_constant_override("h_separation", 8)
	prog_grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(prog_grid)
	prog_grid.add_child(_make_action_btn("UNLOCK ALL & LV5", _act_unlock_all_armory, UI_THEME.COL_GOLD, UI_THEME.COL_INK_DARK))
	prog_grid.add_child(_make_action_btn("MAX STATS ONLY (LV5)", _act_max_stats_only))
	prog_grid.add_child(_make_action_btn("GRANT ALL 8 PERKS", _act_grant_all_perks, UI_THEME.COL_CYAN, UI_THEME.COL_INK_DARK))
	prog_grid.add_child(_make_action_btn("OPEN PERK DRAFT", _act_open_perk_draft))


func _build_combat_spawn_tab() -> void:
	var vb := _make_scroll_page("COMBAT & SPAWN")

	_make_section_label(vb, "EQUIP WEAPON", UI_THEME.COL_GOLD)
	var w_row := HBoxContainer.new()
	w_row.add_theme_constant_override("separation", 8)
	vb.add_child(w_row)
	w_row.add_child(_make_action_btn("SWORD", func() -> void: _act_equip(0)))
	w_row.add_child(_make_action_btn("SPEAR", func() -> void: _act_equip(1)))
	w_row.add_child(_make_action_btn("PISTOL", func() -> void: _act_equip(2)))
	w_row.add_child(_make_action_btn("BOW", func() -> void: _act_equip(3)))
	w_row.add_child(_make_action_btn("SMG", func() -> void: _act_equip(4), UI_THEME.COL_GOLD, UI_THEME.COL_INK_DARK))

	_make_section_label(vb, "SPAWN ENEMIES, PROPS & PICKUPS", Color(1.0, 0.48, 0.42, 1.0))
	var s_grid := GridContainer.new()
	s_grid.columns = 3
	s_grid.add_theme_constant_override("h_separation", 8)
	s_grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(s_grid)
	s_grid.add_child(_make_action_btn("+ SPEAR", func() -> void: _act_spawn_enemy(SPEAR_SCENE)))
	s_grid.add_child(_make_action_btn("+ DUAL AXE", func() -> void: _act_spawn_enemy(DUAL_AXE_SCENE)))
	s_grid.add_child(_make_action_btn("+ ARCHER", func() -> void: _act_spawn_enemy(ARCHER_SCENE)))
	s_grid.add_child(_make_action_btn("+ GUNNER", func() -> void: _act_spawn_enemy(GUNNER_SCENE)))
	s_grid.add_child(_make_action_btn("+ BARREL", _act_spawn_barrel, UI_THEME.COL_GOLD, UI_THEME.COL_INK_DARK))
	s_grid.add_child(_make_action_btn("+ CHEST", _act_spawn_chest, UI_THEME.COL_GOLD, UI_THEME.COL_INK_DARK))
	s_grid.add_child(_make_action_btn("+ BOSS WARLORD", _act_spawn_boss, UI_THEME.COL_CRIMSON, Color.WHITE))
	s_grid.add_child(_make_action_btn("+3 HEAL ORBS", _act_spawn_heals, UI_THEME.COL_EMERALD, Color.WHITE))
	s_grid.add_child(_make_action_btn("WEAKEN ALL (1 HP)", _act_weaken_enemies))
	s_grid.add_child(_make_action_btn("KILL ALL ENEMIES", _act_kill_all_enemies, UI_THEME.COL_CRIMSON, Color.WHITE))

	_make_section_label(vb, "WAVE & RUN CONTROL", UI_THEME.COL_CYAN)
	var wave_row := HBoxContainer.new()
	wave_row.add_theme_constant_override("separation", 8)
	vb.add_child(wave_row)
	wave_row.add_child(_make_action_btn("SKIP WAVE", _act_skip_wave))
	wave_row.add_child(_make_action_btn("UNLOCK STAIRS", _act_unlock_exit, UI_THEME.COL_CYAN, UI_THEME.COL_INK_DARK))
	wave_row.add_child(_make_action_btn("INSTANT WIN", _act_force_victory, UI_THEME.COL_GOLD, UI_THEME.COL_INK_DARK))


func _build_world_warp_tab() -> void:
	var vb := _make_scroll_page("WORLD & WARP")

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	vb.add_child(grid)

	_chk_freeze = _make_toggle(grid, "Freeze Enemy AI", ai_freeze, func(v: bool) -> void: ai_freeze = v)
	_chk_traps = _make_toggle(grid, "Disable Spike Traps", disable_traps, func(v: bool) -> void: disable_traps = v)
	_chk_particles = _make_toggle(grid, "Ambient Particles", ambient_particles, func(v: bool) -> void: ambient_particles = v)
	_chk_fps = _make_toggle(grid, "Show FPS Counter", show_fps, func(v: bool) -> void: show_fps = v)

	var ts := _make_slider(vb, "Game Speed: 1.00x", 0.2, 2.5, 0.05, time_scale_override, func(v: float) -> void:
		time_scale_override = v
		_lbl_time.text = "Game Speed: %.2fx" % v
	)
	_sld_time = ts["slider"]
	_lbl_time = ts["label"]

	var zm := _make_slider(vb, "Camera Zoom: 1.00x", 0.5, 1.6, 0.05, camera_zoom, func(v: float) -> void:
		camera_zoom = v
		_lbl_zoom.text = "Camera Zoom: %.2fx" % v
	)
	_sld_zoom = zm["slider"]
	_lbl_zoom = zm["label"]

	_make_section_label(vb, "LEVEL WARP", Color(0.55, 0.95, 0.65, 1.0))
	var warp_row := HBoxContainer.new()
	warp_row.add_theme_constant_override("separation", 8)
	vb.add_child(warp_row)
	warp_row.add_child(_make_action_btn("FLOOR 1", func() -> void: _act_warp("res://scenes/dungeon_01.tscn")))
	warp_row.add_child(_make_action_btn("FLOOR 2", func() -> void: _act_warp("res://scenes/dungeon_02.tscn")))
	warp_row.add_child(_make_action_btn("FLOOR 3", func() -> void: _act_warp("res://scenes/dungeon_03.tscn")))
	warp_row.add_child(_make_action_btn("ENDLESS", func() -> void: _act_warp("res://scenes/dungeon_endless.tscn"), UI_THEME.COL_CRIMSON, Color.WHITE))
	warp_row.add_child(_make_action_btn("MAIN MENU", func() -> void:
		close_menu(true)
		var sm := get_node_or_null("/root/SceneManager")
		if sm != null:
			sm.call("go_to_menu")
	, UI_THEME.COL_SLATE_CARD, UI_THEME.COL_GOLD))


# ==================================================
# DEV ACTIONS
# ==================================================

func _get_player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D


func _act_heal_full() -> void:
	var p := _get_player()
	if is_instance_valid(p):
		var mhp := int(p.get("max_health"))
		p.set("current_health", mhp)
		p.emit_signal("health_changed", mhp, mhp)
		_show_toast("HEALED FULL HP")


func _act_boost_max_hp() -> void:
	var p := _get_player()
	if is_instance_valid(p):
		var mhp := int(p.get("max_health")) + 500
		p.set("max_health", mhp)
		p.set("current_health", mhp)
		p.emit_signal("health_changed", mhp, mhp)
		_show_toast("MAX HP: %d" % mhp)


func _act_reset_hp() -> void:
	var p := _get_player()
	if is_instance_valid(p):
		p.set("max_health", 100)
		p.set("current_health", 100)
		p.emit_signal("health_changed", 100, 100)


func _act_refill_flasks() -> void:
	var p := _get_player()
	if is_instance_valid(p) and p.has_method("refill_heal_flask"):
		p.call("refill_heal_flask", 99)
		_show_toast("HEAL FLASKS REFILLED!")


func _act_equip(idx: int) -> void:
	var sv := get_node_or_null("/root/SaveManager")
	var all_ids := ["sword", "spear", "pistol", "bow", "smg"]
	if sv != null and idx >= 0 and idx < all_ids.size() and sv.has_method("unlock_weapon"):
		if not bool(sv.call("is_weapon_unlocked", all_ids[idx])):
			sv.call("unlock_weapon", all_ids[idx], 0)
	var p := _get_player()
	if is_instance_valid(p):
		if p.has_method("refresh_unlocked_weapons"):
			p.call("refresh_unlocked_weapons")
		if p.has_method("equip_weapon_index"):
			p.call("equip_weapon_index", idx, true)
	_refresh_live_economy_uis()


func _act_unlock_all_armory() -> void:
	var sv := get_node_or_null("/root/SaveManager")
	if sv != null and sv.has_method("unlock_all_armory_dev"):
		sv.call("unlock_all_armory_dev")
	var p := _get_player()
	if is_instance_valid(p):
		if p.has_method("_apply_hero_and_run_perks"):
			p.call("_apply_hero_and_run_perks")
		if p.has_method("refresh_unlocked_weapons"):
			p.call("refresh_unlocked_weapons")
	_refresh_live_economy_uis()
	_show_toast("ALL WEAPONS + STATS MAXED!")


func _act_max_stats_only() -> void:
	var sv := get_node_or_null("/root/SaveManager")
	if sv != null and sv.has_method("max_stats_dev"):
		sv.call("max_stats_dev")
	var p := _get_player()
	if is_instance_valid(p) and p.has_method("_apply_hero_and_run_perks"):
		p.call("_apply_hero_and_run_perks")
	_refresh_live_economy_uis()
	_show_toast("ALL HERO STATS LV5!")


func _act_grant_shards() -> void:
	var sv := get_node_or_null("/root/SaveManager")
	if sv != null and sv.has_method("add_shards"):
		sv.call("add_shards", 1000)
	_refresh_live_economy_uis()
	_show_toast("+1,000 INK SHARDS!")


func _act_grant_gold() -> void:
	var scene := get_tree().current_scene
	if is_instance_valid(scene) and scene.has_method("add_run_gold"):
		scene.call("add_run_gold", 1000)
	_refresh_live_economy_uis()
	_show_toast("+1,000 RUN GOLD!")


func _act_reset_shards() -> void:
	infinite_shards = false
	_chk_inf_shards.button_pressed = false
	var sv := get_node_or_null("/root/SaveManager")
	if sv != null and sv.has_method("set_shards_dev"):
		sv.call("set_shards_dev", 0)
	_refresh_live_economy_uis()
	_show_toast("SHARDS SET TO 0")


func _act_grant_currency() -> void:
	var sv := get_node_or_null("/root/SaveManager")
	if sv != null and sv.has_method("add_shards"):
		sv.call("add_shards", 500)
	var scene := get_tree().current_scene
	if is_instance_valid(scene) and scene.has_method("add_run_gold"):
		scene.call("add_run_gold", 500)
	_refresh_live_economy_uis()
	_show_toast("+500 SHARDS & +500 GOLD!")


func _act_open_armory_shop() -> void:
	var scene := get_tree().current_scene
	if not is_instance_valid(scene):
		return
	close_menu(false)
	var existing_shop := scene.get_node_or_null("ShopOverlay")
	if is_instance_valid(existing_shop) and existing_shop.has_method("open_shop"):
		existing_shop.call("open_shop")
		return
	var shop := SHOP_OVERLAY_SCRIPT.new() as CanvasLayer
	shop.name = "DevShopOverlay"
	shop.layer = 115
	shop.process_mode = Node.PROCESS_MODE_ALWAYS
	scene.add_child(shop)
	var prev_paused := get_tree().paused
	get_tree().paused = true
	shop.connect("shop_closed", func() -> void:
		get_tree().paused = prev_paused
		var p := _get_player()
		if is_instance_valid(p):
			if p.has_method("_apply_hero_and_run_perks"):
				p.call("_apply_hero_and_run_perks")
			if p.has_method("refresh_unlocked_weapons"):
				p.call("refresh_unlocked_weapons")
		_refresh_live_economy_uis()
		if is_instance_valid(shop):
			shop.queue_free()
	)
	shop.call("open_shop")


func _act_grant_all_perks() -> void:
	var sm := get_node_or_null("/root/SceneManager")
	if sm != null and sm.has_method("add_run_perk"):
		for perk in PERK_CATALOG.PERKS:
			sm.call("add_run_perk", String(perk["id"]))
	var p := _get_player()
	if is_instance_valid(p):
		if p.has_method("_apply_hero_and_run_perks"):
			p.call("_apply_hero_and_run_perks")
		if p.has_method("refresh_unlocked_weapons"):
			p.call("refresh_unlocked_weapons")
		var mhp := int(p.get("max_health"))
		p.set("current_health", mhp)
		p.emit_signal("health_changed", mhp, mhp)
	var scene := get_tree().current_scene
	if is_instance_valid(scene) and scene.has_method("_refresh_hero_perks_hud"):
		scene.call("_refresh_hero_perks_hud")
	_refresh_live_economy_uis()
	_show_toast("ALL 8 PERKS ACTIVATED!")


func _act_open_perk_draft() -> void:
	var scene := get_tree().current_scene
	var sm := get_node_or_null("/root/SceneManager")
	if not is_instance_valid(scene) or sm == null:
		return
	close_menu(false)
	var draft := PERK_DRAFT_SCRIPT.new()
	scene.add_child(draft)
	draft.call("show_choices", sm.call("get_run_perks") if sm.has_method("get_run_perks") else [])
	draft.connect("perk_selected", func(perk_id: String) -> void:
		if sm.has_method("add_run_perk"):
			sm.call("add_run_perk", perk_id)
		var p := _get_player()
		if is_instance_valid(p):
			if p.has_method("_apply_hero_and_run_perks"):
				p.call("_apply_hero_and_run_perks")
			if p.has_method("refresh_unlocked_weapons"):
				p.call("refresh_unlocked_weapons")
		if is_instance_valid(scene) and scene.has_method("_refresh_hero_perks_hud"):
			scene.call("_refresh_hero_perks_hud")
		_refresh_live_economy_uis()
		_show_toast("PERK EQUIPPED: " + perk_id.to_upper())
	)


func _act_spawn_enemy(enemy_scene: PackedScene) -> void:
	var p := _get_player()
	var scene := get_tree().current_scene
	if not is_instance_valid(p) or scene == null or enemy_scene == null:
		return
	var enemy := enemy_scene.instantiate() as Node2D
	if enemy == null:
		return
	enemy.scale = Vector2(0.5, 0.5)
	enemy.set("patrol_enabled", false)
	var offset := Vector2(randf_range(-120.0, 120.0), randf_range(-120.0, 120.0))
	if offset.length() < 65.0:
		offset = Vector2(100.0, 0.0)
	enemy.position = p.global_position + offset
	var container := scene.get_node_or_null("NPC")
	if container != null:
		container.add_child(enemy)
	else:
		scene.add_child(enemy)
	if scene.has_method("_register_enemy") and bool(scene.call("_register_enemy", enemy)):
		scene.set("_alive_enemies", int(scene.get("_alive_enemies")) + 1)
		scene.call("_update_wave_hud")
	_show_toast("SPAWNED " + enemy.name.to_upper())


func _act_spawn_barrel() -> void:
	var p := _get_player()
	var scene := get_tree().current_scene
	if not is_instance_valid(p) or scene == null:
		return
	var barrel := EXPLOSIVE_BARREL_SCENE.instantiate() as Node2D
	if barrel != null:
		barrel.global_position = p.global_position + Vector2(randf_range(-80.0, 80.0), randf_range(-80.0, 80.0))
		if barrel.global_position.distance_to(p.global_position) < 48.0:
			barrel.global_position = p.global_position + Vector2(72.0, 0.0)
		scene.add_child(barrel)
		_show_toast("SPAWNED EXPLOSIVE BARREL")


func _act_spawn_chest() -> void:
	var p := _get_player()
	var scene := get_tree().current_scene
	if not is_instance_valid(p) or scene == null:
		return
	var chest := TREASURE_CHEST_SCRIPT.new() as Node2D
	if chest != null:
		chest.global_position = p.global_position + Vector2(90.0, 0.0)
		scene.add_child(chest)
		_show_toast("SPAWNED TREASURE CHEST")


func _act_spawn_boss() -> void:
	var p := _get_player()
	var scene := get_tree().current_scene
	if not is_instance_valid(p) or scene == null:
		return
	var boss := BOSS_WARLORD_SCRIPT.new() as Node2D
	if boss != null:
		boss.global_position = p.global_position + Vector2(180.0, 0.0)
		var container := scene.get_node_or_null("NPC")
		if container != null:
			container.add_child(boss)
		else:
			scene.add_child(boss)
		if scene.has_method("_register_enemy") and bool(scene.call("_register_enemy", boss)):
			scene.set("_alive_enemies", int(scene.get("_alive_enemies")) + 1)
			scene.call("_update_wave_hud")
		_show_toast("SPAWNED THE INK WARLORD!")


func _act_spawn_heals() -> void:
	var p := _get_player()
	var scene := get_tree().current_scene
	if not is_instance_valid(p) or scene == null:
		return
	for i in range(3):
		var orb := HEALTH_PICKUP_SCENE.instantiate() as Node2D
		if orb != null:
			var ang := TAU * float(i) / 3.0
			orb.global_position = p.global_position + Vector2.RIGHT.rotated(ang) * 56.0
			scene.add_child(orb)
	_show_toast("SPAWNED +3 HEAL ORBS")


func _act_weaken_enemies() -> void:
	var count := 0
	for en in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(en) and not en.is_queued_for_deletion() and en.get("is_dead") != true:
			en.set("current_health", 1)
			count += 1
	_show_toast("WEAKENED %d ENEMIES TO 1 HP" % count)


func _act_kill_all_enemies() -> void:
	var count := 0
	for en in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(en) and not en.is_queued_for_deletion() and en.get("is_dead") != true:
			if en.has_method("_die"):
				en.call("_die")
			elif en.has_method("take_damage"):
				en.call("take_damage", 999999, _get_player())
			count += 1
	_show_toast("CLEARED %d ENEMIES" % count)


func _act_skip_wave() -> void:
	_act_kill_all_enemies()


func _act_unlock_exit() -> void:
	var scene := get_tree().current_scene
	if scene != null and scene.has_method("_unlock_floor_exit"):
		close_menu(true)
		scene.call("_unlock_floor_exit")


func _act_force_victory() -> void:
	var scene := get_tree().current_scene
	if scene != null and scene.has_method("_show_end_screen"):
		close_menu(true)
		scene.set("_floors_cleared", 3)
		scene.call("_show_end_screen", true)


func _act_warp(target_path: String) -> void:
	close_menu(true)
	var sm := get_node_or_null("/root/SceneManager")
	if sm != null and sm.has_method("change_scene"):
		sm.call("change_scene", target_path)
