extends Control

const UI_THEME := preload("res://scripts/ui_theme.gd")

const TEST_SERVER_NAME := "Scribble Wars Test Server"
const TEST_SERVER_IP := "147.185.221.218"
const TEST_SERVER_PORT := 29983

@onready var server_1: Button = $VBoxContainer/Button
@onready var server_2: Button = $VBoxContainer/Button3
@onready var server_3: Button = $VBoxContainer/Button2
@onready var back_button: Button = $VBoxContainer/BackButton
@onready var title_label: Label = $Label

var status_label: Label


func _ready() -> void:
	title_label.text = "BROWSE SERVERS"
	UI_THEME.style_label(title_label, 28, UI_THEME.COL_INK_DARK, Color(1, 1, 1, 0.85), 4)

	var vbox := get_node_or_null("VBoxContainer") as VBoxContainer
	if vbox != null:
		vbox.offset_left = -340.0
		vbox.offset_right = 340.0
		vbox.add_theme_constant_override("separation", 14)

	server_1.text = "%s  •  JOIN TEST SERVER" % TEST_SERVER_NAME
	server_2.text = "EU / NA RELAY SERVERS  •  COMING SOON"
	server_3.text = "ASIA RELAY SERVERS  •  COMING SOON"

	for btn in [server_1, server_2, server_3]:
		if is_instance_valid(btn):
			btn.custom_minimum_size = Vector2(0.0, 54.0)

	UI_THEME.style_button(
		server_1,
		UI_THEME.COL_GOLD,
		Color(1.0, 0.85, 0.38, 1.0),
		Color(0.84, 0.66, 0.16, 1.0),
		UI_THEME.COL_INK_DARK,
		18,
		UI_THEME.COL_INK_DARK
	)
	for soon_btn in [server_2, server_3]:
		UI_THEME.style_button(
			soon_btn,
			Color(0.78, 0.76, 0.71, 0.82),
			Color(0.78, 0.76, 0.71, 0.82),
			Color(0.78, 0.76, 0.71, 0.82),
			UI_THEME.COL_MUTED_TEXT,
			16,
			UI_THEME.COL_MUTED_TEXT
		)

	server_2.disabled = true
	server_3.disabled = true

	back_button.custom_minimum_size = Vector2(220.0, 48.0)
	UI_THEME.style_button(
		back_button,
		UI_THEME.COL_SLATE_CARD,
		Color(0.24, 0.28, 0.38, 1.0),
		Color(0.14, 0.16, 0.24, 1.0),
		UI_THEME.COL_PARCHMENT,
		16,
		UI_THEME.COL_GOLD
	)

	status_label = Label.new()
	status_label.name = "ConnectionStatus"
	status_label.text = "Select a server to connect."
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI_THEME.style_label(status_label, 14, UI_THEME.COL_INK_DARK)

	$VBoxContainer.add_child(status_label)
	$VBoxContainer.move_child(
		status_label,
		$VBoxContainer.get_child_count() - 2
	)

	if not server_1.pressed.is_connected(_on_test_server_pressed):
		server_1.pressed.connect(_on_test_server_pressed)

	if not back_button.pressed.is_connected(_on_back_button_pressed):
		back_button.pressed.connect(_on_back_button_pressed)

	if not NetworkClient.connection_established.is_connected(
		_on_connection_established
	):
		NetworkClient.connection_established.connect(
			_on_connection_established
		)

	if not NetworkClient.connection_failed.is_connected(
		_on_connection_failed
	):
		NetworkClient.connection_failed.connect(
			_on_connection_failed
	)


func _exit_tree() -> void:
	if NetworkClient.connection_established.is_connected(
		_on_connection_established
	):
		NetworkClient.connection_established.disconnect(
			_on_connection_established
		)

	if NetworkClient.connection_failed.is_connected(
		_on_connection_failed
	):
		NetworkClient.connection_failed.disconnect(
			_on_connection_failed
		)


func _on_test_server_pressed() -> void:
	# Prevent duplicate connection attempts.
	if (
		NetworkClient.connection_in_progress
		or NetworkClient.connected_to_server
	):
		return

	server_1.disabled = true
	status_label.text = "Connecting to %s..." % TEST_SERVER_NAME

	var error: Error = NetworkClient.connect_to_server(
		TEST_SERVER_IP,
		TEST_SERVER_PORT
	)

	if error != OK:
		status_label.text = "Could not connect. Error: %d" % error
		server_1.disabled = false


func _on_connection_established(player_id: int) -> void:
	status_label.text = "Connected! Joining dungeon..."

	print("Connected as player ", player_id)

	# Defer the scene transition until the current signal finishes.
	SceneManager.call_deferred("start_new_game")


func _on_connection_failed(reason: String) -> void:
	status_label.text = reason
	server_1.disabled = false

func _on_back_button_pressed() -> void:
	NetworkClient.disconnect_from_server()
	AudioManager.play_button_click()
	SceneManager.go_to_menu()
