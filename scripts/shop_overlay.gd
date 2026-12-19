class_name ShopOverlay
extends CanvasLayer
## AAA Scribble-Ink Armory, Weapon Showcase & Upgrade Shop UI.

signal shop_closed

const WEAPON_CATALOG := preload("res://scripts/weapon_catalog.gd")
const UPGRADE_CATALOG := preload("res://scripts/upgrade_catalog.gd")
const UI_THEME := preload("res://scripts/ui_theme.gd")

const WEAPON_ROLES := {
	"sword": {"role": "DUELIST", "dmg": 0.72, "spd": 0.76, "util": 0.78, "delta_dmg": 0.11, "delta_spd": 0.05},
	"spear": {"role": "PHALANX", "dmg": 0.78, "spd": 0.70, "util": 0.88, "delta_dmg": 0.12, "delta_spd": 0.05},
	"pistol": {"role": "MARKSMAN", "dmg": 0.74, "spd": 0.68, "util": 0.82, "delta_dmg": 0.11, "delta_spd": 0.07},
	"bow": {"role": "RANGER", "dmg": 0.90, "spd": 0.56, "util": 0.92, "delta_dmg": 0.12, "delta_spd": 0.09},
	"smg": {"role": "BULLETSTORM", "dmg": 0.56, "spd": 0.96, "util": 0.76, "delta_dmg": 0.10, "delta_spd": 0.04},
	"axe": {"role": "JUGGERNAUT", "dmg": 0.95, "spd": 0.48, "util": 0.86, "delta_dmg": 0.14, "delta_spd": 0.04},
}

const STAT_ICONS := {
	"vitality": "res://assets/PNG/other (128px)/item_helmet.png",
	"buckler": "res://assets/PNG/Double (128px)/Items/shield_curved.png",
	"agility": "res://assets/PNG/Default (64px)/arrow_head.png",
	"fortune": "res://assets/PNG/Double (128px)/chest.png",
	"alchemist": "res://assets/PNG/other (128px)/item_hat.png",
}

const MARKET_ICONS := {
	"starter_gold": "res://assets/PNG/Double (128px)/chest.png",
	"starter_iron": "res://assets/PNG/Double (128px)/Items/shield_straight.png",
	"starter_perk": "res://assets/PNG/Double (128px)/Items/weapon_longsword.png",
}

var _backdrop: ColorRect = null
var _panel: PanelContainer = null
var _shards_label: Label = null
var _toast_label: Label = null
var _tabs: TabContainer = null

var _weapons_list_vb: VBoxContainer = null
var _insp_icon: TextureRect = null
var _insp_name: Label = null
var _insp_role: Label = null
var _insp_level: Label = null
var _insp_desc: Label = null
var _insp_upgrade_note: Label = null
var _insp_dmg_bar: ProgressBar = null
var _insp_spd_bar: ProgressBar = null
var _insp_util_bar: ProgressBar = null
var _insp_cta: Button = null
var _selected_weapon_id: String = "sword"

var _stats_vb: VBoxContainer = null
var _stats_header_lbl: Label = null
var _market_vb: VBoxContainer = null
var _pulse_time: float = 0.0
var _folder_tab_buttons: Array[Button] = []
var _weapons_scroll: ScrollContainer = null
var _stats_scroll: ScrollContainer = null
var _market_scroll: ScrollContainer = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible:
		get_viewport().set_input_as_handled()
		close_shop()


func _ready() -> void:
	layer = 65
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()
	get_viewport().size_changed.connect(_update_panel_bounds)
	_update_panel_bounds()


func _process(delta: float) -> void:
	if not visible:
		return
	_pulse_time += delta
	if is_instance_valid(_insp_icon):
		_insp_icon.position.y = sin(_pulse_time * 3.0) * 3.5


func _update_panel_bounds() -> void:
	if not is_instance_valid(_panel) or not is_inside_tree():
		return
	var vp := get_viewport().get_visible_rect().size
	var w := clampf(vp.x - 40.0, 560.0, 960.0)
	var h := clampf(vp.y - 36.0, 420.0, 590.0)
	_panel.offset_left = -w * 0.5
	_panel.offset_right = w * 0.5
	_panel.offset_top = -h * 0.5
	_panel.offset_bottom = h * 0.5


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.name = "ShopBackdrop"
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.04, 0.05, 0.08, 0.84)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backdrop)

	_panel = PanelContainer.new()
	_panel.name = "ShopPanel"
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.add_theme_stylebox_override("panel", UI_THEME.make_index_card_style(UI_THEME.INK_PRIMARY))
	_backdrop.add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	_panel.add_child(margin)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	margin.add_child(root_vb)

	# --- HEADER RIBBON ---
	var header_panel := PanelContainer.new()
	header_panel.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(UI_THEME.COL_INK_DARK, Color(0.24, 0.26, 0.34, 1.0), 2, 10, 0))
	root_vb.add_child(header_panel)

	var hm := MarginContainer.new()
	hm.add_theme_constant_override("margin_left", 14)
	hm.add_theme_constant_override("margin_right", 12)
	hm.add_theme_constant_override("margin_top", 8)
	hm.add_theme_constant_override("margin_bottom", 8)
	header_panel.add_child(hm)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	hm.add_child(header)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 1)
	header.add_child(title_vb)

	var title := Label.new()
	title.text = "SCRIBBLE ARMORY & SHOP"
	UI_THEME.style_label(title, 20, UI_THEME.COL_GOLD)
	title_vb.add_child(title)

	_toast_label = Label.new()
	_toast_label.text = "Unlock Weapons • Forge Lv.5 Upgrades • Prepare Black Market Boosts"
	UI_THEME.style_label(_toast_label, 11, Color(0.75, 0.78, 0.85, 0.92))
	title_vb.add_child(_toast_label)

	var shard_pill := PanelContainer.new()
	shard_pill.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(Color(0.08, 0.16, 0.22, 1.0), UI_THEME.COL_CYAN, 2, 8, 0))
	header.add_child(shard_pill)

	var sm := MarginContainer.new()
	sm.add_theme_constant_override("margin_left", 12)
	sm.add_theme_constant_override("margin_right", 12)
	sm.add_theme_constant_override("margin_top", 5)
	sm.add_theme_constant_override("margin_bottom", 5)
	shard_pill.add_child(sm)

	_shards_label = Label.new()
	_shards_label.name = "ShopShardsLabel"
	UI_THEME.style_label(_shards_label, 15, UI_THEME.COL_CYAN)
	sm.add_child(_shards_label)

	var close_btn := Button.new()
	close_btn.name = "CloseShopButton"
	close_btn.text = "CLOSE"
	close_btn.custom_minimum_size = Vector2(120.0, 56.0)
	UI_THEME.style_danger_button(close_btn, 14)
	close_btn.pressed.connect(close_shop)
	header.add_child(close_btn)

	# --- NOTEBOOK FOLDER INDEX TABS ---
	var tab_bar := HBoxContainer.new()
	tab_bar.name = "NotebookFolderTabs"
	tab_bar.add_theme_constant_override("separation", 8)
	root_vb.add_child(tab_bar)

	_tabs = TabContainer.new()
	_tabs.tabs_visible = false
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(UI_THEME.PAPER_CARD, UI_THEME.INK_PRIMARY, 3, 10, 0))
	root_vb.add_child(_tabs)

	_build_weapons_split_tab()
	_build_stats_tab()
	_build_market_tab()

	var tab_defs := [
		{"title": "WEAPONS", "accent": UI_THEME.COBALT_INK},
		{"title": "UPGRADES", "accent": UI_THEME.HIGHLIGHT_GOLD},
		{"title": "BLACK MARKET", "accent": UI_THEME.RED_MARGIN},
	]
	_folder_tab_buttons.clear()
	for i in range(tab_defs.size()):
		var td: Dictionary = tab_defs[i]
		var tb := Button.new()
		tb.name = "FolderTab_" + str(i)
		tb.text = String(td["title"])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0.0, 60.0)
		var t_idx: int = i
		tb.pressed.connect(func() -> void: _switch_tab(t_idx))
		tab_bar.add_child(tb)
		_folder_tab_buttons.append(tb)
	_refresh_folder_tab_styles()


func _switch_tab(tab_idx: int) -> void:
	AudioManager.play_button_click()
	if is_instance_valid(_tabs):
		_tabs.current_tab = clampi(tab_idx, 0, maxi(_tabs.get_tab_count() - 1, 0))
	for sc: ScrollContainer in [_weapons_scroll, _stats_scroll, _market_scroll]:
		if is_instance_valid(sc):
			sc.scroll_vertical = 0
	_refresh_folder_tab_styles()


func _refresh_folder_tab_styles() -> void:
	var cur := _tabs.current_tab if is_instance_valid(_tabs) else 0
	var accents := [UI_THEME.COBALT_INK, UI_THEME.HIGHLIGHT_GOLD, UI_THEME.RED_MARGIN]
	for i in range(_folder_tab_buttons.size()):
		var tb := _folder_tab_buttons[i]
		if not is_instance_valid(tb):
			continue
		var is_act := i == cur
		var acc: Color = accents[i % accents.size()]
		if is_act:
			var st := UI_THEME.make_panel_style(UI_THEME.PAPER_CARD, UI_THEME.INK_PRIMARY, 3, 8, 0)
			st.border_width_top = 6
			st.border_width_bottom = 0
			st.border_color = acc
			tb.add_theme_stylebox_override("normal", st)
			tb.add_theme_stylebox_override("hover", st)
			tb.add_theme_stylebox_override("pressed", st)
			tb.add_theme_font_override("font", UI_THEME.FONT_MAIN)
			tb.add_theme_font_size_override("font_size", 18)
			tb.add_theme_color_override("font_color", UI_THEME.INK_PRIMARY)
		else:
			UI_THEME.style_button(tb, Color("#DAD6CC"), Color("#E6E2D8"), Color("#CEC9BE"), UI_THEME.INK_MUTED, 15, UI_THEME.INK_PRIMARY)


func _build_weapons_split_tab() -> void:
	var split := HBoxContainer.new()
	split.name = "WEAPONS"
	split.add_theme_constant_override("separation", 12)
	_tabs.add_child(split)

	# Left: Weapon Cards Scroll List
	_weapons_scroll = ScrollContainer.new()
	_weapons_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_weapons_scroll.size_flags_stretch_ratio = 1.25
	UI_THEME.configure_touch_scroll(_weapons_scroll, 20)
	split.add_child(_weapons_scroll)

	_weapons_list_vb = VBoxContainer.new()
	_weapons_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_weapons_list_vb.add_theme_constant_override("separation", 10)
	_weapons_scroll.add_child(_weapons_list_vb)

	# Right: Showcase Inspector Pedestal
	var insp_panel := PanelContainer.new()
	insp_panel.name = "WeaponInspector"
	insp_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	insp_panel.size_flags_stretch_ratio = 0.95
	insp_panel.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(UI_THEME.COL_SLATE_CARD, UI_THEME.COL_GOLD, 3, 12, 6))
	split.add_child(insp_panel)

	var im := MarginContainer.new()
	im.add_theme_constant_override("margin_left", 14)
	im.add_theme_constant_override("margin_right", 14)
	im.add_theme_constant_override("margin_top", 12)
	im.add_theme_constant_override("margin_bottom", 12)
	insp_panel.add_child(im)

	var ivb := VBoxContainer.new()
	ivb.add_theme_constant_override("separation", 8)
	im.add_child(ivb)

	var stage := PanelContainer.new()
	stage.custom_minimum_size = Vector2(0.0, 96.0)
	stage.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(Color(0.08, 0.10, 0.14, 0.95), Color(0.28, 0.34, 0.44, 0.8), 2, 10, 0))
	ivb.add_child(stage)

	var stage_center := Control.new()
	stage_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage.add_child(stage_center)

	_insp_icon = TextureRect.new()
	_insp_icon.set_anchors_preset(Control.PRESET_CENTER)
	_insp_icon.offset_left = -38.0
	_insp_icon.offset_top = -38.0
	_insp_icon.offset_right = 38.0
	_insp_icon.offset_bottom = 38.0
	_insp_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_insp_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	stage_center.add_child(_insp_icon)

	var top_tags := HBoxContainer.new()
	ivb.add_child(top_tags)

	_insp_role = Label.new()
	_insp_role.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI_THEME.style_label(_insp_role, 11, UI_THEME.COL_CYAN)
	top_tags.add_child(_insp_role)

	_insp_level = Label.new()
	UI_THEME.style_label(_insp_level, 12, UI_THEME.COL_GOLD)
	top_tags.add_child(_insp_level)

	_insp_name = Label.new()
	UI_THEME.style_label(_insp_name, 19, Color.WHITE)
	ivb.add_child(_insp_name)

	_insp_desc = Label.new()
	_insp_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI_THEME.style_label(_insp_desc, 11, Color(0.78, 0.82, 0.88, 1.0))
	ivb.add_child(_insp_desc)

	_insp_dmg_bar = _add_stat_bar_row(ivb, "DAMAGE", UI_THEME.COL_CRIMSON)
	_insp_spd_bar = _add_stat_bar_row(ivb, "SPEED / ROF", UI_THEME.COL_GOLD)
	_insp_util_bar = _add_stat_bar_row(ivb, "UTILITY", UI_THEME.COL_CYAN)

	_insp_upgrade_note = Label.new()
	_insp_upgrade_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insp_upgrade_note.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UI_THEME.style_label(_insp_upgrade_note, 11, UI_THEME.COL_EMERALD)
	ivb.add_child(_insp_upgrade_note)

	_insp_cta = Button.new()
	_insp_cta.name = "InspectorActionButton"
	_insp_cta.custom_minimum_size = Vector2(0.0, 44.0)
	UI_THEME.style_button(_insp_cta, UI_THEME.COL_GOLD, Color(1.0, 0.90, 0.45, 1.0), Color(0.88, 0.68, 0.18, 1.0), UI_THEME.COL_INK_DARK, 13)
	ivb.add_child(_insp_cta)


func _add_stat_bar_row(parent: VBoxContainer, label_txt: String, col: Color) -> ProgressBar:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	parent.add_child(hb)

	var lbl := Label.new()
	lbl.text = label_txt
	lbl.custom_minimum_size = Vector2(88.0, 0.0)
	UI_THEME.style_label(lbl, 10, Color(0.84, 0.86, 0.92, 1.0))
	hb.add_child(lbl)

	var bar := ProgressBar.new()
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size = Vector2(0.0, 12.0)
	bar.max_value = 1.4
	bar.show_percentage = false
	UI_THEME.style_progress_bar(bar, col, Color(0.06, 0.07, 0.10, 0.95), 4)
	hb.add_child(bar)
	return bar


func _build_stats_tab() -> void:
	var container := VBoxContainer.new()
	container.name = "HERO UPGRADES"
	container.add_theme_constant_override("separation", 8)
	_tabs.add_child(container)

	_stats_header_lbl = Label.new()
	_stats_header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI_THEME.style_label(_stats_header_lbl, 13, UI_THEME.COL_INK_DARK)
	container.add_child(_stats_header_lbl)

	_stats_scroll = ScrollContainer.new()
	_stats_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UI_THEME.configure_touch_scroll(_stats_scroll, 20)
	container.add_child(_stats_scroll)

	_stats_vb = VBoxContainer.new()
	_stats_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stats_vb.add_theme_constant_override("separation", 10)
	_stats_scroll.add_child(_stats_vb)


func _build_market_tab() -> void:
	_market_scroll = ScrollContainer.new()
	_market_scroll.name = "BLACK MARKET"
	UI_THEME.configure_touch_scroll(_market_scroll, 20)
	_tabs.add_child(_market_scroll)

	_market_vb = VBoxContainer.new()
	_market_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_market_vb.add_theme_constant_override("separation", 10)
	_market_scroll.add_child(_market_vb)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("back"):
		get_viewport().set_input_as_handled()
		close_shop()


func open_shop() -> void:
	_update_panel_bounds()
	visible = true
	var js := get_tree().get_first_node_in_group("joystick")
	if is_instance_valid(js) and js.has_method("reset_touch_state"):
		js.call("reset_touch_state")
	refresh()
	UI_THEME.pop_in(_panel, 0.20)


func close_shop() -> void:
	AudioManager.play_button_click()
	visible = false
	shop_closed.emit()


func refresh() -> void:
	var sv := get_node_or_null("/root/SaveManager")
	var mm := get_node_or_null("/root/ModMenu")
	var inf_shards := mm != null and bool(mm.get("infinite_shards"))
	var shards: int = int(sv.call("get_shards")) if sv != null and sv.has_method("get_shards") else 0
	if is_instance_valid(_shards_label):
		_shards_label.text = "SHARDS: INF" if inf_shards else ("SHARDS: %d" % shards)

	_rebuild_weapons_tab(sv, shards)
	_refresh_inspector(sv, shards)
	_rebuild_stats_tab(sv, shards)
	_rebuild_market_tab(sv, shards)


func _clear_children(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


func _make_pip_row(cur_lv: int, max_lv: int, active_col: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	for i in range(max_lv):
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(18.0, 7.0)
		pip.color = active_col if i < cur_lv else Color(0.25, 0.27, 0.32, 0.35)
		row.add_child(pip)
	return row


func _rebuild_weapons_tab(sv: Node, shards: int) -> void:
	_clear_children(_weapons_list_vb)
	for w in WEAPON_CATALOG.get_all():
		var wid: String = String(w["id"])
		var unlocked: bool = sv != null and bool(sv.call("is_weapon_unlocked", wid))
		var lv: int = int(sv.call("get_weapon_level", wid)) if unlocked else 0
		var max_lv: int = int(w.get("max_level", 5))
		var unlock_cost: int = int(w.get("unlock_cost", 0))
		var upg_cost: int = WEAPON_CATALOG.get_upgrade_cost(wid, maxi(lv, 1))
		var is_sel: bool = wid == _selected_weapon_id

		var card := PanelContainer.new()
		var bg := Color(1.0, 0.98, 0.92, 1.0) if is_sel else UI_THEME.COL_PARCHMENT_CARD
		var brd: Color = UI_THEME.COL_GOLD if is_sel else (UI_THEME.COL_INK_DARK if unlocked else Color(0.45, 0.46, 0.5, 0.8))
		card.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(bg, brd, 3 if is_sel else 2, 10, 4 if is_sel else 2))
		_weapons_list_vb.add_child(card)

		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_left", 10)
		m.add_theme_constant_override("margin_right", 10)
		m.add_theme_constant_override("margin_top", 8)
		m.add_theme_constant_override("margin_bottom", 8)
		card.add_child(m)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		m.add_child(hb)

		var icon_btn := Button.new()
		icon_btn.custom_minimum_size = Vector2(54.0, 54.0)
		UI_THEME.style_button(icon_btn, UI_THEME.COL_INK_DARK, Color(0.18, 0.21, 0.28, 1.0), Color(0.08, 0.09, 0.12, 1.0), Color.WHITE, 10, brd)
		icon_btn.pressed.connect(func() -> void:
			_selected_weapon_id = wid
			AudioManager.play_button_click()
			refresh()
		)
		var icon := TextureRect.new()
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.offset_left = 6.0
		icon.offset_top = 6.0
		icon.offset_right = -6.0
		icon.offset_bottom = -6.0
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var icon_path := String(w.get("icon_path", ""))
		if ResourceLoader.exists(icon_path):
			icon.texture = load(icon_path) as Texture2D
		icon_btn.add_child(icon)
		hb.add_child(icon_btn)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		hb.add_child(info)

		var title_lbl := Label.new()
		var status_str := ("LV.%d/%d" % [lv, max_lv]) if unlocked else "LOCKED"
		title_lbl.text = "%s  [%s]" % [String(w["name"]).to_upper(), status_str]
		UI_THEME.style_label(title_lbl, 13, UI_THEME.COL_INK_DARK if unlocked else Color(0.55, 0.24, 0.24, 1.0))
		info.add_child(title_lbl)

		info.add_child(_make_pip_row(lv, max_lv, UI_THEME.COL_GOLD if lv >= max_lv else UI_THEME.COL_EMERALD))

		var role_lbl := Label.new()
		var role_name := String(WEAPON_ROLES.get(wid, {}).get("role", "WEAPON"))
		role_lbl.text = "%s • %s" % [role_name, String(w["upgrade_note"])]
		role_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UI_THEME.style_label(role_lbl, 10, UI_THEME.COL_MUTED_TEXT)
		info.add_child(role_lbl)

		var btn := Button.new()
		btn.name = "BuyWeapon_" + wid
		btn.custom_minimum_size = Vector2(146.0, 56.0)
		_configure_weapon_action_btn(btn, sv, wid, unlocked, lv, max_lv, unlock_cost, upg_cost, shards)
		hb.add_child(btn)
	UI_THEME.apply_touch_scroll_filters(_weapons_scroll)


func _configure_weapon_action_btn(
	btn: Button,
	sv: Node,
	wid: String,
	unlocked: bool,
	lv: int,
	max_lv: int,
	unlock_cost: int,
	upg_cost: int,
	shards: int
) -> void:
	for conn in btn.pressed.get_connections():
		btn.pressed.disconnect(conn["callable"])
	if not unlocked:
		btn.text = "UNLOCK\n%d SHARDS" % unlock_cost
		btn.disabled = shards < unlock_cost
		UI_THEME.style_button(btn, UI_THEME.COL_GOLD, Color(1.0, 0.9, 0.45, 1.0), Color(0.86, 0.68, 0.16, 1.0), UI_THEME.COL_INK_DARK, 11)
		btn.pressed.connect(func() -> void:
			_selected_weapon_id = wid
			if sv != null and bool(sv.call("unlock_weapon", wid, unlock_cost)):
				_show_feedback("UNLOCKED %s!" % String(WEAPON_CATALOG.get_weapon(wid)["name"]).to_upper(), UI_THEME.COL_GOLD)
				refresh()
		)
	elif lv < max_lv:
		btn.text = "UPGRADE\n%d SHARDS" % upg_cost
		btn.disabled = shards < upg_cost
		UI_THEME.style_button(btn, UI_THEME.COL_EMERALD, Color(0.45, 0.96, 0.62, 1.0), Color(0.24, 0.72, 0.38, 1.0), UI_THEME.COL_INK_DARK, 11)
		btn.pressed.connect(func() -> void:
			_selected_weapon_id = wid
			if sv != null and bool(sv.call("upgrade_weapon", wid, upg_cost, max_lv)):
				_show_feedback("%s FORGED TO LV.%d!" % [String(WEAPON_CATALOG.get_weapon(wid)["name"]).to_upper(), lv + 1], UI_THEME.COL_EMERALD)
				refresh()
		)
	else:
		btn.text = "MAXED"
		btn.disabled = true
		UI_THEME.style_button(btn, UI_THEME.COL_GOLD, UI_THEME.COL_GOLD, UI_THEME.COL_GOLD, UI_THEME.COL_INK_DARK, 12)


func _refresh_inspector(sv: Node, shards: int) -> void:
	var w := WEAPON_CATALOG.get_weapon(_selected_weapon_id)
	var wid := String(w["id"])
	var unlocked: bool = sv != null and bool(sv.call("is_weapon_unlocked", wid))
	var lv: int = int(sv.call("get_weapon_level", wid)) if unlocked else 0
	var max_lv: int = int(w.get("max_level", 5))
	var unlock_cost: int = int(w.get("unlock_cost", 0))
	var upg_cost: int = WEAPON_CATALOG.get_upgrade_cost(wid, maxi(lv, 1))
	var stats: Dictionary = WEAPON_ROLES.get(wid, {"role": "WEAPON", "dmg": 0.7, "spd": 0.7, "util": 0.7, "delta_dmg": 0.1, "delta_spd": 0.05})

	var icon_path := String(w.get("icon_path", ""))
	if is_instance_valid(_insp_icon) and ResourceLoader.exists(icon_path):
		_insp_icon.texture = load(icon_path) as Texture2D
		_insp_icon.modulate = Color.WHITE if unlocked else Color(0.55, 0.58, 0.65, 0.78)
	if is_instance_valid(_insp_role):
		_insp_role.text = "CLASS: " + String(stats.get("role", "WEAPON"))
	if is_instance_valid(_insp_level):
		_insp_level.text = ("LV.%d / %d" % [lv, max_lv]) if unlocked else "LOCKED"
	if is_instance_valid(_insp_name):
		_insp_name.text = String(w["name"]).to_upper()
	if is_instance_valid(_insp_desc):
		_insp_desc.text = String(w["desc"])

	var step := maxi(lv - 1, 0)
	if is_instance_valid(_insp_dmg_bar):
		_insp_dmg_bar.value = float(stats["dmg"]) + float(stats["delta_dmg"]) * float(step)
	if is_instance_valid(_insp_spd_bar):
		_insp_spd_bar.value = float(stats["spd"]) + float(stats["delta_spd"]) * float(step)
	if is_instance_valid(_insp_util_bar):
		_insp_util_bar.value = float(stats["util"]) + 0.06 * float(step)

	if is_instance_valid(_insp_upgrade_note):
		if not unlocked:
			_insp_upgrade_note.text = "UNLOCK BONUS: " + String(w["upgrade_note"])
		elif lv < max_lv:
			_insp_upgrade_note.text = "NEXT LV.%d: %s" % [lv + 1, String(w["upgrade_note"])]
		else:
			_insp_upgrade_note.text = "MASTERWORK COMPLETE — PEAK PERFORMANCE!"

	if is_instance_valid(_insp_cta):
		_configure_weapon_action_btn(_insp_cta, sv, wid, unlocked, lv, max_lv, unlock_cost, upg_cost, shards)
		_insp_cta.text = _insp_cta.text.replace("\n", " • ")


func _rebuild_stats_tab(sv: Node, shards: int) -> void:
	_clear_children(_stats_vb)
	var total_ranks := 0
	for st in UPGRADE_CATALOG.get_stat_upgrades():
		var sid: String = String(st["id"])
		var cur_lv: int = int(sv.call("get_stat_level", sid)) if sv != null else 0
		total_ranks += cur_lv
		var max_lv: int = int(st.get("max_level", 5))
		var cost: int = UPGRADE_CATALOG.get_stat_cost(sid, cur_lv)
		var accent: Color = st.get("tint", UI_THEME.COL_GOLD)

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(UI_THEME.COL_PARCHMENT_CARD, UI_THEME.COL_INK_DARK, 2, 10, 3))
		_stats_vb.add_child(card)

		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_left", 12)
		m.add_theme_constant_override("margin_right", 12)
		m.add_theme_constant_override("margin_top", 8)
		m.add_theme_constant_override("margin_bottom", 8)
		card.add_child(m)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		m.add_child(hb)

		var icon_frame := PanelContainer.new()
		icon_frame.custom_minimum_size = Vector2(48.0, 48.0)
		icon_frame.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(UI_THEME.COL_INK_DARK, accent, 2, 8, 0))
		hb.add_child(icon_frame)

		var ic := TextureRect.new()
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var ip := String(STAT_ICONS.get(sid, ""))
		if ResourceLoader.exists(ip):
			ic.texture = load(ip) as Texture2D
		icon_frame.add_child(ic)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		hb.add_child(info)

		var t := Label.new()
		t.text = "%s  •  RANK %d / %d" % [String(st["name"]).to_upper(), cur_lv, max_lv]
		UI_THEME.style_label(t, 14, UI_THEME.COL_INK_DARK)
		info.add_child(t)

		info.add_child(_make_pip_row(cur_lv, max_lv, accent))

		var d := Label.new()
		d.text = String(st["desc"])
		UI_THEME.style_label(d, 11, UI_THEME.COL_MUTED_TEXT)
		info.add_child(d)

		var btn := Button.new()
		btn.name = "BuyStat_" + sid
		btn.custom_minimum_size = Vector2(175.0, 56.0)
		if cur_lv < max_lv:
			btn.text = "TRAIN (%d SHARDS)" % cost
			btn.disabled = shards < cost
			UI_THEME.style_button(btn, UI_THEME.COL_EMERALD, Color(0.45, 0.96, 0.62, 1.0), Color(0.24, 0.72, 0.38, 1.0), UI_THEME.COL_INK_DARK, 11)
			btn.pressed.connect(func() -> void:
				if sv != null and bool(sv.call("upgrade_stat", sid, cost, max_lv)):
					_show_feedback("%s TRAINED TO RANK %d!" % [String(st["name"]).to_upper(), cur_lv + 1], accent)
					refresh()
			)
		else:
			btn.text = "MASTERED"
			btn.disabled = true
			UI_THEME.style_button(btn, UI_THEME.COL_GOLD, UI_THEME.COL_GOLD, UI_THEME.COL_GOLD, UI_THEME.COL_INK_DARK, 12)
		hb.add_child(btn)

	if is_instance_valid(_stats_header_lbl):
		_stats_header_lbl.text = "ARMORY TRAINING MASTERY: %d / 25 RANKS  •  PERMANENT ACROSS ALL RUNS" % total_ranks
	UI_THEME.apply_touch_scroll_filters(_stats_scroll)


func _rebuild_market_tab(sv: Node, shards: int) -> void:
	_clear_children(_market_vb)
	for b in UPGRADE_CATALOG.get_run_boosts():
		var bid: String = String(b["id"])
		var cost: int = int(b.get("cost", 20))
		var queued: bool = sv != null and bool(sv.call("has_run_boost", bid))
		var accent: Color = b.get("tint", UI_THEME.COL_GOLD)

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(UI_THEME.COL_SLATE_CARD, accent if queued else UI_THEME.COL_INK_DARK, 3 if queued else 2, 10, 4))
		_market_vb.add_child(card)

		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_left", 12)
		m.add_theme_constant_override("margin_right", 12)
		m.add_theme_constant_override("margin_top", 10)
		m.add_theme_constant_override("margin_bottom", 10)
		card.add_child(m)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		m.add_child(hb)

		var icon_frame := PanelContainer.new()
		icon_frame.custom_minimum_size = Vector2(50.0, 50.0)
		icon_frame.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(Color(0.08, 0.09, 0.12, 1.0), accent, 2, 8, 0))
		hb.add_child(icon_frame)

		var ic := TextureRect.new()
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var mp := String(MARKET_ICONS.get(bid, ""))
		if ResourceLoader.exists(mp):
			ic.texture = load(mp) as Texture2D
		icon_frame.add_child(ic)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		hb.add_child(info)

		var t := Label.new()
		t.text = "%s  •  NEXT RUN BOOSTER" % String(b["name"]).to_upper()
		UI_THEME.style_label(t, 14, accent)
		info.add_child(t)

		var d := Label.new()
		d.text = String(b["desc"])
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UI_THEME.style_label(d, 11, Color(0.82, 0.85, 0.90, 1.0))
		info.add_child(d)

		var btn := Button.new()
		btn.name = "BuyBoost_" + bid
		btn.custom_minimum_size = Vector2(180.0, 56.0)
		if queued:
			btn.text = "READY NEXT RUN"
			btn.disabled = true
			UI_THEME.style_button(btn, UI_THEME.COL_CYAN, UI_THEME.COL_CYAN, UI_THEME.COL_CYAN, UI_THEME.COL_INK_DARK, 11)
		else:
			btn.text = "EQUIP (%d SHARDS)" % cost
			btn.disabled = shards < cost
			UI_THEME.style_button(btn, UI_THEME.COL_GOLD, Color(1.0, 0.90, 0.45, 1.0), Color(0.88, 0.68, 0.16, 1.0), UI_THEME.COL_INK_DARK, 11)
			btn.pressed.connect(func() -> void:
				if sv != null and bool(sv.call("buy_run_boost", bid, cost)):
					_show_feedback("%s EQUIPPED FOR NEXT RUN!" % String(b["name"]).to_upper(), accent)
					refresh()
			)
		hb.add_child(btn)
	UI_THEME.apply_touch_scroll_filters(_market_scroll)


func _show_feedback(msg: String, col: Color) -> void:
	_play_purchase_sfx()
	if is_instance_valid(_toast_label):
		_toast_label.text = msg
		_toast_label.add_theme_color_override("font_color", col)
	if is_instance_valid(_shards_label):
		_shards_label.pivot_offset = _shards_label.size * 0.5
		var tw := _shards_label.create_tween()
		_shards_label.scale = Vector2(1.25, 1.25)
		tw.tween_property(_shards_label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _play_purchase_sfx() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		if am.has_method("play_heal_chime"):
			am.call("play_heal_chime")
		elif am.has_method("play_button_click"):
			am.call("play_button_click")
