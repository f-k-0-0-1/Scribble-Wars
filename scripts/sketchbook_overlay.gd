extends CanvasLayer
## Notebook-tabbed Sketchbook Compendium & Unlock Milestones overlay.

const UI_THEME := preload("res://scripts/ui_theme.gd")
const WEAPON_CATALOG := preload("res://scripts/weapon_catalog.gd")
const PERK_CATALOG := preload("res://scripts/perk_catalog.gd")

const ENEMY_CODEX := [
	{"id": "spear", "name": "Ink Spearman", "note": "Lunges linearly with mid-range thrusts."},
	{"id": "dual_axe", "name": "Dual-Axe Berserker", "note": "Relentless whirlwind swings; vulnerable after stagger."},
	{"id": "archer", "name": "Sketch Archer", "note": "Kites and fires telegraphed ink arrows."},
	{"id": "gunner", "name": "Lead Gunner", "note": "Fires burst volleys; parryable or blockable."},
	{"id": "shieldbearer", "name": "Eraser Shieldbearer", "note": "Blocks frontal shots; flank or use heavy Axe/Bow."},
	{"id": "ink_blotter", "name": "Ink Blotter", "note": "Paints timed slowing/damaging ink puddles."},
	{"id": "boss_warlord", "name": "The Ink Warlord", "note": "Floor 3 Boss with Phase II overdrive & summons."},
]

var _backdrop: ColorRect = null
var _panel: PanelContainer = null
var _content_vb: VBoxContainer = null
var _tab: String = "milestones"


func _ready() -> void:
	layer = 66
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.04, 0.05, 0.08, 0.80)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backdrop)

	_panel = PanelContainer.new()
	_panel.name = "SketchbookPanel"
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -360.0
	_panel.offset_right = 360.0
	_panel.offset_top = -255.0
	_panel.offset_bottom = 255.0
	_panel.add_theme_stylebox_override("panel", UI_THEME.make_index_card_style(UI_THEME.INK_PRIMARY))
	_backdrop.add_child(_panel)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 18)
	m.add_theme_constant_override("margin_right", 18)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 14)
	_panel.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	m.add_child(vb)

	var hdr_row := HBoxContainer.new()
	vb.add_child(hdr_row)
	var title := Label.new()
	title.text = "THE SKETCHBOOK"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI_THEME.style_label(title, 22, UI_THEME.INK_PRIMARY)
	hdr_row.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(36.0, 34.0)
	UI_THEME.style_danger_button(close_btn, 14)
	close_btn.pressed.connect(func() -> void: visible = false)
	hdr_row.add_child(close_btn)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	vb.add_child(tab_row)
	for t_def in [
		{"id": "milestones", "label": "MILESTONES"},
		{"id": "bestiary", "label": "BESTIARY"},
		{"id": "weapons", "label": "WEAPONS"},
		{"id": "perks", "label": "PERKS"},
	]:
		var tid := String(t_def["id"])
		var tbtn := Button.new()
		tbtn.text = String(t_def["label"])
		tbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tbtn.custom_minimum_size = Vector2(0.0, 34.0)
		UI_THEME.style_secondary_button(tbtn, 11)
		tbtn.pressed.connect(func() -> void:
			_tab = tid
			_refresh()
		)
		tab_row.add_child(tbtn)

	var scroll := ScrollContainer.new()
	scroll.name = "SketchbookScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UI_THEME.configure_touch_scroll(scroll, 20)
	vb.add_child(scroll)

	_content_vb = VBoxContainer.new()
	_content_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_vb.add_theme_constant_override("separation", 8)
	scroll.add_child(_content_vb)


func open_sketchbook() -> void:
	visible = true
	_refresh()
	UI_THEME.pop_in(_panel, 0.20)


func _refresh() -> void:
	if not is_instance_valid(_content_vb):
		return
	for c in _content_vb.get_children():
		c.queue_free()
	var sv := get_node_or_null("/root/SaveManager")

	match _tab:
		"milestones":
			var list: Array = sv.call("get_milestone_catalog") if sv != null and sv.has_method("get_milestone_catalog") else []
			var unlocked: Array = sv.get("unlocked_milestones") if sv != null else []
			for m in list:
				var is_done := unlocked.has(String(m["id"]))
				_add_entry_row(
					"%s (+%d SHARDS)" % [String(m["title"]), int(m["reward_shards"])],
					"%s  [%d / %d]" % [String(m["desc"]), mini(int(m["cur"]), int(m["goal"])), int(m["goal"])],
					is_done
				)
		"bestiary":
			var disc: Array = sv.get("discovered_enemies") if sv != null else []
			for e in ENEMY_CODEX:
				var found := disc.has(String(e["id"]))
				_add_entry_row(
					String(e["name"]) if found else "??? (UNDISCOVERED)",
					String(e["note"]) if found else "Encounter this foe in the dungeon to sketch it.",
					found
				)
		"weapons":
			for w in WEAPON_CATALOG.get_all():
				var wid := String(w["id"])
				var has_w: bool = sv != null and sv.has_method("is_weapon_unlocked") and bool(sv.call("is_weapon_unlocked", wid))
				var lv: int = int(sv.call("get_weapon_level", wid)) if sv != null and sv.has_method("get_weapon_level") else 1
				_add_entry_row(
					"%s (Lv.%d)" % [String(w["name"]), lv] if has_w else "%s (LOCKED)" % String(w["name"]),
					String(w["desc"]),
					has_w
				)
		"perks":
			for p in PERK_CATALOG.PERKS:
				var rarity := String(p.get("rarity", "Common"))
				_add_entry_row(
					"%s [%s]" % [String(p["title"]), rarity.to_upper()],
					String(p["desc"]),
					true
				)


func _add_entry_row(title_txt: String, desc_txt: String, unlocked: bool) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(UI_THEME.PAPER_CARD if unlocked else UI_THEME.PAPER_BG, UI_THEME.INK_PRIMARY if unlocked else UI_THEME.INK_MUTED, 2, 8, 1))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_right", 10)
	m.add_theme_constant_override("margin_top", 6)
	m.add_theme_constant_override("margin_bottom", 6)
	card.add_child(m)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	m.add_child(vb)
	var tl := Label.new()
	tl.text = title_txt
	UI_THEME.style_label(tl, 13, UI_THEME.COBALT_INK if unlocked else UI_THEME.INK_MUTED)
	vb.add_child(tl)
	var dl := Label.new()
	dl.text = desc_txt
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI_THEME.style_label(dl, 10, UI_THEME.INK_PRIMARY if unlocked else UI_THEME.INK_MUTED)
	vb.add_child(dl)
	_content_vb.add_child(card)
	UI_THEME.apply_touch_scroll_filters(_content_vb)
