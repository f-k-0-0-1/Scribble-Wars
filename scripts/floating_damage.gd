class_name FloatingDamage
extends Node2D
## Lightweight floating combat text popup (damage numbers, heals, blocks, parries).

const POPUP_FONT: Font = preload("res://fonts/EightBitDragon-anqx.ttf")
static var _popup_pool: Array[Node2D] = []


static func flush_pool() -> void:
	for p in _popup_pool:
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			p.queue_free()
	_popup_pool.clear()


static func _is_numeric_damage_text(text: String) -> bool:
	var s := text.strip_edges()
	if s.ends_with("!"):
		s = s.substr(0, s.length() - 1)
	if s.begins_with("-"):
		s = s.substr(1)
	return not s.is_empty() and s.is_valid_int()


static func spawn(
	parent: Node,
	world_position: Vector2,
	text: String,
	color: Color = Color(1.0, 0.92, 0.35, 1.0),
	font_size: int = 18
) -> void:
	if not is_instance_valid(parent):
		return
	if _is_numeric_damage_text(text) and parent.is_inside_tree():
		var sv := parent.get_tree().root.get_node_or_null("SaveManager")
		if sv != null and sv.get("damage_numbers_enabled") == false:
			return

	var popup: Node2D = null
	var label: Label = null
	while not _popup_pool.is_empty():
		var cand: Node2D = _popup_pool.pop_back() as Node2D
		if is_instance_valid(cand) and not cand.is_queued_for_deletion():
			popup = cand
			label = popup.get_node_or_null("Label") as Label
			if popup.get_parent() != null:
				popup.get_parent().remove_child(popup)
			break
	if popup == null:
		popup = Node2D.new()
		label = Label.new()
		label.name = "Label"
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.position = Vector2(-60.0, -16.0)
		label.custom_minimum_size = Vector2(120.0, 32.0)
		label.add_theme_font_override("font", POPUP_FONT)
		label.add_theme_color_override("font_outline_color", Color(0.08, 0.08, 0.08, 1.0))
		label.add_theme_constant_override("outline_size", 4)
		popup.add_child(label)

	popup.modulate = Color.WHITE
	popup.visible = true
	popup.global_position = world_position + Vector2(randf_range(-10.0, 10.0), -18.0)
	popup.z_index = 200
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)

	parent.add_child(popup)

	var tween := popup.create_tween()
	tween.set_parallel(true)
	tween.tween_property(
		popup,
		"global_position",
		popup.global_position + Vector2(0.0, -34.0),
		0.55
	).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(popup, "modulate:a", 0.0, 0.55).set_delay(0.15)
	tween.chain().tween_callback(func() -> void:
		if not is_instance_valid(popup) or popup.is_queued_for_deletion():
			return
		if popup.get_parent() != null:
			popup.get_parent().remove_child(popup)
		popup.visible = false
		if _popup_pool.size() < 32:
			_popup_pool.append(popup)
		else:
			popup.queue_free()
	)
