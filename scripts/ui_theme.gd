class_name UITheme
extends Object
## Shared AAA Scribble-Ink UI Design System: unified palettes, StyleBoxes,
## typography helpers, and responsive micro-interaction tweens.

const FONT_MAIN: Font = preload("res://fonts/EightBitDragon-anqx.ttf")
const BTN_BASE_STYLE: StyleBox = preload("res://resources/button_style.tres")

const PAPER_BG := Color("#E2E5E8")
const PAPER_CARD := Color("#F4F1EA")
const INK_PRIMARY := Color("#1C1E26")
const INK_MUTED := Color("#555B6E")
const RULED_LINE := Color("#A8C0D6")
const RED_MARGIN := Color("#D9383A")
const HIGHLIGHT_GOLD := Color("#F4D03F")
const COBALT_INK := Color("#2D6CDF")
const PURPLE_MARKER := Color("#7B4AE2")
const HARD_SHADOW := Color(0.11, 0.12, 0.15, 0.85)

# Legacy aliases preserved for existing callers
const COL_INK_DARK := INK_PRIMARY
const COL_PARCHMENT := Color(0.95, 0.93, 0.88, 0.97)
const COL_PARCHMENT_CARD := PAPER_CARD
const COL_SLATE_CARD := Color(0.13, 0.15, 0.20, 0.94)
const COL_GOLD := HIGHLIGHT_GOLD
const COL_CYAN := Color(0.32, 0.92, 1.0, 1.0)
const COL_EMERALD := Color(0.32, 0.90, 0.50, 1.0)
const COL_CRIMSON := RED_MARGIN
const COL_MUTED_TEXT := INK_MUTED


static func make_panel_style(
	bg: Color = COL_PARCHMENT,
	border: Color = COL_INK_DARK,
	border_w: int = 3,
	radius: int = 12,
	shadow: int = 6
) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_width_left = border_w
	st.border_width_top = border_w
	st.border_width_right = border_w
	st.border_width_bottom = border_w
	st.border_color = border
	st.corner_radius_top_left = radius
	st.corner_radius_top_right = radius
	st.corner_radius_bottom_right = radius
	st.corner_radius_bottom_left = radius
	if shadow > 0:
		st.shadow_color = HARD_SHADOW
		st.shadow_size = mini(shadow, 2)
		st.shadow_offset = Vector2(3.0, 4.0)
	return st


static func make_button_style(
	bg: Color,
	border: Color = INK_PRIMARY,
	border_w: int = 2,
	radius: int = 8,
	shadow: int = 1
) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_width_left = border_w
	st.border_width_top = border_w
	st.border_width_right = border_w
	st.border_width_bottom = border_w + 2
	st.border_color = border
	st.corner_radius_top_left = radius
	st.corner_radius_top_right = radius
	st.corner_radius_bottom_right = radius
	st.corner_radius_bottom_left = radius
	if shadow > 0:
		st.shadow_color = HARD_SHADOW
		st.shadow_size = shadow
		st.shadow_offset = Vector2(2.0, 3.0)
	return st


static func make_primary_button_style() -> StyleBoxFlat:
	return make_button_style(HIGHLIGHT_GOLD, INK_PRIMARY, 3, 8, 1)


static func make_secondary_button_style() -> StyleBoxFlat:
	return make_button_style(PAPER_CARD, INK_PRIMARY, 2, 8, 1)


static func make_danger_button_style() -> StyleBoxFlat:
	return make_button_style(RED_MARGIN, INK_PRIMARY, 2, 8, 1)


static func make_index_card_style(border_col: Color = INK_PRIMARY) -> StyleBoxFlat:
	return make_panel_style(PAPER_CARD, border_col, 3, 10, 2)


static func make_sticky_note_style() -> StyleBoxFlat:
	return make_panel_style(Color(0.99, 0.92, 0.56, 0.98), INK_PRIMARY, 2, 6, 2)


static func style_primary_button(btn: Button, font_size: int = 15) -> void:
	style_button(
		btn,
		HIGHLIGHT_GOLD,
		Color(0.99, 0.89, 0.42, 1.0),
		Color(0.84, 0.68, 0.16, 1.0),
		INK_PRIMARY,
		font_size,
		INK_PRIMARY
	)


static func style_secondary_button(btn: Button, font_size: int = 13) -> void:
	style_button(
		btn,
		PAPER_CARD,
		Color(0.99, 0.97, 0.92, 1.0),
		Color(0.85, 0.82, 0.76, 1.0),
		INK_PRIMARY,
		font_size,
		INK_PRIMARY
	)


static func style_danger_button(btn: Button, font_size: int = 13) -> void:
	style_button(
		btn,
		RED_MARGIN,
		Color(0.92, 0.30, 0.31, 1.0),
		Color(0.70, 0.16, 0.18, 1.0),
		Color.WHITE,
		font_size,
		INK_PRIMARY
	)


static func style_button(
	btn: Button,
	base_bg: Color = Color(0.97, 0.95, 0.90, 1.0),
	hover_bg: Color = Color(1.0, 0.97, 0.85, 1.0),
	press_bg: Color = Color(0.86, 0.82, 0.72, 1.0),
	font_col: Color = COL_INK_DARK,
	font_size: int = 13,
	border_col: Color = COL_INK_DARK
) -> void:
	if not is_instance_valid(btn):
		return
	btn.add_theme_font_override("font", FONT_MAIN)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", font_col)
	btn.add_theme_color_override("font_pressed_color", font_col)
	btn.add_theme_color_override("font_focus_color", font_col)
	btn.add_theme_color_override("font_disabled_color", Color(font_col.r, font_col.g, font_col.b, 0.45))
	btn.add_theme_stylebox_override("normal", make_button_style(base_bg, border_col))
	btn.add_theme_stylebox_override("hover", make_button_style(hover_bg, border_col))
	btn.add_theme_stylebox_override("pressed", make_button_style(press_bg, border_col, 2, 8))
	btn.add_theme_stylebox_override("focus", make_button_style(hover_bg, COL_GOLD, 3, 8))
	btn.add_theme_stylebox_override("disabled", make_button_style(Color(base_bg.r * 0.8, base_bg.g * 0.8, base_bg.b * 0.8, 0.55), Color(border_col.r, border_col.g, border_col.b, 0.45)))
	attach_button_juice(btn)


static func attach_button_juice(btn: BaseButton) -> void:
	if not is_instance_valid(btn) or btn.has_meta("_ui_juiced"):
		return
	btn.set_meta("_ui_juiced", true)
	btn.mouse_entered.connect(func() -> void:
		if btn.disabled or not btn.is_inside_tree():
			return
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(btn, "scale", Vector2(1.03, 1.03), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func() -> void:
		if not btn.is_inside_tree():
			return
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.08)
	)
	btn.button_down.connect(func() -> void:
		if btn.disabled or not btn.is_inside_tree():
			return
		btn.pivot_offset = btn.size * 0.5
		var am := btn.get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_button_click"):
			am.call("play_button_click")
		var tw := btn.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(btn, "scale", Vector2(0.94, 0.94), 0.04)
	)
	btn.button_up.connect(func() -> void:
		if not btn.is_inside_tree():
			return
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(btn, "scale", Vector2(1.03, 1.03), 0.04).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.04).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	)


static func apply_safe_area_margins(control: Control, base_pad: int = 0) -> void:
	if not is_instance_valid(control):
		return
	var left_pad := base_pad
	var top_pad := base_pad
	var right_pad := base_pad
	var bottom_pad := base_pad

	var win_size := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if win_size.x > 0 and win_size.y > 0 and safe.size.x > 0 and safe.size.y > 0:
		var vp_size := control.get_viewport_rect().size
		if vp_size.x <= 0.0 or vp_size.y <= 0.0:
			vp_size = Vector2(1152.0, 648.0)
		var sx := vp_size.x / float(win_size.x)
		var sy := vp_size.y / float(win_size.y)
		left_pad = maxi(left_pad, roundi(float(safe.position.x) * sx) + base_pad)
		top_pad = maxi(top_pad, roundi(float(safe.position.y) * sy) + base_pad)
		var raw_right := maxi(win_size.x - (safe.position.x + safe.size.x), 0)
		var raw_bottom := maxi(win_size.y - (safe.position.y + safe.size.y), 0)
		right_pad = maxi(right_pad, roundi(float(raw_right) * sx) + base_pad)
		bottom_pad = maxi(bottom_pad, roundi(float(raw_bottom) * sy) + base_pad)

	if control is MarginContainer:
		control.add_theme_constant_override("margin_left", left_pad)
		control.add_theme_constant_override("margin_top", top_pad)
		control.add_theme_constant_override("margin_right", right_pad)
		control.add_theme_constant_override("margin_bottom", bottom_pad)
	else:
		control.offset_left = float(left_pad)
		control.offset_top = float(top_pad)
		control.offset_right = -float(right_pad)
		control.offset_bottom = -float(bottom_pad)


static func configure_touch_scroll(scroll: ScrollContainer, deadzone: int = 20) -> void:
	if not is_instance_valid(scroll):
		return
	scroll.scroll_deadzone = maxi(deadzone, 16)
	scroll.follow_focus = false
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	apply_touch_scroll_filters(scroll)


static func apply_touch_scroll_filters(root: Control) -> void:
	if not is_instance_valid(root):
		return
	for ch in root.get_children():
		if not (ch is Control):
			continue
		var ctrl := ch as Control
		if ctrl is BaseButton:
			var bb := ctrl as BaseButton
			bb.mouse_filter = Control.MOUSE_FILTER_PASS
			bb.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
		elif ctrl is HSlider or ctrl is VSlider or ctrl is LineEdit:
			ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
		elif not (ctrl is ScrollContainer):
			ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		apply_touch_scroll_filters(ctrl)


static func style_label(
	lbl: Label,
	size: int = 13,
	color: Color = COL_INK_DARK,
	outline_color: Color = Color(0, 0, 0, 0),
	outline_size: int = 0
) -> void:
	if not is_instance_valid(lbl):
		return
	lbl.add_theme_font_override("font", FONT_MAIN)
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	if outline_size > 0:
		lbl.add_theme_color_override("font_outline_color", outline_color)
		lbl.add_theme_constant_override("outline_size", outline_size)


static func style_progress_bar(
	bar: ProgressBar,
	fill_color: Color,
	bg_color: Color = Color(0.12, 0.14, 0.18, 0.85),
	radius: int = 6
) -> StyleBoxFlat:
	var bg := StyleBoxFlat.new()
	bg.bg_color = bg_color
	bg.border_width_left = 2
	bg.border_width_top = 2
	bg.border_width_right = 2
	bg.border_width_bottom = 2
	bg.border_color = COL_INK_DARK
	bg.corner_radius_top_left = radius
	bg.corner_radius_top_right = radius
	bg.corner_radius_bottom_right = radius
	bg.corner_radius_bottom_left = radius

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.corner_radius_top_left = maxi(radius - 1, 2)
	fill.corner_radius_top_right = maxi(radius - 1, 2)
	fill.corner_radius_bottom_right = maxi(radius - 1, 2)
	fill.corner_radius_bottom_left = maxi(radius - 1, 2)

	if is_instance_valid(bar):
		bar.add_theme_stylebox_override("background", bg)
		bar.add_theme_stylebox_override("fill", fill)
	return fill


static func pop_in(ctrl: Control, duration: float = 0.20, delay: float = 0.0) -> void:
	if not is_instance_valid(ctrl) or not ctrl.is_inside_tree():
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	ctrl.modulate.a = 0.0
	ctrl.scale = Vector2(0.92, 0.92)
	var tw := ctrl.create_tween().set_parallel(true)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(ctrl, "modulate:a", 1.0, duration).set_delay(delay)
	tw.tween_property(ctrl, "scale", Vector2.ONE, duration).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
