class_name UITheme
extends Object
## Shared AAA Scribble-Ink UI Design System: unified palettes, StyleBoxes,
## typography helpers, and responsive micro-interaction tweens.

const FONT_MAIN: Font = preload("res://fonts/EightBitDragon-anqx.ttf")
const BTN_BASE_STYLE: StyleBox = preload("res://resources/button_style.tres")

const COL_INK_DARK := Color(0.11, 0.12, 0.16, 1.0)
const COL_PARCHMENT := Color(0.95, 0.93, 0.88, 0.97)
const COL_PARCHMENT_CARD := Color(0.99, 0.98, 0.95, 0.96)
const COL_SLATE_CARD := Color(0.13, 0.15, 0.20, 0.94)
const COL_GOLD := Color(1.0, 0.82, 0.26, 1.0)
const COL_CYAN := Color(0.32, 0.92, 1.0, 1.0)
const COL_EMERALD := Color(0.32, 0.90, 0.50, 1.0)
const COL_CRIMSON := Color(0.94, 0.30, 0.32, 1.0)
const COL_MUTED_TEXT := Color(0.32, 0.35, 0.41, 1.0)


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
		st.shadow_color = Color(0.03, 0.04, 0.07, 0.36)
		st.shadow_size = shadow
		st.shadow_offset = Vector2(0.0, 4.0)
	return st


static func make_button_style(
	bg: Color,
	border: Color = COL_INK_DARK,
	border_w: int = 2,
	radius: int = 8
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
	return st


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


static func attach_button_juice(btn: Button) -> void:
	if not is_instance_valid(btn) or btn.has_meta("_ui_juiced"):
		return
	btn.set_meta("_ui_juiced", true)
	btn.mouse_entered.connect(func() -> void:
		if btn.disabled or not btn.is_inside_tree():
			return
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(btn, "scale", Vector2(1.03, 1.03), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func() -> void:
		if not btn.is_inside_tree():
			return
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.09)
	)
	btn.button_down.connect(func() -> void:
		if btn.disabled or not btn.is_inside_tree():
			return
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(btn, "scale", Vector2(0.95, 0.95), 0.05)
	)
	btn.button_up.connect(func() -> void:
		if not btn.is_inside_tree():
			return
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)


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
