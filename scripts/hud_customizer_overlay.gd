extends CanvasLayer
## Full-screen AAA drag-and-drop HUD Control Customizer (Living Spiral Notebook style).

signal closed(saved: bool)

const UI_THEME := preload("res://scripts/ui_theme.gd")
const HUD_LAYOUT := preload("res://scripts/hud_layout_data.gd")

var _slot: int = 1
var _grid_snap: bool = true
var _layout: Dictionary = {}
var _initial_layout: Dictionary = {}
var _undo_stack: Array[Dictionary] = []
var _redo_stack: Array[Dictionary] = []
var _selected_id: String = "btn_attack"
var _drag_id: String = ""
var _drag_touch_idx: int = -1
var _drag_offset: Vector2 = Vector2.ZERO
var _dirty: bool = false
var _inspector_at_top: bool = false

var _guide_canvas: Control = null
var _proxy_layer: Control = null
var _proxies: Dictionary = {}
var _overlap_ids: Dictionary = {}

var _top_bar: PanelContainer = null
var _slot_btns: Dictionary = {}
var _btn_undo: Button = null
var _btn_redo: Button = null

var _inspector_bar: PanelContainer = null
var _insp_title: Label = null
var _insp_overlap: Label = null
var _sld_scale: HSlider = null
var _lbl_scale: Label = null
var _sld_opacity: HSlider = null
var _lbl_opacity: Label = null
var _btn_grid: Button = null
var _btn_vis: Button = null

var _confirm_modal: PanelContainer = null
var _confirm_lbl: Label = null
var _confirm_action: String = ""


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_load_slot(SaveManager.get_active_hud_slot() if SaveManager != null else 1)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("back") or (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		_on_cancel_pressed()


func _build_ui() -> void:
	var scrim := ColorRect.new()
	scrim.name = "Scrim"
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.11, 0.12, 0.15, 0.58)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(scrim)

	_guide_canvas = Control.new()
	_guide_canvas.name = "GuideCanvas"
	_guide_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_guide_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guide_canvas.draw.connect(_on_guide_draw)
	add_child(_guide_canvas)

	_proxy_layer = Control.new()
	_proxy_layer.name = "ProxyLayer"
	_proxy_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_proxy_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_proxy_layer)

	for cid in HUD_LAYOUT.CONTROLS.keys():
		var meta: Dictionary = HUD_LAYOUT.CONTROLS[cid]
		var px := _create_proxy(cid, meta)
		_proxy_layer.add_child(px)
		_proxies[cid] = px

	_build_top_bar()
	_build_inspector_bar()
	_build_confirm_modal()


func _create_proxy(cid: String, meta: Dictionary) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = "Proxy_" + cid
	var sz: Vector2 = meta["base_size"]
	p.size = sz
	p.custom_minimum_size = sz
	p.pivot_offset = sz * 0.5
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(Color(0.957, 0.945, 0.918, 0.92), UI_THEME.INK_PRIMARY, 2, 10, 1))

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(vb)

	var ic := TextureRect.new()
	ic.custom_minimum_size = Vector2(minf(sz.x * 0.45, 34.0), minf(sz.y * 0.45, 34.0))
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture = load(String(meta["icon"])) as Texture2D
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(ic)

	var lbl := Label.new()
	lbl.text = String(meta["label"])
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI_THEME.style_label(lbl, 9, UI_THEME.INK_PRIMARY)
	vb.add_child(lbl)

	p.gui_input.connect(func(ev: InputEvent) -> void: _on_proxy_gui_input(cid, ev))
	return p


func _build_top_bar() -> void:
	_top_bar = PanelContainer.new()
	_top_bar.name = "TopBar"
	_top_bar.anchor_left = 0.5
	_top_bar.anchor_right = 0.5
	_top_bar.offset_left = -460.0
	_top_bar.offset_right = 460.0
	_top_bar.offset_top = 10.0
	_top_bar.offset_bottom = 58.0
	_top_bar.add_theme_stylebox_override("panel", UI_THEME.make_index_card_style(UI_THEME.INK_PRIMARY))
	add_child(_top_bar)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	_top_bar.add_child(hb)

	for s in [1, 2, 3]:
		var sb := Button.new()
		sb.text = "L%d" % s
		sb.custom_minimum_size = Vector2(38.0, 32.0)
		UI_THEME.style_secondary_button(sb, 11)
		var slot_idx: int = int(s)
		sb.pressed.connect(func() -> void: _load_slot(slot_idx))
		hb.add_child(sb)
		_slot_btns[s] = sb

	for p_def in [{"id": "2_thumb", "lbl": "2-THUMB"}, {"id": "3_claw", "lbl": "3-CLAW"}, {"id": "left_handed", "lbl": "LEFTY"}]:
		var pb := Button.new()
		pb.text = String(p_def["lbl"])
		pb.custom_minimum_size = Vector2(68.0, 32.0)
		UI_THEME.style_secondary_button(pb, 10)
		var pid := String(p_def["id"])
		pb.pressed.connect(func() -> void: _apply_preset(pid))
		hb.add_child(pb)

	_btn_undo = Button.new()
	_btn_undo.text = "UNDO"
	_btn_undo.custom_minimum_size = Vector2(56.0, 32.0)
	UI_THEME.style_secondary_button(_btn_undo, 10)
	_btn_undo.pressed.connect(_undo)
	hb.add_child(_btn_undo)

	_btn_redo = Button.new()
	_btn_redo.text = "REDO"
	_btn_redo.custom_minimum_size = Vector2(56.0, 32.0)
	UI_THEME.style_secondary_button(_btn_redo, 10)
	_btn_redo.pressed.connect(_redo)
	hb.add_child(_btn_redo)

	var rst := Button.new()
	rst.text = "RESET"
	rst.custom_minimum_size = Vector2(58.0, 32.0)
	UI_THEME.style_danger_button(rst, 10)
	rst.pressed.connect(func() -> void: _open_confirm("reset_all", "RESET ALL CONTROLS TO DEFAULT?"))
	hb.add_child(rst)

	var cancel := Button.new()
	cancel.text = "CANCEL"
	cancel.custom_minimum_size = Vector2(68.0, 32.0)
	UI_THEME.style_secondary_button(cancel, 10)
	cancel.pressed.connect(_on_cancel_pressed)
	hb.add_child(cancel)

	var save_b := Button.new()
	save_b.name = "SaveApplyButton"
	save_b.text = "SAVE & APPLY"
	save_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_b.custom_minimum_size = Vector2(115.0, 32.0)
	UI_THEME.style_primary_button(save_b, 11)
	save_b.pressed.connect(_on_save_pressed)
	hb.add_child(save_b)


func _build_inspector_bar() -> void:
	_inspector_bar = PanelContainer.new()
	_inspector_bar.name = "InspectorBar"
	_inspector_bar.anchor_left = 0.5
	_inspector_bar.anchor_right = 0.5
	_inspector_bar.anchor_top = 1.0
	_inspector_bar.anchor_bottom = 1.0
	_inspector_bar.offset_left = -450.0
	_inspector_bar.offset_right = 450.0
	_inspector_bar.offset_top = -94.0
	_inspector_bar.offset_bottom = -12.0
	_inspector_bar.add_theme_stylebox_override("panel", UI_THEME.make_index_card_style(UI_THEME.INK_PRIMARY))
	add_child(_inspector_bar)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_inspector_bar.add_child(hb)

	var left_vb := VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(110.0, 0.0)
	hb.add_child(left_vb)
	_insp_title = Label.new()
	UI_THEME.style_label(_insp_title, 12, UI_THEME.COBALT_INK)
	left_vb.add_child(_insp_title)
	_insp_overlap = Label.new()
	_insp_overlap.text = "OVERLAP!"
	UI_THEME.style_label(_insp_overlap, 10, UI_THEME.RED_MARGIN)
	_insp_overlap.visible = false
	left_vb.add_child(_insp_overlap)

	var s_vb := VBoxContainer.new()
	s_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(s_vb)
	_lbl_scale = Label.new()
	UI_THEME.style_label(_lbl_scale, 10, UI_THEME.INK_PRIMARY)
	s_vb.add_child(_lbl_scale)
	_sld_scale = HSlider.new()
	_sld_scale.min_value = 0.65
	_sld_scale.max_value = 1.60
	_sld_scale.step = 0.05
	_sld_scale.value_changed.connect(_on_scale_changed)
	s_vb.add_child(_sld_scale)

	var o_vb := VBoxContainer.new()
	o_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(o_vb)
	_lbl_opacity = Label.new()
	UI_THEME.style_label(_lbl_opacity, 10, UI_THEME.INK_PRIMARY)
	o_vb.add_child(_lbl_opacity)
	_sld_opacity = HSlider.new()
	_sld_opacity.min_value = 0.25
	_sld_opacity.max_value = 1.0
	_sld_opacity.step = 0.05
	_sld_opacity.value_changed.connect(_on_opacity_changed)
	o_vb.add_child(_sld_opacity)

	# 4-way 2px micro-nudge pad
	for n_def in [{"t": "<", "d": Vector2(-2, 0)}, {"t": "^", "d": Vector2(0, -2)}, {"t": "v", "d": Vector2(0, 2)}, {"t": ">", "d": Vector2(2, 0)}]:
		var nb := Button.new()
		nb.text = String(n_def["t"])
		nb.custom_minimum_size = Vector2(30.0, 32.0)
		UI_THEME.style_secondary_button(nb, 11)
		var dv: Vector2 = n_def["d"]
		nb.pressed.connect(func() -> void: _nudge_selected(dv))
		hb.add_child(nb)

	_btn_grid = Button.new()
	_btn_grid.text = "GRID:ON"
	_btn_grid.custom_minimum_size = Vector2(72.0, 32.0)
	UI_THEME.style_secondary_button(_btn_grid, 10)
	_btn_grid.pressed.connect(_toggle_grid)
	hb.add_child(_btn_grid)

	_btn_vis = Button.new()
	_btn_vis.text = "SHOW"
	_btn_vis.custom_minimum_size = Vector2(58.0, 32.0)
	UI_THEME.style_secondary_button(_btn_vis, 10)
	_btn_vis.pressed.connect(_toggle_selected_visibility)
	hb.add_child(_btn_vis)

	var rst_one := Button.new()
	rst_one.text = "RST BTN"
	rst_one.custom_minimum_size = Vector2(68.0, 32.0)
	UI_THEME.style_secondary_button(rst_one, 10)
	rst_one.pressed.connect(_reset_selected)
	hb.add_child(rst_one)


func _build_confirm_modal() -> void:
	_confirm_modal = PanelContainer.new()
	_confirm_modal.set_anchors_preset(Control.PRESET_CENTER)
	_confirm_modal.offset_left = -210.0
	_confirm_modal.offset_right = 210.0
	_confirm_modal.offset_top = -85.0
	_confirm_modal.offset_bottom = 85.0
	_confirm_modal.visible = false
	_confirm_modal.add_theme_stylebox_override("panel", UI_THEME.make_index_card_style(UI_THEME.RED_MARGIN))
	add_child(_confirm_modal)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	_confirm_modal.add_child(vb)

	_confirm_lbl = Label.new()
	_confirm_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI_THEME.style_label(_confirm_lbl, 13, UI_THEME.INK_PRIMARY)
	vb.add_child(_confirm_lbl)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 16)
	vb.add_child(hb)

	var yes_b := Button.new()
	yes_b.text = "CONFIRM"
	yes_b.custom_minimum_size = Vector2(110.0, 36.0)
	UI_THEME.style_danger_button(yes_b, 12)
	yes_b.pressed.connect(_on_confirm_yes)
	hb.add_child(yes_b)

	var no_b := Button.new()
	no_b.text = "BACK"
	no_b.custom_minimum_size = Vector2(110.0, 36.0)
	UI_THEME.style_secondary_button(no_b, 12)
	no_b.pressed.connect(func() -> void: _confirm_modal.visible = false)
	hb.add_child(no_b)


func _load_slot(slot_idx: int) -> void:
	_slot = clampi(slot_idx, 1, 3)
	var sv := get_node_or_null("/root/SaveManager")
	_layout = sv.call("get_hud_layout", _slot) if sv != null and sv.has_method("get_hud_layout") else HUD_LAYOUT.get_preset("2_thumb")
	_grid_snap = bool(sv.call("get_hud_grid_snap")) if sv != null and sv.has_method("get_hud_grid_snap") else true
	_initial_layout = _layout.duplicate(true)
	_undo_stack.clear()
	_redo_stack.clear()
	_dirty = false
	_refresh_all()


func _push_undo() -> void:
	_undo_stack.append(_layout.duplicate(true))
	if _undo_stack.size() > 15:
		_undo_stack.pop_front()
	_redo_stack.clear()
	_dirty = true


func _undo() -> void:
	if _undo_stack.is_empty():
		return
	_redo_stack.append(_layout.duplicate(true))
	_layout = _undo_stack.pop_back()
	_dirty = true
	_refresh_all()


func _redo() -> void:
	if _redo_stack.is_empty():
		return
	_undo_stack.append(_layout.duplicate(true))
	_layout = _redo_stack.pop_back()
	_dirty = true
	_refresh_all()


func _apply_preset(preset_id: String) -> void:
	_push_undo()
	_layout = HUD_LAYOUT.get_preset(preset_id)
	_refresh_all()


func _on_proxy_gui_input(cid: String, ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		var st := ev as InputEventScreenTouch
		get_viewport().set_input_as_handled()
		if st.pressed:
			if _drag_touch_idx == -1:
				_drag_touch_idx = st.index
				_begin_drag(cid, st.position)
		elif st.index == _drag_touch_idx:
			_end_drag()
	elif ev is InputEventScreenDrag:
		var sd := ev as InputEventScreenDrag
		get_viewport().set_input_as_handled()
		if sd.index == _drag_touch_idx and _drag_id == cid:
			_update_drag(sd.position)
	elif ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			get_viewport().set_input_as_handled()
			if mb.pressed:
				_drag_touch_idx = -2
				_begin_drag(cid, mb.global_position)
			elif _drag_touch_idx == -2:
				_end_drag()
	elif ev is InputEventMouseMotion and _drag_touch_idx == -2 and _drag_id == cid:
		get_viewport().set_input_as_handled()
		_update_drag((ev as InputEventMouseMotion).global_position)


func _begin_drag(cid: String, ptr_global: Vector2) -> void:
	_selected_id = cid
	_drag_id = cid
	_push_undo()
	var px := _proxies[cid] as Control
	var center := px.position + px.size * 0.5
	_drag_offset = center - ptr_global
	_refresh_inspector()
	_dock_inspector_away_from(center.y)
	_guide_canvas.queue_redraw()


func _update_drag(ptr_global: Vector2) -> void:
	if _drag_id.is_empty():
		return
	var vp := get_viewport().get_visible_rect().size
	var safe := HUD_LAYOUT.get_safe_area_rect(vp)
	var target := ptr_global + _drag_offset
	if _grid_snap:
		target = Vector2(roundf(target.x / 24.0) * 24.0, roundf(target.y / 24.0) * 24.0)
	var entry: Dictionary = _layout[_drag_id]
	var sz: Vector2 = HUD_LAYOUT.CONTROLS[_drag_id]["base_size"]
	var norm := HUD_LAYOUT.clamp_to_safe_area(HUD_LAYOUT.screen_to_norm(target, safe), sz, float(entry["scale"]), safe)
	entry["x"] = norm.x
	entry["y"] = norm.y
	_refresh_proxies()
	_dock_inspector_away_from(HUD_LAYOUT.norm_to_screen(norm, safe).y)
	_guide_canvas.queue_redraw()


func _end_drag() -> void:
	_drag_id = ""
	_drag_touch_idx = -1
	_guide_canvas.queue_redraw()


func _dock_inspector_away_from(y_pos: float) -> void:
	if not is_instance_valid(_inspector_bar):
		return
	var vp_h := get_viewport().get_visible_rect().size.y
	var want_top := y_pos > vp_h * 0.56
	if want_top == _inspector_at_top:
		return
	_inspector_at_top = want_top
	var tw := create_tween().set_parallel(true)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if want_top:
		tw.tween_property(_inspector_bar, "anchor_top", 0.0, 0.15)
		tw.tween_property(_inspector_bar, "anchor_bottom", 0.0, 0.15)
		tw.tween_property(_inspector_bar, "offset_top", 64.0, 0.15)
		tw.tween_property(_inspector_bar, "offset_bottom", 146.0, 0.15)
	else:
		tw.tween_property(_inspector_bar, "anchor_top", 1.0, 0.15)
		tw.tween_property(_inspector_bar, "anchor_bottom", 1.0, 0.15)
		tw.tween_property(_inspector_bar, "offset_top", -94.0, 0.15)
		tw.tween_property(_inspector_bar, "offset_bottom", -12.0, 0.15)


func _on_scale_changed(v: float) -> void:
	if not _layout.has(_selected_id):
		return
	_push_undo()
	_layout[_selected_id]["scale"] = clampf(v, float(HUD_LAYOUT.CONTROLS[_selected_id]["min_scale"]), float(HUD_LAYOUT.CONTROLS[_selected_id]["max_scale"]))
	_refresh_all()


func _on_opacity_changed(v: float) -> void:
	if not _layout.has(_selected_id):
		return
	_push_undo()
	_layout[_selected_id]["opacity"] = clampf(v, 0.25, 1.0)
	_refresh_all()


func _nudge_selected(delta_px: Vector2) -> void:
	if not _layout.has(_selected_id):
		return
	_push_undo()
	var vp := get_viewport().get_visible_rect().size
	var safe := HUD_LAYOUT.get_safe_area_rect(vp)
	var entry: Dictionary = _layout[_selected_id]
	var cur := HUD_LAYOUT.norm_to_screen(Vector2(float(entry["x"]), float(entry["y"])), safe) + delta_px
	var norm := HUD_LAYOUT.clamp_to_safe_area(HUD_LAYOUT.screen_to_norm(cur, safe), HUD_LAYOUT.CONTROLS[_selected_id]["base_size"], float(entry["scale"]), safe)
	entry["x"] = norm.x
	entry["y"] = norm.y
	_refresh_all()


func _toggle_grid() -> void:
	_grid_snap = not _grid_snap
	_refresh_inspector()
	_guide_canvas.queue_redraw()


func _toggle_selected_visibility() -> void:
	if not _layout.has(_selected_id) or not bool(HUD_LAYOUT.CONTROLS[_selected_id]["can_hide"]):
		return
	_push_undo()
	_layout[_selected_id]["visible"] = not bool(_layout[_selected_id]["visible"])
	_refresh_all()


func _reset_selected() -> void:
	if not _layout.has(_selected_id):
		return
	_push_undo()
	_layout[_selected_id] = (HUD_LAYOUT.get_preset("2_thumb")[_selected_id] as Dictionary).duplicate()
	_refresh_all()


func _refresh_all() -> void:
	_refresh_proxies()
	_refresh_inspector()
	_refresh_topbar()
	_guide_canvas.queue_redraw()


func _refresh_proxies() -> void:
	var vp := get_viewport().get_visible_rect().size
	var safe := HUD_LAYOUT.get_safe_area_rect(vp)
	var rects := {}
	_overlap_ids.clear()
	for cid in _proxies.keys():
		var px := _proxies[cid] as Control
		var entry: Dictionary = _layout.get(cid, HUD_LAYOUT.get_preset("2_thumb")[cid])
		var sc := float(entry["scale"])
		var pos := HUD_LAYOUT.norm_to_screen(Vector2(float(entry["x"]), float(entry["y"])), safe)
		px.position = pos - px.size * 0.5
		px.scale = Vector2(sc, sc)
		px.modulate.a = float(entry["opacity"]) if bool(entry["visible"]) else 0.25
		rects[cid] = Rect2(pos - (px.size * sc) * 0.5, px.size * sc)

	var keys := rects.keys()
	for i in range(keys.size()):
		for j in range(i + 1, keys.size()):
			var a := String(keys[i])
			var b := String(keys[j])
			if (rects[a] as Rect2).intersects(rects[b] as Rect2):
				_overlap_ids[a] = true
				_overlap_ids[b] = true


func _refresh_inspector() -> void:
	if not _layout.has(_selected_id):
		return
	var meta: Dictionary = HUD_LAYOUT.CONTROLS[_selected_id]
	var entry: Dictionary = _layout[_selected_id]
	_insp_title.text = String(meta["label"])
	_insp_overlap.visible = _overlap_ids.has(_selected_id)
	_sld_scale.min_value = float(meta["min_scale"])
	_sld_scale.max_value = float(meta["max_scale"])
	_sld_scale.set_value_no_signal(float(entry["scale"]))
	_lbl_scale.text = "SCALE: %d%%" % roundi(float(entry["scale"]) * 100.0)
	_sld_opacity.set_value_no_signal(float(entry["opacity"]))
	_lbl_opacity.text = "OPACITY: %d%%" % roundi(float(entry["opacity"]) * 100.0)
	_btn_grid.text = "GRID:ON" if _grid_snap else "GRID:OFF"
	_btn_vis.disabled = not bool(meta["can_hide"])
	_btn_vis.text = "SHOW" if bool(entry["visible"]) else "HIDDEN"


func _refresh_topbar() -> void:
	for s in _slot_btns.keys():
		var b := _slot_btns[s] as Button
		if s == _slot:
			UI_THEME.style_primary_button(b, 11)
		else:
			UI_THEME.style_secondary_button(b, 11)
	if is_instance_valid(_btn_undo):
		_btn_undo.disabled = _undo_stack.is_empty()
	if is_instance_valid(_btn_redo):
		_btn_redo.disabled = _redo_stack.is_empty()


func _on_guide_draw() -> void:
	var vp := get_viewport().get_visible_rect().size
	if _grid_snap:
		var g_col := Color(UI_THEME.RULED_LINE.r, UI_THEME.RULED_LINE.g, UI_THEME.RULED_LINE.b, 0.24)
		for x in range(24, int(vp.x), 24):
			_guide_canvas.draw_line(Vector2(x, 0), Vector2(x, vp.y), g_col, 1.0)
		for y in range(24, int(vp.y), 24):
			_guide_canvas.draw_line(Vector2(0, y), Vector2(vp.x, y), g_col, 1.0)

	if not _drag_id.is_empty() and _proxies.has(_drag_id):
		var px := _proxies[_drag_id] as Control
		var c := px.position + px.size * 0.5
		if absf(c.x - vp.x * 0.5) < 12.0:
			_guide_canvas.draw_dashed_line(Vector2(vp.x * 0.5, 0), Vector2(vp.x * 0.5, vp.y), UI_THEME.COBALT_INK, 2.0, 6.0)
		if absf(c.y - vp.y * 0.5) < 12.0:
			_guide_canvas.draw_dashed_line(Vector2(0, vp.y * 0.5), Vector2(vp.x, vp.y * 0.5), UI_THEME.COBALT_INK, 2.0, 6.0)

	for cid in _proxies.keys():
		var px := _proxies[cid] as Control
		var sc := px.scale.x
		var r := Rect2(px.position + px.size * 0.5 - (px.size * sc) * 0.5, px.size * sc)
		if _overlap_ids.has(cid):
			_guide_canvas.draw_rect(r.grow(3.0), UI_THEME.RED_MARGIN, false, 2.5)
		elif cid == _selected_id:
			_guide_canvas.draw_rect(r.grow(4.0), UI_THEME.COBALT_INK, false, 2.5)


func _on_save_pressed() -> void:
	var sv := get_node_or_null("/root/SaveManager")
	if sv != null:
		if sv.has_method("set_hud_grid_snap"):
			sv.call("set_hud_grid_snap", _grid_snap)
		if sv.has_method("save_hud_layout"):
			sv.call("save_hud_layout", _slot, _layout)
	var scene := get_tree().current_scene
	if is_instance_valid(scene) and scene.has_method("apply_hud_layout"):
		scene.call("apply_hud_layout", _layout)
	closed.emit(true)
	queue_free()


func _on_cancel_pressed() -> void:
	if _dirty:
		_open_confirm("discard", "DISCARD UNSAVED HUD CHANGES?")
	else:
		closed.emit(false)
		queue_free()


func _open_confirm(action_id: String, msg: String) -> void:
	_confirm_action = action_id
	_confirm_lbl.text = msg
	_confirm_modal.visible = true


func _on_confirm_yes() -> void:
	_confirm_modal.visible = false
	if _confirm_action == "reset_all":
		_push_undo()
		_layout = HUD_LAYOUT.get_preset("2_thumb")
		_refresh_all()
	elif _confirm_action == "discard":
		closed.emit(false)
		queue_free()
