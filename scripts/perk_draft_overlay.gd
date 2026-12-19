extends CanvasLayer
## Between-floor 3-card roguelite perk selection overlay.

signal perk_selected(perk_id: String)

const PERK_CATALOG := preload("res://scripts/perk_catalog.gd")
const UI_THEME := preload("res://scripts/ui_theme.gd")
const HUD_FONT: Font = preload("res://fonts/EightBitDragon-anqx.ttf")

var _choices: Array[Dictionary] = []
var _chosen: bool = false


func show_choices(owned_perks: Array) -> void:
	layer = 75
	process_mode = Node.PROCESS_MODE_ALWAYS
	var js := get_tree().get_first_node_in_group("joystick")
	if is_instance_valid(js) and js.has_method("reset_touch_state"):
		js.call("reset_touch_state")
	_choices = PERK_CATALOG.pick_three_perks(owned_perks)
	_build_ui()
	get_tree().paused = true


func _unhandled_input(event: InputEvent) -> void:
	if _chosen or _choices.is_empty():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		var idx := -1
		if kev.keycode == KEY_1:
			idx = 0
		elif kev.keycode == KEY_2:
			idx = 1
		elif kev.keycode == KEY_3:
			idx = 2
		if idx >= 0 and idx < _choices.size():
			get_viewport().set_input_as_handled()
			_choose_perk(String(_choices[idx]["id"]))


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.04, 0.05, 0.08, 0.72)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(center)

	var outer_vb := VBoxContainer.new()
	outer_vb.add_theme_constant_override("separation", 18)
	center.add_child(outer_vb)

	var title := Label.new()
	title.text = "CHOOSE AN UPGRADE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", HUD_FONT)
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(1.0, 0.9, 0.35, 1.0))
	title.add_theme_color_override("font_outline_color", Color(0.08, 0.08, 0.1, 1.0))
	title.add_theme_constant_override("outline_size", 5)
	outer_vb.add_child(title)

	var cards_row := HBoxContainer.new()
	cards_row.add_theme_constant_override("separation", 16)
	outer_vb.add_child(cards_row)

	var tilts := [-2.0, 0.0, 2.0]
	for i in range(_choices.size()):
		var p: Dictionary = _choices[i]
		var card := _create_perk_card(p, i + 1)
		cards_row.add_child(card)
		card.pivot_offset = card.custom_minimum_size * 0.5
		card.rotation_degrees = tilts[i % tilts.size()]
		UI_THEME.pop_in(card, 0.22, float(i) * 0.06)


func _create_perk_card(perk: Dictionary, key_num: int) -> Control:
	var pid := String(perk["id"])
	var accent: Color = perk["color"]

	var panel := PanelContainer.new()
	panel.name = "PerkCard_" + pid
	panel.custom_minimum_size = Vector2(225, 280)
	panel.add_theme_stylebox_override("panel", UI_THEME.make_index_card_style(UI_THEME.INK_PRIMARY))

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	margin.add_child(vb)

	# Highlighter-streak rarity bar across top of index card
	var rarity_bar := ColorRect.new()
	rarity_bar.custom_minimum_size = Vector2(0.0, 8.0)
	rarity_bar.color = accent
	vb.add_child(rarity_bar)

	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(64, 64)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = load(String(perk["icon"])) as Texture2D
	vb.add_child(icon)

	var name_lbl := Label.new()
	name_lbl.text = String(perk["title"])
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI_THEME.style_label(name_lbl, 16, UI_THEME.INK_PRIMARY)
	vb.add_child(name_lbl)

	var rule_div := ColorRect.new()
	rule_div.custom_minimum_size = Vector2(0.0, 2.0)
	rule_div.color = UI_THEME.RULED_LINE
	vb.add_child(rule_div)

	var desc_lbl := Label.new()
	desc_lbl.text = String(perk["desc"])
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UI_THEME.style_label(desc_lbl, 11, UI_THEME.INK_MUTED)
	vb.add_child(desc_lbl)

	var pick_btn := Button.new()
	pick_btn.text = "PICK [%d]" % key_num
	pick_btn.custom_minimum_size = Vector2(0, 40)
	UI_THEME.style_button(pick_btn, UI_THEME.HIGHLIGHT_GOLD, accent.lightened(0.18), accent.darkened(0.15), UI_THEME.INK_PRIMARY, 13, UI_THEME.INK_PRIMARY)
	pick_btn.pressed.connect(func() -> void: _choose_perk(pid))
	vb.add_child(pick_btn)

	return panel


func _choose_perk(perk_id: String) -> void:
	if _chosen:
		return
	_chosen = true
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_level_clear_fanfare"):
		am.call("play_level_clear_fanfare")
	get_tree().paused = false
	perk_selected.emit(perk_id)
	queue_free()
