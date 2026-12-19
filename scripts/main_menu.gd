extends Control

const HERO_CATALOG := preload("res://scripts/hero_catalog.gd")
const SHOP_OVERLAY_SCRIPT := preload("res://scripts/shop_overlay.gd")
const SKETCHBOOK_SCRIPT := preload("res://scripts/sketchbook_overlay.gd")
const WEAPON_CATALOG := preload("res://scripts/weapon_catalog.gd")
const UPGRADE_CATALOG := preload("res://scripts/upgrade_catalog.gd")
const UI_THEME := preload("res://scripts/ui_theme.gd")
const HUD_FONT: Font = preload("res://fonts/EightBitDragon-anqx.ttf")
const BUTTON_STYLE: StyleBox = preload("res://resources/button_style.tres")

@onready var offline_button: Button = $VBoxContainer/Button
@onready var online_button: Button = $VBoxContainer/OnlineButton
@onready var quit_button: Button = $VBoxContainer/Button2

var _hero_portrait: TextureRect = null
var _hero_hat_preview: TextureRect = null
var _hero_name_lbl: Label = null
var _hero_perk_lbl: Label = null
var _hero_hp_bar: ProgressBar = null
var _hero_spd_bar: ProgressBar = null
var _hero_dmg_bar: ProgressBar = null
var _records_lbl: Label = null
var _hero_buttons: Dictionary = {}
var _shards_pill_lbl: Label = null
var _shop_btn: Button = null
var _upgrade_alert_lbl: Label = null
var _shop_overlay: CanvasLayer = null
var _sketchbook_overlay: CanvasLayer = null
var _endless_button: Button = null
var _daily_button: Button = null
var _sketchbook_button: Button = null
var _difficulty_buttons: Dictionary = {}
var _diff_desc_lbl: Label = null
var _bob_phase: float = 0.0
var _title_logo: TextureRect = null


func _ready() -> void:
	_setup_notebook_cover()
	offline_button.text = "PLAY CAMPAIGN"
	online_button.text = "ONLINE CO-OP"
	quit_button.text = "QUIT GAME"

	var vbox := get_node_or_null("VBoxContainer") as VBoxContainer
	if vbox != null:
		vbox.offset_left = -150.0
		vbox.offset_right = 150.0
		vbox.offset_top = -78.0
		vbox.offset_bottom = 228.0
		vbox.add_theme_constant_override("separation", 12)

	offline_button.custom_minimum_size = Vector2(300.0, 62.0)
	online_button.custom_minimum_size = Vector2(300.0, 48.0)
	quit_button.custom_minimum_size = Vector2(300.0, 44.0)

	_endless_button = Button.new()
	_endless_button.name = "EndlessArenaButton"
	_endless_button.text = "ENDLESS ARENA"
	_endless_button.custom_minimum_size = Vector2(300.0, 54.0)
	UI_THEME.style_button(_endless_button, UI_THEME.RED_MARGIN, Color(0.92, 0.30, 0.32, 1.0), Color(0.70, 0.16, 0.18, 1.0), Color.WHITE, 19, UI_THEME.INK_PRIMARY)
	_endless_button.pressed.connect(_on_endless_pressed)
	if vbox != null:
		vbox.add_child(_endless_button)
		vbox.move_child(_endless_button, 1)

	_daily_button = Button.new()
	_daily_button.name = "DailyDoodleButton"
	var sv_d := get_node_or_null("/root/SaveManager")
	var d_info: Dictionary = sv_d.call("get_daily_seed_info") if sv_d != null and sv_d.has_method("get_daily_seed_info") else {}
	_daily_button.text = "DAILY DOODLE (%s • %s)" % [String(d_info.get("hero_id", "vanguard")).to_upper(), String(d_info.get("best_rank", "-"))]
	_daily_button.custom_minimum_size = Vector2(300.0, 44.0)
	UI_THEME.style_button(_daily_button, UI_THEME.COBALT_INK, Color(0.28, 0.54, 0.94, 1.0), Color(0.14, 0.34, 0.72, 1.0), Color.WHITE, 14, UI_THEME.INK_PRIMARY)
	_daily_button.pressed.connect(func() -> void:
		AudioManager.play_button_click()
		_set_buttons_disabled(true)
		SceneManager.start_daily_doodle_game()
	)
	if vbox != null:
		vbox.add_child(_daily_button)
		vbox.move_child(_daily_button, 2)

	_sketchbook_overlay = SKETCHBOOK_SCRIPT.new()
	_sketchbook_overlay.name = "SketchbookOverlay"
	add_child(_sketchbook_overlay)
	_sketchbook_button = Button.new()
	_sketchbook_button.name = "SketchbookButton"
	_sketchbook_button.text = "SKETCHBOOK & MILESTONES"
	_sketchbook_button.custom_minimum_size = Vector2(300.0, 42.0)
	UI_THEME.style_secondary_button(_sketchbook_button, 14)
	_sketchbook_button.pressed.connect(func() -> void:
		AudioManager.play_button_click()
		if is_instance_valid(_sketchbook_overlay):
			_sketchbook_overlay.call("open_sketchbook")
	)
	if vbox != null:
		vbox.add_child(_sketchbook_button)
		vbox.move_child(_sketchbook_button, 3)

	UI_THEME.style_primary_button(offline_button, 22)
	UI_THEME.style_secondary_button(online_button, 17)
	if not NetworkClient.ENABLE_MULTIPLAYER:
		online_button.text = "CO-OP (COMING SOON)"
		online_button.disabled = true
	UI_THEME.style_secondary_button(quit_button, 16)

	offline_button.pressed.connect(_on_offline_pressed)
	online_button.pressed.connect(_on_online_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	offline_button.grab_focus()
	_setup_dev_button()
	_setup_hero_selector()
	_setup_shop_ui()
	_setup_difficulty_selector()


func _setup_notebook_cover() -> void:
	var paper := ColorRect.new()
	paper.name = "NotebookPaper"
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	paper.color = UI_THEME.PAPER_BG
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(paper)
	move_child(paper, 0)

	var bg := get_node_or_null("BG") as TextureRect
	if bg != null:
		bg.modulate = Color(0.94, 0.94, 0.96, 0.24)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Ruled notebook horizontal lines + red left margin
	var lines_host := Control.new()
	lines_host.name = "NotebookLines"
	lines_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	lines_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lines_host)
	move_child(lines_host, 2)

	for i in range(1, 20):
		var rule := ColorRect.new()
		rule.anchor_left = 0.0
		rule.anchor_right = 1.0
		rule.offset_top = float(i * 34)
		rule.offset_bottom = float(i * 34 + 1)
		rule.color = Color(UI_THEME.RULED_LINE.r, UI_THEME.RULED_LINE.g, UI_THEME.RULED_LINE.b, 0.55)
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lines_host.add_child(rule)

	var margin_line := ColorRect.new()
	margin_line.anchor_top = 0.0
	margin_line.anchor_bottom = 1.0
	margin_line.offset_left = 68.0
	margin_line.offset_right = 71.0
	margin_line.color = Color(UI_THEME.RED_MARGIN.r, UI_THEME.RED_MARGIN.g, UI_THEME.RED_MARGIN.b, 0.55)
	margin_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines_host.add_child(margin_line)

	_title_logo = get_node_or_null("TextureRect") as TextureRect
	if _title_logo != null:
		_title_logo.pivot_offset = _title_logo.size * 0.5


func _process(delta: float) -> void:
	_bob_phase += delta * 3.2
	if is_instance_valid(_title_logo):
		_title_logo.rotation = sin(_bob_phase * 0.55) * 0.018
		_title_logo.position.y = sin(_bob_phase * 0.85) * 3.0
	if is_instance_valid(_hero_portrait):
		_hero_portrait.position.y = sin(_bob_phase) * 2.5
	if is_instance_valid(_hero_hat_preview) and _hero_hat_preview.visible:
		_hero_hat_preview.position.y = sin(_bob_phase - 0.35) * 3.0


func _setup_shop_ui() -> void:
	_shop_overlay = SHOP_OVERLAY_SCRIPT.new()
	_shop_overlay.name = "ShopOverlay"
	add_child(_shop_overlay)
	_shop_overlay.connect("shop_closed", _refresh_shop_header)

	var top_bar := PanelContainer.new()
	top_bar.name = "CurrencyHeader"
	top_bar.anchor_left = 1.0
	top_bar.anchor_right = 1.0
	top_bar.offset_left = -360.0
	top_bar.offset_top = 18.0
	top_bar.offset_right = -18.0
	top_bar.offset_bottom = 128.0
	top_bar.add_theme_stylebox_override("panel", UI_THEME.make_index_card_style(UI_THEME.INK_PRIMARY))
	add_child(top_bar)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 10)
	top_bar.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	m.add_child(vb)

	_shards_pill_lbl = Label.new()
	_shards_pill_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI_THEME.style_label(_shards_pill_lbl, 14, UI_THEME.COBALT_INK)
	vb.add_child(_shards_pill_lbl)

	_shop_btn = Button.new()
	_shop_btn.name = "ArmoryShopButton"
	_shop_btn.text = "ARMORY & UPGRADE SHOP"
	_shop_btn.custom_minimum_size = Vector2(0.0, 42.0)
	UI_THEME.style_button(_shop_btn, UI_THEME.COL_GOLD, Color(1.0, 0.90, 0.45, 1.0), Color(0.88, 0.68, 0.16, 1.0), UI_THEME.COL_INK_DARK, 14)
	_shop_btn.pressed.connect(func() -> void:
		AudioManager.play_button_click()
		if is_instance_valid(_shop_overlay):
			_shop_overlay.call("open_shop")
	)
	vb.add_child(_shop_btn)

	_upgrade_alert_lbl = Label.new()
	_upgrade_alert_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI_THEME.style_label(_upgrade_alert_lbl, 10, UI_THEME.COL_EMERALD)
	vb.add_child(_upgrade_alert_lbl)

	_refresh_shop_header()


func _refresh_shop_header() -> void:
	var sv := get_node_or_null("/root/SaveManager")
	var mm := get_node_or_null("/root/ModMenu")
	var inf_shards := mm != null and bool(mm.get("infinite_shards"))
	var shards: int = int(sv.call("get_shards")) if sv != null and sv.has_method("get_shards") else 0
	var weaps: int = (sv.call("get_unlocked_weapons") as Array).size() if sv != null and sv.has_method("get_unlocked_weapons") else 1
	if is_instance_valid(_shards_pill_lbl):
		_shards_pill_lbl.text = "INK SHARDS: %s  •  WEAPONS: %d/5" % ["INF" if inf_shards else str(shards), weaps]

	var can_buy := false
	if sv != null:
		for w in WEAPON_CATALOG.get_all():
			var wid := String(w["id"])
			if not bool(sv.call("is_weapon_unlocked", wid)) and shards >= int(w["unlock_cost"]):
				can_buy = true
				break
			elif bool(sv.call("is_weapon_unlocked", wid)):
				var lv := int(sv.call("get_weapon_level", wid))
				if lv < int(w["max_level"]) and shards >= WEAPON_CATALOG.get_upgrade_cost(wid, lv):
					can_buy = true
					break
	if is_instance_valid(_upgrade_alert_lbl):
		_upgrade_alert_lbl.text = "NEW UNLOCK / UPGRADE READY!" if can_buy else "Earn Shards in Dungeon to Unlock Weapons"
		_upgrade_alert_lbl.add_theme_color_override("font_color", UI_THEME.COL_EMERALD if can_buy else Color(0.70, 0.74, 0.80, 0.85))
	_refresh_records_footer()
	var cur_id := String(sv.get("selected_hero")) if sv != null else "vanguard"
	_update_hero_stat_bars(HERO_CATALOG.get_hero(cur_id))


func _setup_hero_selector() -> void:
	var panel := PanelContainer.new()
	panel.name = "HeroSelectPanel"
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = 24.0
	panel.offset_top = -140.0
	panel.offset_right = 312.0
	panel.offset_bottom = 248.0
	panel.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(UI_THEME.COL_PARCHMENT, UI_THEME.COL_INK_DARK, 3, 12, 8))
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	margin.add_child(vb)

	var header := Label.new()
	header.text = "CHOOSE HERO"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI_THEME.style_label(header, 15, UI_THEME.COL_INK_DARK)
	vb.add_child(header)

	# Portrait + hat preview container inside dark ink frame
	var stage := PanelContainer.new()
	stage.custom_minimum_size = Vector2(0, 92)
	stage.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(Color(0.12, 0.14, 0.18, 0.94), Color(0.28, 0.32, 0.40, 1.0), 2, 10, 0))
	vb.add_child(stage)

	var portrait_holder := Control.new()
	portrait_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage.add_child(portrait_holder)

	_hero_portrait = TextureRect.new()
	_hero_portrait.set_anchors_preset(Control.PRESET_CENTER)
	_hero_portrait.offset_left = -36.0
	_hero_portrait.offset_top = -30.0
	_hero_portrait.offset_right = 36.0
	_hero_portrait.offset_bottom = 42.0
	_hero_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_holder.add_child(_hero_portrait)

	_hero_hat_preview = TextureRect.new()
	_hero_hat_preview.set_anchors_preset(Control.PRESET_CENTER)
	_hero_hat_preview.offset_left = -26.0
	_hero_hat_preview.offset_top = -46.0
	_hero_hat_preview.offset_right = 26.0
	_hero_hat_preview.offset_bottom = -6.0
	_hero_hat_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_hat_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_holder.add_child(_hero_hat_preview)

	_hero_name_lbl = Label.new()
	_hero_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI_THEME.style_label(_hero_name_lbl, 17, UI_THEME.COL_INK_DARK)
	vb.add_child(_hero_name_lbl)

	_hero_perk_lbl = Label.new()
	_hero_perk_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hero_perk_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hero_perk_lbl.custom_minimum_size = Vector2(0, 30)
	UI_THEME.style_label(_hero_perk_lbl, 11, UI_THEME.COL_MUTED_TEXT)
	vb.add_child(_hero_perk_lbl)

	_hero_hp_bar = _add_hero_stat_bar(vb, "VITALITY", UI_THEME.COL_CRIMSON)
	_hero_spd_bar = _add_hero_stat_bar(vb, "AGILITY", UI_THEME.COL_CYAN)
	_hero_dmg_bar = _add_hero_stat_bar(vb, "POWER", UI_THEME.COL_GOLD)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 6)
	vb.add_child(hbox)

	for h in HERO_CATALOG.get_all_heroes():
		var hid: String = String(h["id"])
		var btn := Button.new()
		btn.name = "HeroBtn_" + hid
		btn.text = String(h["name"]).substr(0, 3)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 34)
		UI_THEME.style_button(btn, UI_THEME.COL_PARCHMENT_CARD, Color(1.0, 0.96, 0.85, 1.0), Color(0.84, 0.80, 0.72, 1.0), UI_THEME.COL_INK_DARK, 11)
		btn.pressed.connect(func() -> void:
			AudioManager.play_button_click()
			_select_hero(hid)
		)
		hbox.add_child(btn)
		_hero_buttons[hid] = btn

	_records_lbl = Label.new()
	_records_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI_THEME.style_label(_records_lbl, 10, UI_THEME.COL_MUTED_TEXT)
	vb.add_child(_records_lbl)

	var sv := get_node_or_null("/root/SaveManager")
	var initial_id := String(sv.get("selected_hero")) if sv != null else "vanguard"
	_select_hero(initial_id)
	_refresh_records_footer()


func _add_hero_stat_bar(parent: VBoxContainer, title_txt: String, col: Color) -> ProgressBar:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	parent.add_child(hb)

	var lbl := Label.new()
	lbl.text = title_txt
	lbl.custom_minimum_size = Vector2(68.0, 0.0)
	UI_THEME.style_label(lbl, 9, UI_THEME.COL_INK_DARK)
	hb.add_child(lbl)

	var bar := ProgressBar.new()
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size = Vector2(0.0, 9.0)
	bar.max_value = 180.0
	bar.show_percentage = false
	UI_THEME.style_progress_bar(bar, col, Color(0.18, 0.20, 0.25, 0.75), 3)
	hb.add_child(bar)
	return bar


func _select_hero(hero_id: String) -> void:
	var hero := HERO_CATALOG.get_hero(hero_id)
	var sv := get_node_or_null("/root/SaveManager")
	if sv != null and sv.has_method("set_selected_hero"):
		sv.call("set_selected_hero", String(hero["id"]))

	if is_instance_valid(_hero_portrait):
		_hero_portrait.texture = load(String(hero["body_tex"])) as Texture2D
	if is_instance_valid(_hero_hat_preview):
		var hat_path: String = String(hero.get("hat_tex", ""))
		_hero_hat_preview.visible = not hat_path.is_empty()
		if not hat_path.is_empty():
			_hero_hat_preview.texture = load(hat_path) as Texture2D
	if is_instance_valid(_hero_name_lbl):
		_hero_name_lbl.text = String(hero["name"])
	if is_instance_valid(_hero_perk_lbl):
		_hero_perk_lbl.text = String(hero["subtitle"])

	_update_hero_stat_bars(hero)

	for hid in _hero_buttons:
		var b := _hero_buttons[hid] as Button
		if is_instance_valid(b):
			b.modulate = UI_THEME.COL_CYAN if hid == String(hero["id"]) else Color(0.88, 0.88, 0.88, 0.72)


func _update_hero_stat_bars(hero: Dictionary) -> void:
	if hero.is_empty():
		return
	var sv := get_node_or_null("/root/SaveManager")
	var vit_lv := int(sv.call("get_stat_level", "vitality")) if sv != null and sv.has_method("get_stat_level") else 0
	var agil_lv := int(sv.call("get_stat_level", "agility")) if sv != null and sv.has_method("get_stat_level") else 0
	if is_instance_valid(_hero_hp_bar):
		_hero_hp_bar.value = float(100 + int(hero["max_health_bonus"]) + vit_lv * 15)
	if is_instance_valid(_hero_spd_bar):
		_hero_spd_bar.value = 100.0 * float(hero["speed_mult"]) * (1.0 + 0.05 * float(agil_lv))
	if is_instance_valid(_hero_dmg_bar):
		var dmg_score := maxf(float(hero["melee_dmg_mult"]), float(hero["ranged_dmg_mult"])) * 100.0
		_hero_dmg_bar.value = dmg_score


func _refresh_records_footer() -> void:
	if not is_instance_valid(_records_lbl):
		return
	var sv := get_node_or_null("/root/SaveManager")
	if sv == null:
		_records_lbl.text = ""
		return
	var wins := int(sv.get("total_wins"))
	var b_rank := String(sv.get("best_rank"))
	var b_sec := float(sv.get("best_clear_seconds"))
	var b_loop := int(sv.get("best_endless_loop")) if sv.get("best_endless_loop") != null else 0
	var b_wave := int(sv.get("best_endless_wave")) if sv.get("best_endless_wave") != null else 0
	var time_str := "%02d:%02d" % [int(b_sec) / 60, int(b_sec) % 60] if b_sec > 0.0 else "--:--"
	var end_tag := ""
	if b_wave > 0:
		end_tag += " • ENDLESS: W%d" % b_wave
	elif b_loop > 0:
		end_tag += " • LOOP:%d" % b_loop
	_records_lbl.text = "WINS: %d  •  BEST: %s (%s)%s" % [wins, b_rank if not b_rank.is_empty() else "-", time_str, end_tag]


func _setup_difficulty_selector() -> void:
	var panel := PanelContainer.new()
	panel.name = "DifficultyPanel"
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -360.0
	panel.offset_top = 140.0
	panel.offset_right = -18.0
	panel.offset_bottom = 250.0
	panel.add_theme_stylebox_override("panel", UI_THEME.make_index_card_style(UI_THEME.INK_PRIMARY))
	add_child(panel)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 8)
	m.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	m.add_child(vb)

	var hdr := Label.new()
	hdr.text = "RUN DIFFICULTY"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI_THEME.style_label(hdr, 13, UI_THEME.INK_PRIMARY)
	vb.add_child(hdr)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	vb.add_child(row)

	var defs := [
		{"id": "normal", "short": "NORMAL"},
		{"id": "hard", "short": "HARD +50%"},
		{"id": "nightmare", "short": "NIGHTMARE"},
	]
	for d in defs:
		var did := String(d["id"])
		var btn := Button.new()
		btn.name = "DiffBtn_" + did
		btn.text = String(d["short"])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 32.0)
		UI_THEME.style_button(btn, UI_THEME.COL_PARCHMENT_CARD, UI_THEME.COL_GOLD, UI_THEME.COL_GOLD, UI_THEME.COL_INK_DARK, 10)
		btn.pressed.connect(func() -> void:
			AudioManager.play_button_click()
			_select_difficulty(did)
		)
		row.add_child(btn)
		_difficulty_buttons[did] = btn

	_diff_desc_lbl = Label.new()
	_diff_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_diff_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI_THEME.style_label(_diff_desc_lbl, 10, UI_THEME.INK_MUTED)
	vb.add_child(_diff_desc_lbl)

	var sv := get_node_or_null("/root/SaveManager")
	var initial_diff := String(sv.get("selected_difficulty")) if sv != null and sv.get("selected_difficulty") != null else "normal"
	_select_difficulty(initial_diff)


func _select_difficulty(diff_id: String) -> void:
	var sv := get_node_or_null("/root/SaveManager")
	var cfg := {"id": diff_id, "desc": "Standard dungeon challenge • 1.0x Rewards", "color": UI_THEME.COL_EMERALD}
	if sv != null:
		if sv.has_method("set_selected_difficulty"):
			sv.call("set_selected_difficulty", diff_id)
		if sv.has_method("get_difficulty_config"):
			cfg = sv.call("get_difficulty_config", diff_id)
	var accent: Color = cfg.get("color", UI_THEME.COL_EMERALD)
	if is_instance_valid(_diff_desc_lbl):
		_diff_desc_lbl.text = String(cfg.get("desc", ""))
		_diff_desc_lbl.add_theme_color_override("font_color", accent)
	for k in _difficulty_buttons.keys():
		var btn := _difficulty_buttons[k] as Button
		if not is_instance_valid(btn):
			continue
		if String(k) == String(cfg.get("id", diff_id)):
			UI_THEME.style_button(btn, accent, accent.lightened(0.12), accent.darkened(0.12), UI_THEME.COL_INK_DARK, 10, Color.WHITE)
		else:
			UI_THEME.style_button(btn, Color(0.20, 0.23, 0.30, 1.0), Color(0.28, 0.32, 0.42, 1.0), Color(0.14, 0.16, 0.22, 1.0), UI_THEME.COL_PARCHMENT, 10, Color(0.45, 0.50, 0.62, 0.85))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_viewport().set_input_as_handled()
		if is_instance_valid(_shop_overlay) and _shop_overlay.visible:
			_shop_overlay.call("close_shop")
			return
		if is_instance_valid(_sketchbook_overlay) and _sketchbook_overlay.visible:
			_sketchbook_overlay.visible = false
			return
		_show_quit_confirm()


func _show_quit_confirm() -> void:
	var existing := get_node_or_null("QuitConfirmModal") as Control
	if existing != null:
		existing.visible = not existing.visible
		return
	var scrim := ColorRect.new()
	scrim.name = "QuitConfirmModal"
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.11, 0.12, 0.15, 0.65)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(scrim)

	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.offset_left = -180.0
	p.offset_right = 180.0
	p.offset_top = -80.0
	p.offset_bottom = 80.0
	p.add_theme_stylebox_override("panel", UI_THEME.make_index_card_style(UI_THEME.RED_MARGIN))
	scrim.add_child(p)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	p.add_child(vb)

	var lbl := Label.new()
	lbl.text = "QUIT SCRIBBLE WARS?"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI_THEME.style_label(lbl, 16, UI_THEME.INK_PRIMARY)
	vb.add_child(lbl)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 14)
	vb.add_child(hb)

	var yes_b := Button.new()
	yes_b.text = "QUIT"
	yes_b.custom_minimum_size = Vector2(110.0, 48.0)
	UI_THEME.style_danger_button(yes_b, 13)
	yes_b.pressed.connect(func() -> void: get_tree().quit())
	hb.add_child(yes_b)

	var no_b := Button.new()
	no_b.text = "STAY"
	no_b.custom_minimum_size = Vector2(110.0, 48.0)
	UI_THEME.style_secondary_button(no_b, 13)
	no_b.pressed.connect(func() -> void: scrim.visible = false)
	hb.add_child(no_b)


func _setup_dev_button() -> void:
	var dev_btn := Button.new()
	dev_btn.name = "DevModButton"
	dev_btn.text = "DEV CODE"
	dev_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	dev_btn.offset_left = -132.0
	dev_btn.offset_top = -54.0
	dev_btn.offset_right = -20.0
	dev_btn.offset_bottom = -18.0
	UI_THEME.style_button(dev_btn, Color(0.14, 0.16, 0.22, 0.9), Color(0.22, 0.25, 0.34, 0.98), Color(0.09, 0.10, 0.14, 1.0), UI_THEME.COL_CYAN, 11, UI_THEME.COL_CYAN)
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


func _on_endless_pressed() -> void:
	_set_buttons_disabled(true)
	AudioManager.play_button_click()
	NetworkClient.disconnect_from_server()
	SceneManager.start_endless_game()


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
	if is_instance_valid(_endless_button):
		_endless_button.disabled = value
	online_button.disabled = value
	quit_button.disabled = value
