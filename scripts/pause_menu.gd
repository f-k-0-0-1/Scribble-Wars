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
	panel.offset_left = -225.0
	panel.offset_right = 225.0
	panel.offset_top = -246.0
	panel.offset_bottom = 246.0
	if "custom_maximum_size" in vbox:
		vbox.set("custom_maximum_size", Vector2(380.0, 456.0))
	vbox.add_theme_constant_override("separation", 10)

	_haptics_button = Button.new()
	_haptics_button.name = "HapticsButton"
	_haptics_button.custom_minimum_size = Vector2(0.0, 36.0)
	_haptics_button.focus_mode = Control.FOCUS_NONE
	_haptics_button.pressed.connect(_on_haptics_toggled)
	vbox.add_child(_haptics_button)
	_refresh_haptics_label()

	var dev_btn := Button.new()
	dev_btn.name = "DevModButton"
	dev_btn.text = "DEV MOD MENU"
	dev_btn.custom_minimum_size = Vector2(0.0, 36.0)
	dev_btn.focus_mode = Control.FOCUS_NONE
	dev_btn.pressed.connect(func() -> void:
		AudioManager.play_button_click()
		var mm := get_node_or_null("/root/ModMenu")
		if mm != null and mm.has_method("open_code_or_menu"):
			mm.call("open_code_or_menu")
	)
	vbox.add_child(dev_btn)


func _apply_ui_polish() -> void:
	var backdrop := get_node_or_null("Backdrop") as ColorRect
	if backdrop != null:
		backdrop.color = Color(0.05, 0.07, 0.11, 0.65)
	var panel := get_node_or_null("Backdrop/Panel") as PanelContainer
	if panel != null:
		panel.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(UI_THEME.COL_PARCHMENT, UI_THEME.COL_INK_DARK, 4, 16, 12))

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
	AudioManager.play_button_click()
	var sv := get_node_or_null("/root/SaveManager")
	var current := bool(sv.get("haptics_enabled")) if sv != null else true
	var next_val := not current
	if sv != null and sv.has_method("set_haptics_enabled"):
		sv.call("set_haptics_enabled", next_val)
	var player := get_tree().get_first_node_in_group("player")
	if is_instance_valid(player):
		player.set("hit_haptic_enabled", next_val)
	_refresh_haptics_label()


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
