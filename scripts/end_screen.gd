extends CanvasLayer

const UI_THEME := preload("res://scripts/ui_theme.gd")

signal retry_requested
signal menu_requested

@onready var title_label: Label = $Backdrop/Panel/VBox/Title
@onready var stats_label: Label = $Backdrop/Panel/VBox/StatsLabel
@onready var retry_button: Button = $Backdrop/Panel/VBox/RetryButton
@onready var menu_button: Button = $Backdrop/Panel/VBox/MenuButton

const HUD_FONT: Font = preload("res://fonts/EightBitDragon-anqx.ttf")
var _rank_label: Label = null
var _rank_panel: PanelContainer = null


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	retry_button.pressed.connect(_on_retry_pressed)
	menu_button.pressed.connect(_on_menu_pressed)
	_setup_rank_badge()


func _setup_rank_badge() -> void:
	var backdrop := get_node_or_null("Backdrop") as ColorRect
	if backdrop != null:
		backdrop.color = Color(0.04, 0.06, 0.10, 0.72)

	var panel := get_node_or_null("Backdrop/Panel") as PanelContainer
	var vbox := get_node_or_null("Backdrop/Panel/VBox") as VBoxContainer
	if panel == null or vbox == null:
		return
	panel.offset_left = -265.0
	panel.offset_right = 265.0
	panel.offset_top = -245.0
	panel.offset_bottom = 245.0
	panel.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(UI_THEME.COL_PARCHMENT, UI_THEME.COL_INK_DARK, 4, 16, 12))
	vbox.add_theme_constant_override("separation", 10)

	if is_instance_valid(title_label):
		UI_THEME.style_label(title_label, 28, UI_THEME.COL_INK_DARK, Color(1, 1, 1, 0.75), 2)

	_rank_panel = PanelContainer.new()
	_rank_panel.name = "RankBadgePanel"
	_rank_panel.custom_minimum_size = Vector2(240.0, 44.0)
	_rank_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_rank_panel.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(UI_THEME.COL_SLATE_CARD, UI_THEME.COL_GOLD, 2, 10, 4))

	_rank_label = Label.new()
	_rank_label.name = "RankBadge"
	_rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rank_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UI_THEME.style_label(_rank_label, 22, UI_THEME.COL_GOLD, UI_THEME.COL_INK_DARK, 4)
	_rank_panel.add_child(_rank_label)
	vbox.add_child(_rank_panel)
	vbox.move_child(_rank_panel, 1)

	if is_instance_valid(stats_label):
		UI_THEME.style_label(stats_label, 13, UI_THEME.COL_INK_DARK)

	if is_instance_valid(retry_button):
		retry_button.custom_minimum_size = Vector2(0.0, 44.0)
		UI_THEME.style_button(
			retry_button,
			UI_THEME.COL_GOLD,
			Color(1.0, 0.85, 0.38, 1.0),
			Color(0.84, 0.66, 0.16, 1.0),
			UI_THEME.COL_INK_DARK,
			16,
			UI_THEME.COL_INK_DARK
		)
	if is_instance_valid(menu_button):
		menu_button.custom_minimum_size = Vector2(0.0, 42.0)
		UI_THEME.style_button(
			menu_button,
			UI_THEME.COL_PARCHMENT_CARD,
			Color(0.86, 0.82, 0.72, 1.0),
			Color(0.75, 0.70, 0.60, 1.0),
			UI_THEME.COL_INK_DARK,
			15,
			UI_THEME.COL_INK_DARK
		)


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
	var shards: int = int(stats.get("shards", 0))
	var hazard_kills: int = int(stats.get("hazard_kills", 0))
	var endless_loop: int = int(stats.get("endless_loop", 0))
	var endless_mode: bool = bool(stats.get("endless_mode", false))
	var endless_wave: int = int(stats.get("endless_wave", 0))
	var difficulty_id: String = String(stats.get("difficulty", "normal")).to_upper()
	var elapsed: float = float(stats.get("elapsed_seconds", 0.0))
	var mins: int = int(elapsed) / 60
	var secs: int = int(elapsed) % 60

	var sv := get_node_or_null("/root/SaveManager")
	var rec := {}
	if sv != null and sv.has_method("record_run_result"):
		rec = sv.call("record_run_result", victory, stats)
	var rank: String = String(rec.get("rank", "C" if victory else "D"))
	if is_instance_valid(_rank_label):
		var rank_color := Color(1.0, 0.84, 0.22, 1.0)
		match rank:
			"S": rank_color = Color(1.0, 0.84, 0.22, 1.0)
			"A": rank_color = Color(0.32, 0.92, 1.0, 1.0)
			"B": rank_color = Color(0.35, 0.92, 0.48, 1.0)
			"C": rank_color = Color(0.75, 0.78, 0.82, 1.0)
			_: rank_color = Color(0.95, 0.35, 0.35, 1.0)
		var new_tag := "  •  NEW BEST TIME!" if bool(rec.get("is_new_best_time", false)) else ""
		_rank_label.text = "RANK: %s%s" % [rank, new_tag]
		_rank_label.add_theme_color_override("font_color", rank_color)

	var best_line := ""
	if not rec.is_empty():
		var best_sec := float(rec.get("best_clear_seconds", 0.0))
		var best_time_str := "%02d:%02d" % [int(best_sec) / 60, int(best_sec) % 60] if best_sec > 0.0 else "--:--"
		best_line = "\nBest: %s (%s) • Wins: %d" % [
			String(rec.get("best_rank", rank)),
			best_time_str,
			int(rec.get("total_wins", 0)),
		]
	var mode_tag := "%s" % difficulty_id
	if endless_mode:
		title_label.text = "ENDLESS RUN ENDED"
		title_label.add_theme_color_override("font_color", UI_THEME.COL_GOLD)
		mode_tag = "%s • ENDLESS ARENA" % difficulty_id
		var best_ew := int(rec.get("best_endless_wave", endless_wave))
		best_line = "\nEndless Wave: %d  •  Best Wave: %d" % [endless_wave, best_ew]
	elif endless_loop > 0:
		mode_tag = "%s • ENDLESS LOOP %d" % [difficulty_id, endless_loop]

	stats_label.text = (
		"[%s]\n" % mode_tag
		+ ("Wave Reached: %d  •  " % endless_wave if endless_mode else "Floors: %d / %d  •  Waves: %d / %d\n" % [floors_cleared, total_floors, waves_cleared, total_waves])
		+ "Defeated: %d (Hazards: %d)  •  Best Streak: %d\n" % [defeated, hazard_kills, int(stats.get("best_streak", 0))]
		+ "Shards: +%d  •  Damage: %d  •  Time: %02d:%02d" % [shards, damage_taken, mins, secs]
		+ best_line
	)
	var panel := get_node_or_null("Backdrop/Panel") as Control
	if panel != null:
		UI_THEME.pop_in(panel, 0.22)
	if is_instance_valid(_rank_panel):
		UI_THEME.pop_in(_rank_panel, 0.26, 0.12)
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
