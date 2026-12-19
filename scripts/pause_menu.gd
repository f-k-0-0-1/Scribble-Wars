extends CanvasLayer

const UI_THEME := preload("res://scripts/ui_theme.gd")

signal resumed
signal restart_requested
signal menu_requested

@onready var music_slider: HSlider = $Backdrop/Panel/VBox/MusicRow/MusicSlider
@onready var sfx_slider: HSlider = $Backdrop/Panel/VBox/SfxRow/SfxSlider
@onready var resume_button: Button = $Backdrop/Panel/VBox/ResumeButton
@onready var restart_button: Button = $Backdrop/Panel/VBox/RestartButton
@onready var menu_button: Button = $Backdrop/Panel/VBox/MenuButton

var _haptics_button: Button = null
var _comfort_btn: Button = null
var _main_vbox: VBoxContainer = null
var _settings_scroll: ScrollContainer = null
var _sld_touch_scale: HSlider = null
var _lbl_touch_scale: Label = null
var _sld_touch_opacity: HSlider = null
var _lbl_touch_opacity: Label = null
var _sld_shake: HSlider = null
var _lbl_shake: Label = null
var _btn_dmg_nums: Button = null
var _btn_auto_aim: Button = null
var _btn_comfort_haptics: Button = null
var _btn_haptic_intensity: Button = null
var _btn_reset_hints: Button = null


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS

	var sv := get_node_or_null("/root/SaveManager")
	if sv != null:
		music_slider.value = clampf(float(sv.get("music_volume")), 0.0, 1.0)
		sfx_slider.value = clampf(float(sv.get("sfx_volume")), 0.0, 1.0)
	else:
		if AudioManager.music_player != null:
			music_slider.value = clampf(db_to_linear(AudioManager.music_player.volume_db), 0.0, 1.0)
		if AudioManager.sword_slash_player != null:
			sfx_slider.value = clampf(db_to_linear(AudioManager.sword_slash_player.volume_db), 0.0, 1.0)

	music_slider.value_changed.connect(_on_music_volume_changed)
	sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	resume_button.pressed.connect(_on_resume_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	menu_button.pressed.connect(_on_menu_pressed)
	_setup_extra_buttons()
	_apply_ui_polish()


func _setup_extra_buttons() -> void:
	var panel := get_node_or_null("Backdrop/Panel") as Control
	var vbox := get_node_or_null("Backdrop/Panel/VBox") as VBoxContainer
	if panel == null or vbox == null:
		return
	_main_vbox = vbox
	panel.offset_left = -225.0
	panel.offset_right = 225.0
	panel.offset_top = -256.0
	panel.offset_bottom = 256.0
	if "custom_maximum_size" in vbox:
		vbox.set("custom_maximum_size", Vector2(380.0, 476.0))
	vbox.add_theme_constant_override("separation", 9)

	_comfort_btn = Button.new()
	_comfort_btn.name = "ComfortSettingsButton"
	_comfort_btn.text = "COMFORT & TOUCH"
	_comfort_btn.custom_minimum_size = Vector2(0.0, 36.0)
	_comfort_btn.focus_mode = Control.FOCUS_NONE
	_comfort_btn.pressed.connect(_open_comfort_settings)
	vbox.add_child(_comfort_btn)
	vbox.move_child(_comfort_btn, mini(4, vbox.get_child_count() - 1))

	_haptics_button = Button.new()
	_haptics_button.name = "HapticsButton"
	_haptics_button.custom_minimum_size = Vector2(0.0, 34.0)
	_haptics_button.focus_mode = Control.FOCUS_NONE
	_haptics_button.pressed.connect(_on_haptics_toggled)
	vbox.add_child(_haptics_button)
	_refresh_haptics_label()

	var dev_btn := Button.new()
	dev_btn.name = "DevModButton"
	dev_btn.text = "DEV MOD MENU"
	dev_btn.custom_minimum_size = Vector2(0.0, 34.0)
	dev_btn.focus_mode = Control.FOCUS_NONE
	dev_btn.pressed.connect(func() -> void:
		AudioManager.play_button_click()
		var mm := get_node_or_null("/root/ModMenu")
		if mm != null and mm.has_method("open_code_or_menu"):
			mm.call("open_code_or_menu")
	)
	vbox.add_child(dev_btn)
	_build_comfort_settings_view(panel)


func _build_comfort_settings_view(panel: Control) -> void:
	_settings_scroll = ScrollContainer.new()
	_settings_scroll.name = "ComfortSettingsScroll"
	UI_THEME.configure_touch_scroll(_settings_scroll, 20)
	_settings_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_settings_scroll.custom_minimum_size = Vector2(380.0, 440.0)
	_settings_scroll.visible = false
	panel.add_child(_settings_scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	_settings_scroll.add_child(margin)

	var svb := VBoxContainer.new()
	svb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svb.add_theme_constant_override("separation", 12)
	margin.add_child(svb)

	var hdr := Label.new()
	hdr.text = "COMFORT & TOUCH"
	hdr.custom_minimum_size = Vector2(0.0, 30.0)
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UI_THEME.style_label(hdr, 20, UI_THEME.COL_INK_DARK)
	svb.add_child(hdr)

	var ts := _add_comfort_slider(svb, "TOUCH SCALE: 100%", 0.70, 1.40, 0.05, func(val: float) -> void:
		var sv := get_node_or_null("/root/SaveManager")
		if sv != null and sv.has_method("set_touch_scale"):
			sv.call("set_touch_scale", val)
		_lbl_touch_scale.text = "TOUCH SCALE: %d%%" % roundi(val * 100.0)
		_apply_touch_live()
	)
	_sld_touch_scale = ts["slider"]
	_lbl_touch_scale = ts["label"]

	var to := _add_comfort_slider(svb, "TOUCH OPACITY: 85%", 0.35, 1.0, 0.05, func(val: float) -> void:
		var sv := get_node_or_null("/root/SaveManager")
		if sv != null and sv.has_method("set_touch_opacity"):
			sv.call("set_touch_opacity", val)
		_lbl_touch_opacity.text = "TOUCH OPACITY: %d%%" % roundi(val * 100.0)
		_apply_touch_live()
	)
	_sld_touch_opacity = to["slider"]
	_lbl_touch_opacity = to["label"]

	var sh := _add_comfort_slider(svb, "SCREEN SHAKE: 100%", 0.0, 1.0, 0.05, func(val: float) -> void:
		var sv := get_node_or_null("/root/SaveManager")
		if sv != null and sv.has_method("set_screen_shake_scale"):
			sv.call("set_screen_shake_scale", val)
		_lbl_shake.text = "SCREEN SHAKE: %d%%" % roundi(val * 100.0)
	)
	_sld_shake = sh["slider"]
	_lbl_shake = sh["label"]

	_btn_dmg_nums = Button.new()
	_btn_dmg_nums.custom_minimum_size = Vector2(0.0, 36.0)
	_btn_dmg_nums.focus_mode = Control.FOCUS_NONE
	_btn_dmg_nums.pressed.connect(_on_toggle_dmg_numbers)
	UI_THEME.style_button(_btn_dmg_nums, UI_THEME.COL_PARCHMENT_CARD, UI_THEME.COL_GOLD, Color(0.84, 0.68, 0.24, 1.0), UI_THEME.COL_INK_DARK, 13)
	svb.add_child(_btn_dmg_nums)

	_btn_auto_aim = Button.new()
	_btn_auto_aim.custom_minimum_size = Vector2(0.0, 36.0)
	_btn_auto_aim.focus_mode = Control.FOCUS_NONE
	_btn_auto_aim.pressed.connect(_on_toggle_auto_aim)
	UI_THEME.style_button(_btn_auto_aim, UI_THEME.COL_PARCHMENT_CARD, UI_THEME.COL_GOLD, Color(0.84, 0.68, 0.24, 1.0), UI_THEME.COL_INK_DARK, 13)
	svb.add_child(_btn_auto_aim)

	_btn_comfort_haptics = Button.new()
	_btn_comfort_haptics.name = "ComfortHapticsButton"
	_btn_comfort_haptics.custom_minimum_size = Vector2(0.0, 36.0)
	_btn_comfort_haptics.focus_mode = Control.FOCUS_NONE
	_btn_comfort_haptics.pressed.connect(_on_haptics_toggled)
	UI_THEME.style_button(_btn_comfort_haptics, UI_THEME.COL_PARCHMENT_CARD, UI_THEME.COL_GOLD, Color(0.84, 0.68, 0.24, 1.0), UI_THEME.COL_INK_DARK, 13)
	svb.add_child(_btn_comfort_haptics)

	_btn_haptic_intensity = Button.new()
	_btn_haptic_intensity.name = "HapticIntensityButton"
	_btn_haptic_intensity.custom_minimum_size = Vector2(0.0, 36.0)
	_btn_haptic_intensity.focus_mode = Control.FOCUS_NONE
	_btn_haptic_intensity.pressed.connect(_on_cycle_haptic_intensity)
	UI_THEME.style_button(_btn_haptic_intensity, UI_THEME.COL_PARCHMENT_CARD, UI_THEME.COL_GOLD, Color(0.84, 0.68, 0.24, 1.0), UI_THEME.COL_INK_DARK, 13)
	svb.add_child(_btn_haptic_intensity)

	_btn_reset_hints = Button.new()
	_btn_reset_hints.text = "RESET TUTORIAL HINTS"
	_btn_reset_hints.custom_minimum_size = Vector2(0.0, 36.0)
	_btn_reset_hints.focus_mode = Control.FOCUS_NONE
	_btn_reset_hints.pressed.connect(_on_reset_hints_pressed)
	UI_THEME.style_button(_btn_reset_hints, UI_THEME.COL_SLATE_CARD, Color(0.24, 0.28, 0.38, 1.0), Color(0.14, 0.16, 0.24, 1.0), UI_THEME.COL_CYAN, 13, UI_THEME.COL_CYAN)
	svb.add_child(_btn_reset_hints)

	var cust_btn := Button.new()
	cust_btn.name = "CustomizeHudButton"
	cust_btn.text = "CUSTOMIZE HUD LAYOUT"
	cust_btn.custom_minimum_size = Vector2(0.0, 40.0)
	cust_btn.focus_mode = Control.FOCUS_NONE
	UI_THEME.style_primary_button(cust_btn, 13)
	cust_btn.pressed.connect(_open_hud_customizer)
	svb.add_child(cust_btn)

	var back_btn := Button.new()
	back_btn.text = "< BACK"
	back_btn.custom_minimum_size = Vector2(0.0, 48.0)
	back_btn.focus_mode = Control.FOCUS_NONE
	back_btn.pressed.connect(_close_comfort_settings)
	UI_THEME.style_button(back_btn, UI_THEME.COL_EMERALD, Color(0.28, 0.80, 0.56, 1.0), Color(0.14, 0.58, 0.38, 1.0), Color.WHITE, 14)
	svb.add_child(back_btn)
	UI_THEME.apply_touch_scroll_filters(_settings_scroll)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible:
		get_viewport().set_input_as_handled()
		if is_instance_valid(_settings_scroll) and _settings_scroll.visible:
			_close_comfort_settings()
		else:
			close_menu()


func _open_hud_customizer() -> void:
	var ps := load("res://scenes/hud_customizer_overlay.tscn") as PackedScene
	if ps == null:
		return
	var overlay := ps.instantiate() as CanvasLayer
	if overlay == null:
		return
	visible = false
	get_tree().current_scene.add_child(overlay)
	overlay.connect("closed", func(_saved: bool) -> void:
		if is_instance_valid(self):
			visible = true
			get_tree().paused = true
	)


func _add_comfort_slider(parent: Control, label_text: String, min_v: float, max_v: float, step_v: float, on_change: Callable) -> Dictionary:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	parent.add_child(vb)
	var lbl := Label.new()
	lbl.text = label_text
	UI_THEME.style_label(lbl, 12, UI_THEME.COL_INK_DARK)
	vb.add_child(lbl)
	var sld := HSlider.new()
	sld.custom_minimum_size = Vector2(0.0, 48.0)
	sld.min_value = min_v
	sld.max_value = max_v
	sld.step = step_v
	sld.value_changed.connect(on_change)
	vb.add_child(sld)
	return {"slider": sld, "label": lbl}


func _open_comfort_settings() -> void:
	AudioManager.play_button_click()
	_sync_comfort_controls()
	if is_instance_valid(_main_vbox):
		_main_vbox.visible = false
	if is_instance_valid(_settings_scroll):
		_settings_scroll.visible = true


func _close_comfort_settings() -> void:
	AudioManager.play_button_click()
	if is_instance_valid(_settings_scroll):
		_settings_scroll.visible = false
	if is_instance_valid(_main_vbox):
		_main_vbox.visible = true


func _sync_comfort_controls() -> void:
	var sv := get_node_or_null("/root/SaveManager")
	var sc := float(sv.get("touch_scale")) if sv != null and sv.get("touch_scale") != null else 1.0
	var op := float(sv.get("touch_opacity")) if sv != null and sv.get("touch_opacity") != null else 0.85
	var shk := float(sv.get("screen_shake_scale")) if sv != null and sv.get("screen_shake_scale") != null else 1.0
	var dmg_on := bool(sv.get("damage_numbers_enabled")) if sv != null and sv.get("damage_numbers_enabled") != null else true
	var aim_on := bool(sv.get("auto_aim_enabled")) if sv != null and sv.get("auto_aim_enabled") != null else true

	if is_instance_valid(_sld_touch_scale):
		_sld_touch_scale.set_value_no_signal(sc)
	if is_instance_valid(_lbl_touch_scale):
		_lbl_touch_scale.text = "TOUCH SCALE: %d%%" % roundi(sc * 100.0)
	if is_instance_valid(_sld_touch_opacity):
		_sld_touch_opacity.set_value_no_signal(op)
	if is_instance_valid(_lbl_touch_opacity):
		_lbl_touch_opacity.text = "TOUCH OPACITY: %d%%" % roundi(op * 100.0)
	if is_instance_valid(_sld_shake):
		_sld_shake.set_value_no_signal(shk)
	if is_instance_valid(_lbl_shake):
		_lbl_shake.text = "SCREEN SHAKE: %d%%" % roundi(shk * 100.0)
	if is_instance_valid(_btn_dmg_nums):
		_btn_dmg_nums.text = "DAMAGE NUMBERS: ON" if dmg_on else "DAMAGE NUMBERS: OFF"
	if is_instance_valid(_btn_auto_aim):
		_btn_auto_aim.text = "AUTO-AIM LOCK: ON" if aim_on else "AUTO-AIM LOCK: OFF"
	var hap_on := bool(sv.get("haptics_enabled")) if sv != null and sv.get("haptics_enabled") != null else true
	if is_instance_valid(_btn_comfort_haptics):
		_btn_comfort_haptics.text = "HAPTIC FEEDBACK: ON" if hap_on else "HAPTIC FEEDBACK: OFF"
	var hap_int := float(sv.get("haptics_intensity")) if sv != null and sv.get("haptics_intensity") != null else 0.8
	if is_instance_valid(_btn_haptic_intensity):
		var tier_txt := "HIGH" if hap_int >= 0.92 else ("LOW" if hap_int <= 0.62 else "MEDIUM")
		_btn_haptic_intensity.text = "HAPTIC INTENSITY: %s" % tier_txt
		_btn_haptic_intensity.disabled = not hap_on
	if is_instance_valid(_btn_reset_hints):
		_btn_reset_hints.text = "RESET TUTORIAL HINTS"


func _apply_touch_live() -> void:
	var sv := get_node_or_null("/root/SaveManager")
	if sv == null:
		return
	var sc := float(sv.get("touch_scale"))
	var op := float(sv.get("touch_opacity"))
	var js := get_tree().get_first_node_in_group("joystick")
	if is_instance_valid(js) and js.has_method("apply_touch_settings"):
		js.call("apply_touch_settings", sc, op)


func _on_toggle_dmg_numbers() -> void:
	AudioManager.play_button_click()
	var sv := get_node_or_null("/root/SaveManager")
	var next := not (bool(sv.get("damage_numbers_enabled")) if sv != null else true)
	if sv != null and sv.has_method("set_damage_numbers_enabled"):
		sv.call("set_damage_numbers_enabled", next)
	_sync_comfort_controls()


func _on_toggle_auto_aim() -> void:
	AudioManager.play_button_click()
	var sv := get_node_or_null("/root/SaveManager")
	var next := not (bool(sv.get("auto_aim_enabled")) if sv != null else true)
	if sv != null and sv.has_method("set_auto_aim_enabled"):
		sv.call("set_auto_aim_enabled", next)
	var player := get_tree().get_first_node_in_group("player")
	if is_instance_valid(player):
		player.set("aim_lock_enabled", next)
	_sync_comfort_controls()


func _on_cycle_haptic_intensity() -> void:
	var sv := get_node_or_null("/root/SaveManager")
	var cur := float(sv.get("haptics_intensity")) if sv != null and sv.get("haptics_intensity") != null else 0.8
	var next := 0.8
	if cur <= 0.62:
		next = 0.8
	elif cur < 0.92:
		next = 1.0
	else:
		next = 0.5
	if sv != null and sv.has_method("set_haptics_intensity"):
		sv.call("set_haptics_intensity", next)
	AudioManager.play_ui_sfx("ui_click")
	AudioManager.play_haptic(26, true)
	_sync_comfort_controls()


func _on_reset_hints_pressed() -> void:
	AudioManager.play_button_click()
	var sv := get_node_or_null("/root/SaveManager")
	if sv != null and sv.has_method("reset_hints"):
		sv.call("reset_hints")
	var scene := get_tree().current_scene
	if is_instance_valid(scene) and scene.has_method("restart_onboarding_hints"):
		scene.call("restart_onboarding_hints")
	if is_instance_valid(_btn_reset_hints):
		_btn_reset_hints.text = "HINTS RESET!"


func _apply_ui_polish() -> void:
	var backdrop := get_node_or_null("Backdrop") as ColorRect
	if backdrop != null:
		backdrop.color = Color(0.05, 0.07, 0.11, 0.65)
	var panel := get_node_or_null("Backdrop/Panel") as PanelContainer
	if panel != null:
		panel.add_theme_stylebox_override("panel", UI_THEME.make_index_card_style(UI_THEME.INK_PRIMARY))

	var title := get_node_or_null("Backdrop/Panel/VBox/Title") as Label
	if title != null:
		UI_THEME.style_label(title, 26, UI_THEME.COL_INK_DARK, Color(1, 1, 1, 0.7), 2)
		title.text = "GAME PAUSED"

	for lbl_path in ["Backdrop/Panel/VBox/MusicRow/Label", "Backdrop/Panel/VBox/SfxRow/Label"]:
		var lbl := get_node_or_null(lbl_path) as Label
		if lbl != null:
			UI_THEME.style_label(lbl, 14, UI_THEME.COL_INK_DARK)

	if is_instance_valid(resume_button):
		resume_button.custom_minimum_size = Vector2(0.0, 46.0)
		UI_THEME.style_button(
			resume_button,
			UI_THEME.COL_EMERALD,
			Color(0.28, 0.80, 0.56, 1.0),
			Color(0.14, 0.58, 0.38, 1.0),
			Color.WHITE,
			16,
			UI_THEME.COL_INK_DARK
		)
	if is_instance_valid(restart_button):
		restart_button.custom_minimum_size = Vector2(0.0, 42.0)
		UI_THEME.style_button(
			restart_button,
			UI_THEME.COL_PARCHMENT_CARD,
			UI_THEME.COL_GOLD,
			Color(0.84, 0.68, 0.24, 1.0),
			UI_THEME.COL_INK_DARK,
			15,
			UI_THEME.COL_INK_DARK
		)
	if is_instance_valid(menu_button):
		menu_button.custom_minimum_size = Vector2(0.0, 42.0)
		UI_THEME.style_button(
			menu_button,
			UI_THEME.COL_PARCHMENT_CARD,
			Color(0.86, 0.48, 0.48, 1.0),
			Color(0.75, 0.32, 0.32, 1.0),
			UI_THEME.COL_INK_DARK,
			15,
			UI_THEME.COL_INK_DARK
		)
	if is_instance_valid(_comfort_btn):
		UI_THEME.style_button(
			_comfort_btn,
			UI_THEME.COL_CYAN,
			Color(0.55, 0.96, 1.0, 1.0),
			Color(0.24, 0.72, 0.85, 1.0),
			UI_THEME.COL_INK_DARK,
			13,
			UI_THEME.COL_INK_DARK
		)
	if is_instance_valid(_haptics_button):
		UI_THEME.style_button(
			_haptics_button,
			UI_THEME.COL_PARCHMENT_CARD,
			Color(0.86, 0.84, 0.78, 1.0),
			Color(0.78, 0.74, 0.66, 1.0),
			UI_THEME.COL_INK_DARK,
			13,
			UI_THEME.COL_INK_DARK
		)
	var dev_btn := get_node_or_null("Backdrop/Panel/VBox/DevModButton") as Button
	if dev_btn != null:
		UI_THEME.style_button(
			dev_btn,
			UI_THEME.COL_SLATE_CARD,
			Color(0.24, 0.28, 0.38, 1.0),
			Color(0.14, 0.16, 0.24, 1.0),
			UI_THEME.COL_GOLD,
			13,
			UI_THEME.COL_GOLD
		)


func _on_haptics_toggled() -> void:
	var sv := get_node_or_null("/root/SaveManager")
	var current := bool(sv.get("haptics_enabled")) if sv != null else true
	var next_val := not current
	if sv != null and sv.has_method("set_haptics_enabled"):
		sv.call("set_haptics_enabled", next_val)
	var player := get_tree().get_first_node_in_group("player")
	if is_instance_valid(player):
		player.set("hit_haptic_enabled", next_val)
	AudioManager.play_ui_sfx("ui_toggle_on" if next_val else "ui_toggle_off")
	if next_val:
		AudioManager.play_haptic(26, true)
	_refresh_haptics_label()
	_sync_comfort_controls()


func _refresh_haptics_label() -> void:
	if not is_instance_valid(_haptics_button):
		return
	var sv := get_node_or_null("/root/SaveManager")
	var enabled := bool(sv.get("haptics_enabled")) if sv != null else true
	_haptics_button.text = "VIBRATION: ON" if enabled else "VIBRATION: OFF"


func open_menu(pause_tree: bool = true) -> void:
	visible = true
	if pause_tree:
		get_tree().paused = true
	var js := get_tree().get_first_node_in_group("joystick")
	if is_instance_valid(js) and js.has_method("reset_touch_state"):
		js.call("reset_touch_state")
	if is_instance_valid(_settings_scroll):
		_settings_scroll.visible = false
	if is_instance_valid(_main_vbox):
		_main_vbox.visible = true
	var panel := get_node_or_null("Backdrop/Panel") as Control
	if panel != null:
		UI_THEME.pop_in(panel, 0.16)
	resume_button.grab_focus()


func close_menu() -> void:
	visible = false
	get_tree().paused = false


func _on_music_volume_changed(value: float) -> void:
	AudioManager.set_music_volume(value)
	var sv := get_node_or_null("/root/SaveManager")
	if sv != null and sv.has_method("set_music_volume"):
		sv.call("set_music_volume", value)


func _on_sfx_volume_changed(value: float) -> void:
	AudioManager.set_footsteps_volume(value)
	AudioManager.set_sword_slash_volume(value)
	AudioManager.set_shield_slide_volume(value)
	AudioManager.set_shield_impact_volume(value)
	AudioManager.set_button_click_volume(value)
	var sv := get_node_or_null("/root/SaveManager")
	if sv != null and sv.has_method("set_sfx_volume"):
		sv.call("set_sfx_volume", value)


func _on_resume_pressed() -> void:
	AudioManager.play_button_click()
	close_menu()
	resumed.emit()


func _on_restart_pressed() -> void:
	AudioManager.play_button_click()
	close_menu()
	restart_requested.emit()


func _on_menu_pressed() -> void:
	AudioManager.play_button_click()
	close_menu()
	menu_requested.emit()
