extends CanvasLayer

signal resumed
signal restart_requested
signal menu_requested

@onready var music_slider: HSlider = $Backdrop/Panel/VBox/MusicRow/MusicSlider
@onready var sfx_slider: HSlider = $Backdrop/Panel/VBox/SfxRow/SfxSlider
@onready var resume_button: Button = $Backdrop/Panel/VBox/ResumeButton
@onready var restart_button: Button = $Backdrop/Panel/VBox/RestartButton
@onready var menu_button: Button = $Backdrop/Panel/VBox/MenuButton


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS

	if AudioManager.music_player != null:
		music_slider.value = clampf(db_to_linear(AudioManager.music_player.volume_db), 0.0, 1.0)
	if AudioManager.sword_slash_player != null:
		sfx_slider.value = clampf(db_to_linear(AudioManager.sword_slash_player.volume_db), 0.0, 1.0)

	music_slider.value_changed.connect(_on_music_volume_changed)
	sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	resume_button.pressed.connect(_on_resume_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	menu_button.pressed.connect(_on_menu_pressed)
	_setup_dev_button()


func _setup_dev_button() -> void:
	var panel := get_node_or_null("Backdrop/Panel") as Control
	var vbox := get_node_or_null("Backdrop/Panel/VBox") as VBoxContainer
	if panel == null or vbox == null:
		return
	panel.offset_top = -222.0
	panel.offset_bottom = 222.0
	vbox.add_theme_constant_override("separation", 12)
	var dev_btn := Button.new()
	dev_btn.name = "DevModButton"
	dev_btn.text = "DEV MOD MENU"
	dev_btn.custom_minimum_size = Vector2(0.0, 36.0)
	dev_btn.focus_mode = Control.FOCUS_NONE
	dev_btn.add_theme_font_size_override("font_size", 14)
	dev_btn.add_theme_color_override("font_color", Color(0.15, 0.15, 0.15, 1))
	var btn_style := preload("res://resources/button_style.tres")
	dev_btn.add_theme_stylebox_override("normal", btn_style)
	dev_btn.add_theme_stylebox_override("pressed", btn_style)
	dev_btn.add_theme_stylebox_override("hover", btn_style)
	dev_btn.add_theme_stylebox_override("focus", btn_style)
	dev_btn.pressed.connect(func() -> void:
		AudioManager.play_button_click()
		var mm := get_node_or_null("/root/ModMenu")
		if mm != null and mm.has_method("open_code_or_menu"):
			mm.call("open_code_or_menu")
	)
	vbox.add_child(dev_btn)


func open_menu(pause_tree: bool = true) -> void:
	visible = true
	if pause_tree:
		get_tree().paused = true
	resume_button.grab_focus()


func close_menu() -> void:
	visible = false
	get_tree().paused = false


func _on_music_volume_changed(value: float) -> void:
	AudioManager.set_music_volume(value)


func _on_sfx_volume_changed(value: float) -> void:
	AudioManager.set_footsteps_volume(value)
	AudioManager.set_sword_slash_volume(value)
	AudioManager.set_shield_slide_volume(value)
	AudioManager.set_shield_impact_volume(value)
	AudioManager.set_button_click_volume(value)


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
