extends Control

@onready var offline_button: Button = $VBoxContainer/Button
@onready var online_button: Button = $VBoxContainer/OnlineButton
@onready var quit_button: Button = $VBoxContainer/Button2


func _ready() -> void:
	offline_button.text = "OFFLINE PLAY"
	online_button.text = "ONLINE MULTIPLAYER"
	quit_button.text = "QUIT"

	offline_button.pressed.connect(_on_offline_pressed)
	online_button.pressed.connect(_on_online_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	offline_button.grab_focus()
	_setup_dev_button()


func _setup_dev_button() -> void:
	var dev_btn := Button.new()
	dev_btn.name = "DevModButton"
	dev_btn.text = "DEV CODE"
	dev_btn.focus_mode = Control.FOCUS_NONE
	dev_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	dev_btn.offset_left = -126.0
	dev_btn.offset_top = -54.0
	dev_btn.offset_right = -20.0
	dev_btn.offset_bottom = -18.0
	dev_btn.pressed.connect(func() -> void:
		AudioManager.play_button_click()
		var mm := get_node_or_null("/root/ModMenu")
		if mm != null and mm.has_method("open_code_or_menu"):
			mm.call("open_code_or_menu")
	)
	add_child(dev_btn)


func _on_offline_pressed() -> void:
	_set_buttons_disabled(true)
	AudioManager.play_button_click()
	NetworkClient.disconnect_from_server()
	SceneManager.start_new_game()


func _on_online_pressed() -> void:
	_set_buttons_disabled(true)
	AudioManager.play_button_click()
	NetworkClient.disconnect_from_server()
	SceneManager.change_scene("res://scenes/server_list.tscn")


func _on_quit_pressed() -> void:
	AudioManager.play_button_click()
	get_tree().quit()


func _set_buttons_disabled(value: bool) -> void:
	offline_button.disabled = value
	online_button.disabled = value
	quit_button.disabled = value
