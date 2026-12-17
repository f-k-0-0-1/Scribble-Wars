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
