
extends CanvasLayer

signal joystick_moved(direction: Vector2)
signal sword_pressed
signal attack_held_started
signal attack_held_released
signal shield_pressed
signal shield_released
signal dash_pressed
signal swap_pressed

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

var touch_index: int = -1
var joystick_dir: Vector2 = Vector2.ZERO
var _attack_tint: Color = Color.WHITE
var _attack_ready: bool = true
var _attack_btn_tween: Tween = null
var _user_touch_scale: float = 1.0
var _user_touch_opacity: float = 0.85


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
