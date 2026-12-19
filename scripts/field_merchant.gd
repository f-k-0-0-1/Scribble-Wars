extends Area2D
## Mid-run Tinkers' Field Merchant Pedestal: spends Run Gold on immediate potions,
## damage buffs, and permanent Ink Shards when Player steps close.

const FLOATING_DAMAGE := preload("res://scripts/floating_damage.gd")
const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")
const PERK_CATALOG := preload("res://scripts/perk_catalog.gd")
const TABLE_TEX: Texture2D = preload("res://assets/PNG/Double (128px)/tiles_decorative.png")
const HUD_FONT: Font = preload("res://fonts/EightBitDragon-anqx.ttf")
const UI_THEME := preload("res://scripts/ui_theme.gd")

var _player_near: bool = false
var _hud_layer: CanvasLayer = null
var _shop_bar: PanelContainer = null
var _status_lbl: Label = null
var _btn_heal: Button = null
var _btn_dmg: Button = null
var _btn_shard: Button = null
var _btn_cursed: Button = null
var _bought_dmg_count: int = 0
var _bought_cursed: bool = false
var _cursed_deal: Dictionary = {}


func _ready() -> void:
	add_to_group("merchants")
	monitoring = true
	monitorable = false
	_setup_world_pedestal()
	_setup_hud_bar()
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)


func _setup_world_pedestal() -> void:
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 92.0
	shape.shape = c
	add_child(shape)

	var ring := Line2D.new()
	ring.width = 2.5
	ring.default_color = Color(1.0, 0.85, 0.25, 0.55)
	ring.closed = true
	ring.z_index = -3
	for i in range(24):
		var a := float(i) / 24.0 * TAU
		ring.add_point(Vector2.RIGHT.rotated(a) * 68.0)
	add_child(ring)

	var spr := Sprite2D.new()
	spr.texture = TABLE_TEX
	spr.scale = Vector2(0.65, 0.65)
	spr.modulate = Color(1.0, 0.92, 0.72, 1.0)
	add_child(spr)

	var badge := Label.new()
	badge.text = "FIELD SHOP"
	badge.position = Vector2(-46.0, -52.0)
	badge.add_theme_font_override("font", HUD_FONT)
	badge.add_theme_font_size_override("font_size", 13)
	badge.add_theme_color_override("font_color", Color(1.0, 0.88, 0.3, 1.0))
	badge.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.05, 1.0))
	badge.add_theme_constant_override("outline_size", 4)
	badge.z_index = 20
	add_child(badge)


func _setup_hud_bar() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 35
	_hud_layer.visible = false
	add_child(_hud_layer)

	_shop_bar = PanelContainer.new()
	_shop_bar.anchor_left = 0.5
	_shop_bar.anchor_right = 0.5
	_shop_bar.anchor_top = 1.0
	_shop_bar.anchor_bottom = 1.0
	_shop_bar.offset_left = -380.0
	_shop_bar.offset_top = -126.0
	_shop_bar.offset_right = 380.0
	_shop_bar.offset_bottom = -20.0

	_shop_bar.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(UI_THEME.COL_SLATE_CARD, UI_THEME.COL_GOLD, 3, 12, 8))
	_hud_layer.add_child(_shop_bar)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 8)
	m.add_theme_constant_override("margin_bottom", 8)
	_shop_bar.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	m.add_child(vb)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_override("font", HUD_FONT)
	_status_lbl.add_theme_font_size_override("font_size", 12)
	_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.32, 1.0))
	vb.add_child(_status_lbl)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	vb.add_child(hb)

	_btn_heal = _make_btn("[Z] ELIXIR\n+45HP & FLASK (30G)", func() -> void: buy_offer("heal"))
	_btn_dmg = _make_btn("[X] WHETSTONE\n+18% DMG (50G)", func() -> void: buy_offer("damage"))
	_btn_shard = _make_btn("[C] SHARDS\n+20 SHARDS (40G)", func() -> void: buy_offer("shards"))
	var sm_d := get_node_or_null("/root/SceneManager")
	var owned: Array = sm_d.call("get_run_perks") if sm_d != null and sm_d.has_method("get_run_perks") else []
	_cursed_deal = PERK_CATALOG.pick_cursed_deal(owned)
	_btn_cursed = _make_btn("[V] RED-INK: %s\n%s" % [String(_cursed_deal.get("title", "DEAL")), String(_cursed_deal.get("desc", ""))], func() -> void: buy_offer("cursed"))
	UI_THEME.style_danger_button(_btn_cursed, 10)
	hb.add_child(_btn_heal)
	hb.add_child(_btn_dmg)
	hb.add_child(_btn_shard)
	hb.add_child(_btn_cursed)


func _make_btn(txt: String, cb: Callable) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0.0, 52.0)
	UI_THEME.style_button(btn, UI_THEME.COL_PARCHMENT, UI_THEME.COL_GOLD, Color(0.84, 0.72, 0.30, 1.0), UI_THEME.COL_INK_DARK, 11)
	btn.pressed.connect(cb)
	return btn


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near or get_tree().paused:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.keycode == KEY_Z:
			buy_offer("heal")
		elif ke.keycode == KEY_X:
			buy_offer("damage")
		elif ke.keycode == KEY_C:
			buy_offer("shards")
		elif ke.keycode == KEY_V:
			buy_offer("cursed")


func _on_body_entered(body: Node2D) -> void:
	if is_instance_valid(body) and body.is_in_group("player"):
		_player_near = true
		if is_instance_valid(_hud_layer):
			_hud_layer.visible = true
		_refresh_bar()


func _on_body_exited(body: Node2D) -> void:
	if is_instance_valid(body) and body.is_in_group("player"):
		_player_near = false
		if is_instance_valid(_hud_layer):
			_hud_layer.visible = false


func _refresh_bar() -> void:
	var scene := get_tree().current_scene if is_inside_tree() else null
	var mm := get_node_or_null("/root/ModMenu")
	var inf_gold := mm != null and bool(mm.get("infinite_gold"))
	var gold := 999999 if inf_gold else (int(scene.get("_run_gold")) if scene != null and scene.get("_run_gold") != null else 0)
	if is_instance_valid(_status_lbl):
		_status_lbl.text = "TINKER'S FIELD SHOP  •  GOLD: %s" % ("INF" if inf_gold else str(gold))
	if is_instance_valid(_btn_heal):
		_btn_heal.disabled = gold < 30
	if is_instance_valid(_btn_dmg):
		_btn_dmg.disabled = gold < 50 or _bought_dmg_count >= 2
	if is_instance_valid(_btn_shard):
		_btn_shard.disabled = gold < 40
	if is_instance_valid(_btn_cursed):
		_btn_cursed.disabled = _bought_cursed


func buy_offer(offer_id: String) -> bool:
	var scene := get_tree().current_scene if is_inside_tree() else null
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if scene == null or not scene.has_method("spend_run_gold") or not is_instance_valid(player):
		return false

	match offer_id:
		"heal":
			if not bool(scene.call("spend_run_gold", 30)):
				return false
			player.call("heal", 45)
			if player.has_method("refill_heal_flask"):
				player.call("refill_heal_flask", 1)
			FLOATING_DAMAGE.spawn(scene, player.global_position + Vector2(0.0, -32.0), "ELIXIR +45 HP!", Color(0.42, 0.96, 0.48, 1.0), 16)
		"damage":
			if _bought_dmg_count >= 2 or not bool(scene.call("spend_run_gold", 50)):
				return false
			_bought_dmg_count += 1
			var sm := get_node_or_null("/root/SceneManager")
			if sm != null:
				var cur_mult := float(sm.run_state.get("bonus_damage_mult", 1.0))
				sm.run_state["bonus_damage_mult"] = cur_mult + 0.18
			if player.has_method("refresh_unlocked_weapons"):
				player.call("refresh_unlocked_weapons")
			FLOATING_DAMAGE.spawn(scene, player.global_position + Vector2(0.0, -32.0), "+18% WEAPON DMG!", Color(1.0, 0.65, 0.25, 1.0), 16)
		"shards":
			if not bool(scene.call("spend_run_gold", 40)):
				return false
			if scene.has_method("add_run_shards"):
				scene.call("add_run_shards", 20)
			FLOATING_DAMAGE.spawn(scene, player.global_position + Vector2(0.0, -32.0), "+20 INK SHARDS!", Color(0.38, 0.96, 1.0, 1.0), 16)
		"cursed":
			if _bought_cursed or _cursed_deal.is_empty():
				return false
			_bought_cursed = true
			var cid := String(_cursed_deal.get("id", ""))
			var sm_c := get_node_or_null("/root/SceneManager")
			if sm_c != null and sm_c.has_method("add_run_perk"):
				sm_c.call("add_run_perk", cid)
			if player.has_method("_apply_hero_and_run_perks"):
				player.call("_apply_hero_and_run_perks")
			if player.has_method("refresh_unlocked_weapons"):
				player.call("refresh_unlocked_weapons")
			FLOATING_DAMAGE.spawn(scene, player.global_position + Vector2(0.0, -36.0), "RED-INK PACT: %s!" % String(_cursed_deal.get("title", "")), UI_THEME.RED_MARGIN, 18)
		_:
			return false

	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_heal_chime"):
		am.call("play_heal_chime")
	COMBAT_VFX.spawn_hit_sparks(scene, global_position, Vector2.UP, Color(1.0, 0.88, 0.3, 1.0), 8, 0.4)
	_refresh_bar()
	return true


func restock_for_endless_wave() -> void:
	_bought_dmg_count = 0
	_refresh_bar()
