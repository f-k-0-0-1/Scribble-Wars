
extends CanvasLayer

signal joystick_moved(direction: Vector2)
signal sword_pressed
signal attack_held_started
signal attack_held_released
signal shield_pressed
signal shield_released
signal dash_pressed
signal swap_pressed
signal ink_burst_pressed

@export var max_distance: float = 50.0

@onready var left_touch_zone: Control = $LeftTouchZone
@onready var base: Control = $LeftTouchZone/Base
@onready var tip: Control = $LeftTouchZone/Base/Tip
@onready var sword_button: TextureButton = $SwordButton
@onready var action_label: Label = get_node_or_null("SwordButton/ActionLabel") as Label
@onready var shield_button: TextureButton = $ShieldButton
@onready var dash_button: TextureButton = get_node_or_null("DashButton") as TextureButton
@onready var swap_button: TextureButton = get_node_or_null("SwapButton") as TextureButton

const MOUSE_TOUCH_INDEX: int = -2
const UI_THEME := preload("res://scripts/ui_theme.gd")
const HUD_LAYOUT := preload("res://scripts/hud_layout_data.gd")
const BURST_ICON_TEX: Texture2D = preload("res://assets/PNG/other (128px)/effect_blastLarge.png")
const RING_BACK_TEX: Texture2D = preload("res://assets/VirtualJoystickPack/JoystickSplitted.png")

var touch_index: int = -1
var joystick_dir: Vector2 = Vector2.ZERO
var _attack_tint: Color = Color.WHITE
var _attack_ready: bool = true
var _attack_btn_tween: Tween = null
var _user_touch_scale: float = 1.0
var _user_touch_opacity: float = 0.85
var ink_burst_button: TextureButton = null
var _ink_burst_label: Label = null


func _ready() -> void:
	add_to_group("joystick")

	base.visible = false
	tip.visible = false

	left_touch_zone.mouse_filter = Control.MOUSE_FILTER_STOP

	# Connect mobile combat buttons.
	sword_button.button_down.connect(_on_sword_down)
	sword_button.button_up.connect(_on_sword_up)
	shield_button.button_down.connect(_on_shield_pressed)
	shield_button.button_up.connect(_on_shield_released)
	if is_instance_valid(dash_button):
		dash_button.pressed.connect(_on_dash_pressed)
	if is_instance_valid(swap_button):
		swap_button.pressed.connect(_on_swap_pressed)

	var sv := get_node_or_null("/root/SaveManager")
	if sv != null:
		var sc := float(sv.get("touch_scale")) if sv.get("touch_scale") != null else 1.0
		var op := float(sv.get("touch_opacity")) if sv.get("touch_opacity") != null else 0.85
		apply_touch_settings(sc, op)
	_apply_safe_area_to_touch_arc()
	_setup_ink_burst_touch_button()
	if is_instance_valid(action_label):
		UITheme.style_label(action_label, 13, UI_THEME.PAPER_CARD, UI_THEME.INK_PRIMARY, 4) if false else UITheme.style_label(action_label, 13, UITheme.PAPER_CARD, UITheme.INK_PRIMARY, 4)
	if sv != null and sv.has_method("get_hud_layout") and sv.has_method("get_active_hud_slot"):
		var slots_dict: Variant = sv.get("hud_slots")
		var active_k := str(sv.call("get_active_hud_slot"))
		if slots_dict is Dictionary and (slots_dict as Dictionary).has(active_k):
			apply_hud_layout(sv.call("get_hud_layout"))
	if get_viewport() != null and not get_viewport().size_changed.is_connected(_on_viewport_resized_hud):
		get_viewport().size_changed.connect(_on_viewport_resized_hud)


func _on_viewport_resized_hud() -> void:
	var sv := get_node_or_null("/root/SaveManager")
	if sv != null and sv.has_method("get_hud_layout") and sv.has_method("get_active_hud_slot"):
		var slots_dict: Variant = sv.get("hud_slots")
		var active_k := str(sv.call("get_active_hud_slot"))
		if slots_dict is Dictionary and (slots_dict as Dictionary).has(active_k):
			apply_hud_layout(sv.call("get_hud_layout"))


func apply_hud_layout(layout: Dictionary) -> void:
	var vp := get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1152.0, 648.0)
	var safe := HUD_LAYOUT.get_safe_area_rect(vp)
	var clean := HUD_LAYOUT.sanitize_layout(layout)

	var map_nodes := {
		"btn_attack": sword_button,
		"btn_dash": dash_button,
		"btn_block": shield_button,
		"btn_swap": swap_button,
		"btn_ink_burst": ink_burst_button,
	}
	for cid in map_nodes.keys():
		var ctrl := map_nodes[cid] as Control
		if not is_instance_valid(ctrl):
			continue
		var cfg: Dictionary = clean.get(cid, {})
		var sc := float(cfg.get("scale", 1.0)) * _user_touch_scale
		var op := float(cfg.get("opacity", 0.85))
		var vis := bool(cfg.get("visible", true))
		var c_pos := HUD_LAYOUT.norm_to_screen(Vector2(float(cfg.get("x", 0.5)), float(cfg.get("y", 0.5))), safe)
		ctrl.set_anchors_preset(Control.PRESET_TOP_LEFT)
		var sz := ctrl.size if ctrl.size.x > 1.0 else (HUD_LAYOUT.CONTROLS[cid]["base_size"] as Vector2)
		ctrl.position = c_pos - sz * 0.5
		ctrl.pivot_offset = sz * 0.5
		ctrl.scale = Vector2(sc, sc)
		ctrl.modulate.a = op
		ctrl.visible = vis

	if is_instance_valid(base) and clean.has("move_joystick"):
		var jcfg: Dictionary = clean["move_joystick"]
		var jsc := float(jcfg.get("scale", 1.0)) * _user_touch_scale
		base.pivot_offset = base.size * 0.5
		base.scale = Vector2(jsc, jsc)
		base.modulate.a = float(jcfg.get("opacity", 0.85))
		if is_instance_valid(left_touch_zone):
			left_touch_zone.modulate.a = float(jcfg.get("opacity", 0.85))
			var jpos := HUD_LAYOUT.norm_to_screen(Vector2(float(jcfg.get("x", 0.14)), float(jcfg.get("y", 0.76))), safe)
			base.global_position = jpos - base.size * 0.5


func _setup_ink_burst_touch_button() -> void:
	if is_instance_valid(ink_burst_button):
		return
	ink_burst_button = TextureButton.new()
	ink_burst_button.name = "InkBurstButton"
	ink_burst_button.focus_mode = Control.FOCUS_NONE
	ink_burst_button.anchor_left = 1.0
	ink_burst_button.anchor_top = 1.0
	ink_burst_button.anchor_right = 1.0
	ink_burst_button.anchor_bottom = 1.0
	ink_burst_button.offset_left = -102.0
	ink_burst_button.offset_top = -328.0
	ink_burst_button.offset_right = -22.0
	ink_burst_button.offset_bottom = -248.0
	ink_burst_button.pivot_offset = Vector2(40.0, 40.0)
	ink_burst_button.texture_normal = BURST_ICON_TEX
	ink_burst_button.ignore_texture_size = true
	ink_burst_button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	ink_burst_button.disabled = true

	var ring := TextureRect.new()
	ring.show_behind_parent = true
	ring.set_anchors_preset(Control.PRESET_CENTER)
	ring.offset_left = -45.0
	ring.offset_top = -45.0
	ring.offset_right = 45.0
	ring.offset_bottom = 45.0
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.texture = RING_BACK_TEX
	ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ink_burst_button.add_child(ring)

	_ink_burst_label = Label.new()
	_ink_burst_label.name = "ActionLabel"
	_ink_burst_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_ink_burst_label.offset_left = -12.0
	_ink_burst_label.offset_top = 4.0
	_ink_burst_label.offset_right = 12.0
	_ink_burst_label.offset_bottom = 24.0
	_ink_burst_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ink_burst_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ink_burst_label.text = "0%"
	UI_THEME.style_label(_ink_burst_label, 11, UI_THEME.PAPER_CARD, UI_THEME.INK_PRIMARY, 4)
	ink_burst_button.add_child(_ink_burst_label)

	ink_burst_button.pressed.connect(func() -> void: ink_burst_pressed.emit())
	add_child(ink_burst_button)


func set_ink_burst_state(charge: float, is_ready: bool) -> void:
	if not is_instance_valid(ink_burst_button):
		return
	ink_burst_button.disabled = not is_ready
	if is_ready:
		ink_burst_button.modulate = Color(1.0, 0.92, 0.35, 1.0)
		if is_instance_valid(_ink_burst_label):
			_ink_burst_label.text = "BURST!"
			_ink_burst_label.add_theme_color_override("font_color", UI_THEME.HIGHLIGHT_GOLD)
	else:
		ink_burst_button.modulate = Color(0.78, 0.80, 0.86, _user_touch_opacity * 0.62)
		if is_instance_valid(_ink_burst_label):
			_ink_burst_label.text = "%d%%" % roundi(charge)
			_ink_burst_label.add_theme_color_override("font_color", UI_THEME.PAPER_CARD)


func _apply_safe_area_to_touch_arc() -> void:
	var win_size := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if win_size.x <= 0 or win_size.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
		return
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	var sx := vp.x / float(win_size.x)
	var sy := vp.y / float(win_size.y)
	var left_inset := maxf(float(safe.position.x) * sx, 0.0)
	var right_inset := maxf(float(win_size.x - (safe.position.x + safe.size.x)) * sx, 0.0)
	var bottom_inset := maxf(float(win_size.y - (safe.position.y + safe.size.y)) * sy, 0.0)
	if is_instance_valid(left_touch_zone):
		left_touch_zone.offset_left += left_inset
		left_touch_zone.offset_bottom -= bottom_inset
	for btn: Control in [sword_button, shield_button, dash_button, swap_button]:
		if is_instance_valid(btn):
			btn.offset_left -= right_inset
			btn.offset_right -= right_inset
			btn.offset_top -= bottom_inset
			btn.offset_bottom -= bottom_inset


func apply_touch_settings(scale_val: float, opacity_val: float) -> void:
	_user_touch_scale = clampf(scale_val, 0.70, 1.40)
	_user_touch_opacity = clampf(opacity_val, 0.35, 1.0)
	var s_vec := Vector2(_user_touch_scale, _user_touch_scale)
	for btn in [sword_button, shield_button, dash_button, swap_button]:
		if is_instance_valid(btn):
			btn.pivot_offset = btn.size * 0.5
			btn.scale = s_vec
			if btn != sword_button:
				btn.modulate.a = _user_touch_opacity
	_apply_attack_button_modulate()
	if is_instance_valid(base):
		base.pivot_offset = base.size * 0.5
		base.scale = s_vec
	if is_instance_valid(left_touch_zone):
		left_touch_zone.modulate.a = clampf(_user_touch_opacity * 0.72, 0.2, 1.0)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if (
				touch_index == -1
				and left_touch_zone.get_global_rect().has_point(event.position)
			):
				touch_index = event.index
				base.visible = true
				tip.visible = true
				update_joystick(event.position)
		elif event.index == touch_index:
			reset_joystick()

	elif event is InputEventScreenDrag:
		if event.index == touch_index:
			update_joystick(event.position)

	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if (
					touch_index == -1
					and left_touch_zone.get_global_rect().has_point(event.position)
				):
					touch_index = MOUSE_TOUCH_INDEX
					base.visible = true
					tip.visible = true
					update_joystick(event.position)
			elif touch_index == MOUSE_TOUCH_INDEX:
				reset_joystick()

	elif event is InputEventMouseMotion:
		if (
			touch_index == MOUSE_TOUCH_INDEX
			and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		):
			update_joystick(event.position)


func update_joystick(touch_pos: Vector2) -> void:
	var base_center: Vector2 = base.global_position + base.size / 2.0
	var diff: Vector2 = touch_pos - base_center

	if max_distance <= 0.0:
		return

	diff = diff.limit_length(max_distance)

	tip.global_position = base_center + diff - tip.size / 2.0

	joystick_dir = diff / max_distance
	joystick_moved.emit(joystick_dir)


func reset_touch_state() -> void:
	reset_joystick()
	for act in ["attack", "block", "dash"]:
		if InputMap.has_action(act) and Input.is_action_pressed(act):
			Input.action_release(act)


func reset_joystick() -> void:
	touch_index = -1
	joystick_dir = Vector2.ZERO

	var base_center: Vector2 = base.global_position + base.size / 2.0
	tip.global_position = base_center - tip.size / 2.0

	base.visible = false
	tip.visible = false

	joystick_moved.emit(Vector2.ZERO)


func _on_sword_down() -> void:
	_punch_attack_button(Vector2(0.86, 0.86))
	attack_held_started.emit()
	sword_pressed.emit()


func _on_sword_up() -> void:
	attack_held_released.emit()


func set_attack_badge_text(badge_text: String) -> void:
	if is_instance_valid(action_label) and not badge_text.is_empty():
		var upper := badge_text.to_upper()
		if action_label.text != upper:
			action_label.text = upper


func _on_shield_pressed() -> void:
	shield_pressed.emit()


func _on_shield_released() -> void:
	shield_released.emit()


func _on_dash_pressed() -> void:
	dash_pressed.emit()


func _on_swap_pressed() -> void:
	swap_pressed.emit()


func set_dash_cooldown_visual(remaining: float, _total: float) -> void:
	if not is_instance_valid(dash_button):
		return
	dash_button.modulate.a = 0.42 if remaining > 0.0 else 1.0


func set_shield_guard_broken(guard_broken: bool) -> void:
	if not is_instance_valid(shield_button):
		return
	shield_button.modulate = Color(1.0, 0.45, 0.45, 0.55) if guard_broken else Color.WHITE


func set_attack_weapon_visual(
	weapon_name: String,
	weapon_icon: Texture2D,
	action_text: String = "",
	tint: Color = Color.WHITE
) -> void:
	if not is_instance_valid(sword_button):
		return

	if weapon_icon != null:
		sword_button.texture_normal = weapon_icon

	if is_instance_valid(action_label):
		var label_text := action_text.strip_edges()
		if label_text.is_empty():
			label_text = weapon_name.to_upper()
		action_label.text = label_text.to_upper()
		action_label.modulate = tint

	_attack_tint = tint
	_apply_attack_button_modulate()
	_punch_attack_button(Vector2(1.22, 1.22))


func set_attack_ready_visual(is_ready: bool) -> void:
	_attack_ready = is_ready
	_apply_attack_button_modulate()


func _apply_attack_button_modulate() -> void:
	if not is_instance_valid(sword_button):
		return
	var col := _attack_tint
	col.a = (1.0 if _attack_ready else 0.58) * _user_touch_opacity
	sword_button.modulate = col


func _punch_attack_button(start_scale: Vector2) -> void:
	if not is_instance_valid(sword_button):
		return
	if _attack_btn_tween != null and _attack_btn_tween.is_valid():
		_attack_btn_tween.kill()
	sword_button.pivot_offset = sword_button.size * 0.5
	var base_s := Vector2(_user_touch_scale, _user_touch_scale)
	sword_button.scale = start_scale * _user_touch_scale
	_attack_btn_tween = sword_button.create_tween()
	_attack_btn_tween.tween_property(sword_button, "scale", base_s, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
