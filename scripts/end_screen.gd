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
	panel.add_theme_stylebox_override("panel", UI_THEME.make_index_card_style(UI_THEME.INK_PRIMARY))
	vbox.add_theme_constant_override("separation", 10)

	if is_instance_valid(title_label):
		UI_THEME.style_label(title_label, 28, UI_THEME.INK_PRIMARY, Color(1, 1, 1, 0.75), 2)

	_rank_panel = PanelContainer.new()
	_rank_panel.name = "RankBadgePanel"
	_rank_panel.custom_minimum_size = Vector2(240.0, 44.0)
	_rank_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_rank_panel.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(UI_THEME.PAPER_CARD, UI_THEME.RED_MARGIN, 3, 8, 2))

	_rank_label = Label.new()
	_rank_label.name = "RankBadge"
	_rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rank_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UI_THEME.style_label(_rank_label, 22, UI_THEME.RED_MARGIN, UI_THEME.INK_PRIMARY, 3)
	_rank_panel.add_child(_rank_label)
	vbox.add_child(_rank_panel)
	vbox.move_child(_rank_panel, 1)

	if is_instance_valid(stats_label):
		UI_THEME.style_label(stats_label, 13, UI_THEME.INK_PRIMARY)

	if is_instance_valid(retry_button):
		retry_button.custom_minimum_size = Vector2(0.0, 46.0)
		UI_THEME.style_primary_button(retry_button, 16)
	if is_instance_valid(menu_button):
		menu_button.custom_minimum_size = Vector2(0.0, 42.0)
		UI_THEME.style_secondary_button(menu_button, 15)


func show_result(victory: bool, stats: Dictionary) -> void:
	visible = true
	get_tree().paused = true

	if victory:
		title_label.text = "DUNGEON CLEARED!"
		title_label.add_theme_color_override("font_color", Color(0.12, 0.58, 0.28, 1))
		retry_button.text = "QUICK RETRY"
	else:
		title_label.text = "DEFEATED"
		title_label.add_theme_color_override("font_color", UI_THEME.RED_MARGIN)
		retry_button.text = "QUICK RETRY"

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
	if sv != null and SceneManager != null and bool(SceneManager.run_state.get("daily_mode", false)) and sv.has_method("record_daily_result"):
		sv.call("record_daily_result", rank, defeated)
	var new_milestones: Array = sv.call("evaluate_milestones") if sv != null and sv.has_method("evaluate_milestones") else []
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
	if not new_milestones.is_empty():
		best_line += "\nUNLOCKED: " + ", ".join(new_milestones)
	var mode_tag := "%s" % difficulty_id
	if endless_mode:
		title_label.text = "ENDLESS RUN ENDED"
		title_label.add_theme_color_override("font_color", UI_THEME.COL_GOLD)
		mode_tag = "%s • ENDLESS ARENA" % difficulty_id
		var best_ew := int(rec.get("best_endless_wave", endless_wave))
		best_line = "\nEndless Wave: %d  •  Best Wave: %d" % [endless_wave, best_ew]
	elif endless_loop > 0:
		mode_tag = "%s • ENDLESS LOOP %d" % [difficulty_id, endless_loop]

	var best_streak := int(stats.get("best_streak", 0))
	var panel := get_node_or_null("Backdrop/Panel") as Control
	if panel != null:
		UI_THEME.pop_in(panel, 0.22)

	var roll_tw := create_tween()
	roll_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	roll_tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(stats_label):
			return
		var cur_def := roundi(float(defeated) * t)
		var cur_haz := roundi(float(hazard_kills) * t)
		var cur_str := roundi(float(best_streak) * t)
		var cur_shd := roundi(float(shards) * t)
		var cur_dmg := roundi(float(damage_taken) * t)
		stats_label.text = (
			"[%s]\n" % mode_tag
			+ ("Wave Reached: %d  •  " % endless_wave if endless_mode else "Floors: %d / %d  •  Waves: %d / %d\n" % [floors_cleared, total_floors, waves_cleared, total_waves])
			+ "Defeated: %d (Hazards: %d)  •  Best Streak: %d\n" % [cur_def, cur_haz, cur_str]
			+ "Shards: +%d  •  Damage: %d  •  Time: %02d:%02d" % [cur_shd, cur_dmg, mins, secs]
			+ best_line
		)
	, 0.0, 1.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	if is_instance_valid(_rank_panel):
		_rank_panel.pivot_offset = _rank_panel.custom_minimum_size * 0.5
		_rank_panel.rotation_degrees = -5.5
		_rank_panel.scale = Vector2(2.4, 2.4)
		_rank_panel.modulate.a = 0.0
		var stamp_tw := create_tween()
		stamp_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		stamp_tw.tween_interval(0.32)
		stamp_tw.tween_property(_rank_panel, "modulate:a", 1.0, 0.06)
		stamp_tw.parallel().tween_property(_rank_panel, "scale", Vector2(0.95, 0.95), 0.14).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_IN)
		stamp_tw.tween_callback(func() -> void:
			var am := get_node_or_null("/root/AudioManager")
			if am != null and am.has_method("play_parry_chime"):
				am.call("play_parry_chime")
		)
		stamp_tw.tween_property(_rank_panel, "scale", Vector2.ONE, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	retry_button.grab_focus()


func _on_retry_pressed() -> void:
	AudioManager.play_button_click()
	Engine.time_scale = 1.0
	get_tree().paused = false
	visible = false
	retry_requested.emit()


func _on_menu_pressed() -> void:
	AudioManager.play_button_click()
	get_tree().paused = false
	visible = false
	menu_requested.emit()
