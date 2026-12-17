extends CanvasLayer

signal retry_requested
signal menu_requested

@onready var title_label: Label = $Backdrop/Panel/VBox/Title
@onready var stats_label: Label = $Backdrop/Panel/VBox/StatsLabel
@onready var retry_button: Button = $Backdrop/Panel/VBox/RetryButton
@onready var menu_button: Button = $Backdrop/Panel/VBox/MenuButton


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	retry_button.pressed.connect(_on_retry_pressed)
	menu_button.pressed.connect(_on_menu_pressed)


func show_result(victory: bool, stats: Dictionary) -> void:
	visible = true
	get_tree().paused = true

	if victory:
		title_label.text = "DUNGEON CLEARED!"
		title_label.add_theme_color_override("font_color", Color(0.12, 0.58, 0.28, 1))
		retry_button.text = "PLAY AGAIN"
	else:
		title_label.text = "DEFEATED"
		title_label.add_theme_color_override("font_color", Color(0.75, 0.18, 0.18, 1))
		retry_button.text = "RETRY"

	var floors_cleared: int = int(stats.get("floors_cleared", 0))
	var total_floors: int = int(stats.get("total_floors", 1))
	var waves_cleared: int = int(stats.get("waves_cleared", 0))
	var total_waves: int = int(stats.get("total_waves", 0))
	var defeated: int = int(stats.get("enemies_defeated", 0))
	var damage_taken: int = int(stats.get("damage_taken", 0))
	var elapsed: float = float(stats.get("elapsed_seconds", 0.0))
	var mins: int = int(elapsed) / 60
	var secs: int = int(elapsed) % 60

	stats_label.text = (
		"Floors: %d / %d\n" % [floors_cleared, total_floors]
		+ "Waves: %d / %d\n" % [waves_cleared, total_waves]
		+ "Enemies Defeated: %d\n" % defeated
		+ "Damage Taken: %d\n" % damage_taken
		+ "Time: %02d:%02d" % [mins, secs]
	)
	retry_button.grab_focus()


func _on_retry_pressed() -> void:
	AudioManager.play_button_click()
	get_tree().paused = false
	visible = false
	retry_requested.emit()


func _on_menu_pressed() -> void:
	AudioManager.play_button_click()
	get_tree().paused = false
	visible = false
	menu_requested.emit()
