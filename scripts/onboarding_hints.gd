extends Node
## Lightweight non-blocking Floor 1 tactical onboarding hints.
## Auto-dismisses each hint when the player performs the move and persists completion in SaveManager.

const UI_THEME := preload("res://scripts/ui_theme.gd")

const HINT_TEXT := {
	"dash_attack": "TIP: DASH [SPACE] THEN ATTACK FOR A LUNGE STRIKE!",
	"parry_counter": "TIP: RAISE SHIELD [SHIFT] AS AN ENEMY STRIKES TO PARRY!",
	"weapon_swap": "TIP: PRESS [Q] OR TAP WEAPON SLOT TO SWAP WEAPONS!",
	"bow_charge": "TIP: HOLD ATTACK WITH BOW FOR A PIERCING POWER SHOT!",
	"active_reload": "TIP: TAP RELOAD ON THE GOLDEN BAR FOR OVERCHARGE!",
	"heal_flask": "TIP: LOW HP? PRESS [H] OR TAP THE EMERALD FLASK!",
}

var _hud_layer: CanvasLayer = null
var _panel: PanelContainer = null
var _label: Label = null
var _active_hint_id: String = ""
var _check_accum: float = 0.0
var _cooldown_timer: float = 1.4
var _enabled: bool = true


func setup(hud: CanvasLayer, enabled: bool) -> void:
	_hud_layer = hud
	_enabled = enabled
	_build_ui()
	if not _enabled and is_instance_valid(_panel):
		_panel.visible = false


func _build_ui() -> void:
	if not is_instance_valid(_hud_layer) or is_instance_valid(_panel):
		return
	_panel = PanelContainer.new()
	_panel.name = "OnboardingHintPanel"
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -280.0
	_panel.offset_top = -102.0
	_panel.offset_right = 280.0
	_panel.offset_bottom = -52.0
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(Color(0.08, 0.10, 0.15, 0.90), UI_THEME.COL_GOLD, 2, 10, 6))
	_panel.visible = false
	_hud_layer.add_child(_panel)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 6)
	m.add_theme_constant_override("margin_bottom", 6)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(m)

	_label = Label.new()
	_label.name = "HintLabel"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI_THEME.style_label(_label, 11, UI_THEME.COL_GOLD, UI_THEME.COL_INK_DARK, 3)
	m.add_child(_label)


func _process(delta: float) -> void:
	if not _enabled or not is_inside_tree():
		return
	var tree := get_tree()
	if tree == null or tree.paused:
		return
	if _cooldown_timer > 0.0:
		_cooldown_timer = maxf(_cooldown_timer - delta, 0.0)
		return
	_check_accum += delta
	if _check_accum >= 0.45:
		_check_accum = 0.0
		_evaluate_next_hint()


func _evaluate_next_hint() -> void:
	if not _active_hint_id.is_empty():
		return
	var sv := get_node_or_null("/root/SaveManager")
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if not is_instance_valid(player) or player.get("is_dead") == true:
		return

	# Priority 1: Low HP heal flask reminder
	var cur_hp := int(player.get("current_health"))
	var max_hp := maxi(int(player.get("max_health")), 1)
	var flasks := int(player.get("flask_charges"))
	if float(cur_hp) / float(max_hp) <= 0.65 and flasks > 0 and not _is_done(sv, "heal_flask"):
		_show_hint("heal_flask")
		return

	# Priority 2: Weapon-specific mechanics
	var weapon: Variant = player.get("right_hand_item")
	if is_instance_valid(weapon):
		var w_name := String(weapon.get("item_name")).to_lower()
		if w_name.contains("bow") and not _is_done(sv, "bow_charge"):
			_show_hint("bow_charge")
			return
		if weapon.get("is_reloading") == true and not _is_done(sv, "active_reload"):
			_show_hint("active_reload")
			return

	# Priority 3: Core combat mastery sequence
	var loadout: Variant = player.get("weapon_loadout")
	var has_multi := (loadout is Array) and (loadout as Array).size() >= 2
	for candidate in ["dash_attack", "parry_counter", "weapon_swap"]:
		if candidate == "weapon_swap" and not has_multi:
			continue
		if not _is_done(sv, candidate):
			_show_hint(candidate)
			return


func _is_done(sv: Node, hint_id: String) -> bool:
	if sv != null and sv.has_method("is_hint_completed"):
		return bool(sv.call("is_hint_completed", hint_id))
	return false


func _show_hint(hint_id: String) -> void:
	if not is_instance_valid(_panel) or not is_instance_valid(_label):
		return
	_active_hint_id = hint_id
	_label.text = String(HINT_TEXT.get(hint_id, ""))
	UI_THEME.style_label(_label, 11, UI_THEME.COL_GOLD, UI_THEME.COL_INK_DARK, 3)
	_panel.visible = true
	UI_THEME.pop_in(_panel, 0.22)


func notify_action(hint_id: String) -> void:
	var sv := get_node_or_null("/root/SaveManager")
	if sv != null and sv.has_method("mark_hint_completed"):
		sv.call("mark_hint_completed", hint_id)
	if _active_hint_id != hint_id:
		return
	_active_hint_id = ""
	_cooldown_timer = 1.6
	if is_instance_valid(_label) and is_instance_valid(_panel):
		_label.text = "MOVE MASTERED!"
		UI_THEME.style_label(_label, 12, UI_THEME.COL_EMERALD, UI_THEME.COL_INK_DARK, 3)
		var tw := _panel.create_tween()
		tw.tween_interval(0.75)
		tw.tween_callback(func() -> void:
			if is_instance_valid(_panel) and _active_hint_id.is_empty():
				_panel.visible = false
		)


func restart_hints() -> void:
	_active_hint_id = ""
	_cooldown_timer = 0.2
	_check_accum = 0.5
	if _enabled:
		_evaluate_next_hint()
