class_name DungeonBase
extends Node2D

const PAUSE_MENU_SCENE: PackedScene = preload("res://scenes/pause_menu.tscn")
const END_SCREEN_SCENE: PackedScene = preload("res://scenes/end_screen.tscn")
const HEALTH_PICKUP_SCENE: PackedScene = preload("res://scenes/health_pickup.tscn")
const LEVEL_EXIT_SCENE: PackedScene = preload("res://scenes/level_exit.tscn")
const EXPLOSIVE_BARREL_SCENE: PackedScene = preload("res://scenes/explosive_barrel.tscn")
const ARCHER_SCENE: PackedScene = preload("res://scenes/ArcherEnemy.tscn")
const SPEAR_SCENE: PackedScene = preload("res://scenes/SpearEnemy.tscn")
const DUAL_AXE_SCENE: PackedScene = preload("res://scenes/DualAxeEnemy.tscn")
const GUNNER_SCENE: PackedScene = preload("res://scenes/GunnerEnemy.tscn")
const SHIELDBEARER_SCENE: PackedScene = preload("res://scenes/ShieldbearerEnemy.tscn")
const INK_BLOTTER_SCENE: PackedScene = preload("res://scenes/InkBlotterEnemy.tscn")
const BREAKABLE_PROP_SCENE: PackedScene = preload("res://scenes/breakable_prop.tscn")
const INK_JAR_SCENE: PackedScene = preload("res://scenes/ink_jar_prop.tscn")
const DASH_PAD_SCENE: PackedScene = preload("res://scenes/dash_pad_prop.tscn")
const SPIKE_TRAP_SCENE: PackedScene = preload("res://scenes/spike_trap.tscn")
const DOODLE_STAR_SCENE: PackedScene = preload("res://scenes/doodle_star_pickup.tscn")
const INK_VIAL_SCENE: PackedScene = preload("res://scenes/ink_vial_pickup.tscn")
const MAGNET_PICKUP_SCENE: PackedScene = preload("res://scenes/magnet_pickup.tscn")
const SHIELD_SCRAP_SCENE: PackedScene = preload("res://scenes/shield_scrap_pickup.tscn")
const HUD_FONT: Font = preload("res://fonts/EightBitDragon-anqx.ttf")
const BUTTON_STYLE: StyleBox = preload("res://resources/button_style.tres")
const FLOATING_DAMAGE := preload("res://scripts/floating_damage.gd")
const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")
const CURRENCY_SCRIPT := preload("res://scripts/currency_pickup.gd")
const TREASURE_CHEST_SCRIPT := preload("res://scripts/treasure_chest.gd")
const FIELD_MERCHANT_SCRIPT := preload("res://scripts/field_merchant.gd")
const UI_THEME := preload("res://scripts/ui_theme.gd")
const WEAPON_CATALOG := preload("res://scripts/weapon_catalog.gd")
const ATMOSPHERE_SCRIPT := preload("res://scripts/atmosphere_controller.gd")
const MINIMAP_SCRIPT := preload("res://scripts/minimap_hud.gd")
const PERK_DRAFT_SCRIPT := preload("res://scripts/perk_draft_overlay.gd")
const PERK_CATALOG := preload("res://scripts/perk_catalog.gd")
const HERO_CATALOG := preload("res://scripts/hero_catalog.gd")
const BOSS_WARLORD_SCRIPT := preload("res://scripts/boss_warlord.gd")
const ONBOARDING_HINTS_SCRIPT := preload("res://scripts/onboarding_hints.gd")
const OBJECT_POOL := preload("res://scripts/object_pool.gd")
const HUD_LAYOUT := preload("res://scripts/hud_layout_data.gd")


func _exit_tree() -> void:
	FLOATING_DAMAGE.flush_pool()
	OBJECT_POOL.flush_all()

@export_group("Level Progression")
@export var endless_arena_mode: bool = false
@export var daily_gauntlet_mode: bool = false
@export var level_number: int = 1
@export var total_levels: int = 3
@export var level_title: String = "FLOOR 1: SUNKEN COURTYARD"
@export var total_waves: int = 3
@export var next_level_path: String = "res://scenes/dungeon_02.tscn"
@export var default_exit_position: Vector2 = Vector2(1480.0, -220.0)

@onready var health_bar: ProgressBar = $HUD/HealthBar
@onready var hud_layer: CanvasLayer = $HUD

var _pause_menu: CanvasLayer = null
var _end_screen: CanvasLayer = null
var _wave_label: Label = null
var _banner_label: Label = null
var _stamina_bar: ProgressBar = null
var _stamina_fill_style: StyleBoxFlat = null
var _dash_bar: ProgressBar = null
var _dash_fill_style: StyleBoxFlat = null
var _dash_label: Label = null
var _weapon_button: Button = null
var _weapon_icon: TextureRect = null
var _weapon_label: Label = null
var _joystick_control: Node = null
var _damage_vignette: Panel = null
var _vignette_flash: float = 0.0
var _low_hp_ratio: float = 1.0
var _kill_streak: int = 0
var _kill_streak_timer: float = 0.0
const STYLE_WINDOW_MAX: float = 4.8
var _style_panel: PanelContainer = null
var _style_rank_lbl: Label = null
var _style_bonus_lbl: Label = null
var _style_decay_bar: ProgressBar = null
var _style_decay_fill: StyleBoxFlat = null
var _style_last_tier: int = 0
var _endless_mutators: Array[String] = []

var _boss_hud_panel: PanelContainer = null
var _boss_name_lbl: Label = null
var _boss_hp_bar: ProgressBar = null
var _boss_hp_val_lbl: Label = null
var _boss_stagger_bar: ProgressBar = null
var _endless_overlay: CanvasLayer = null
var _onboarding_hints: Node = null

var _offline_mode: bool = true
var _current_wave: int = 1
var _waves_cleared: int = 0
var _alive_enemies: int = 0
var _enemies_defeated: int = 0
var _damage_taken: int = 0
var _last_player_health: int = -1
var _elapsed_seconds: float = 0.0
var _run_finished: bool = false
var _last_run_victory: bool = false
var _wave_transition_active: bool = false
var _exit_unlocked: bool = false
var _active_exit: Area2D = null
var _exit_hud_accum: float = 0.0

var _carryover_enemies_defeated: int = 0
var _carryover_damage_taken: int = 0
var _carryover_elapsed: float = 0.0
var _floors_cleared: int = 0
var _best_kill_streak: int = 0
var _shards_earned: int = 0
var _hazard_kills: int = 0
var _run_gold: int = 0
var _carryover_shards: int = 0
var _carryover_hazard_kills: int = 0
var _currency_label: Label = null
var _flask_button: Button = null
var _hp_value_label: Label = null
var _stamina_value_label: Label = null
var _hp_fill_style: StyleBoxFlat = null
var _atmosphere: Node2D = null
var _minimap: Control = null
var _perks_label: Label = null
var _doodle_stars_collected: int = 0


func add_doodle_star() -> void:
	_doodle_stars_collected += 1


func _ready() -> void:
	_offline_mode = not NetworkClient.is_connected_to_server()
	_load_carryover_stats()
	_setup_atmosphere()
	_setup_overlays()
	_setup_combat_hud()
	_setup_wave_hud()
	_setup_minimap_hud()
	_setup_tactical_barrels()
	_setup_map_treasures_and_merchant()
	if endless_arena_mode:
		_setup_colosseum_props()
	elif daily_gauntlet_mode:
		_setup_daily_gauntlet_layout()
	call_deferred("_connect_to_player")
	if _offline_mode:
		call_deferred("_init_offline_encounter")


func _spawn_cover_prop(pos: Vector2, variant: String) -> void:
	if BREAKABLE_PROP_SCENE == null:
		return
	var p := BREAKABLE_PROP_SCENE.instantiate() as Node2D
	if p == null:
		return
	p.set("cover_variant", variant)
	var brk := get_node_or_null("Breakables")
	(brk if brk != null else self).add_child(p)
	p.global_position = _resolve_walkable_spawn(pos, 0.0, 26.0)


func _spawn_ink_jar(pos: Vector2) -> void:
	if INK_JAR_SCENE == null:
		return
	var jar := INK_JAR_SCENE.instantiate() as Node2D
	if jar == null:
		return
	var brk := get_node_or_null("Breakables")
	(brk if brk != null else self).add_child(jar)
	jar.global_position = _resolve_walkable_spawn(pos, 0.0, 24.0)


func _spawn_dash_pad(pos: Vector2, dir: Vector2) -> void:
	if DASH_PAD_SCENE == null:
		return
	var pad := DASH_PAD_SCENE.instantiate() as Node2D
	if pad == null:
		return
	pad.set("boost_direction", dir)
	add_child(pad)
	pad.global_position = _resolve_walkable_spawn(pos, 0.0, 24.0)


func _spawn_collectable_at(pos: Vector2, kind_idx: int = -1) -> void:
	var pool: Array[PackedScene] = [DOODLE_STAR_SCENE, INK_VIAL_SCENE, MAGNET_PICKUP_SCENE, SHIELD_SCRAP_SCENE]
	var idx := kind_idx if (kind_idx >= 0 and kind_idx < pool.size()) else randi() % pool.size()
	var sc := pool[idx]
	if sc == null:
		return
	var item := sc.instantiate() as Node2D
	if item != null:
		var spawn_pos := _resolve_walkable_spawn(pos, 0.0, 24.0)
		call_deferred("add_child", item)
		item.set_deferred("global_position", spawn_pos)


func _setup_colosseum_props() -> void:
	# 4-Quadrant Sketchbook Colosseum: Central Showdown Ring pillars, Cover Groves, Hazard Kill-Zones
	for p in [Vector2(800, 480), Vector2(1120, 480), Vector2(800, 800), Vector2(1120, 800)]:
		_spawn_cover_prop(p, "pillar")
	for p in [Vector2(420, 360), Vector2(480, 420), Vector2(1440, 860), Vector2(1500, 920)]:
		_spawn_cover_prop(p, "barrels" if int(p.x) % 2 == 0 else "crate")
	_spawn_ink_jar(Vector2(1400, 420))
	_spawn_ink_jar(Vector2(520, 860))
	_spawn_dash_pad(Vector2(620, 640), Vector2.RIGHT)
	_spawn_dash_pad(Vector2(1300, 640), Vector2.LEFT)
	# Non-colliding storytelling edge doodles
	var env := get_node_or_null("Environment")
	var edge_parent := env if env != null else self
	var deco := [
		{"tex": "res://assets/PNG/Double (128px)/floor_puddle.png", "pos": Vector2(960, 640), "mod": Color(0.25, 0.35, 0.65, 0.22), "sc": 1.6},
		{"tex": "res://assets/PNG/Double (128px)/plants.png", "pos": Vector2(210, 180), "mod": Color(1, 1, 1, 0.75), "sc": 0.65},
		{"tex": "res://assets/PNG/Double (128px)/plants.png", "pos": Vector2(1710, 1100), "mod": Color(1, 1, 1, 0.75), "sc": 0.65},
		{"tex": "res://assets/PNG/other (128px)/item_pencil.png", "pos": Vector2(180, 1120), "mod": Color(0.95, 0.85, 0.35, 0.65), "sc": 0.55},
	]
	for d in deco:
		var spr := Sprite2D.new()
		spr.texture = load(String(d["tex"])) as Texture2D
		spr.position = d["pos"]
		spr.modulate = d["mod"]
		spr.scale = Vector2.ONE * float(d["sc"])
		spr.z_index = -10
		edge_parent.add_child(spr)


func _setup_daily_gauntlet_layout() -> void:
	var daily_seed := int(SceneManager.run_state.get("daily_seed", 20260101)) if SceneManager != null else 20260101
	seed(daily_seed)
	var layout_idx := posmod(daily_seed, 5)
	var layout_names := ["THE CROSSROADS", "TWIN BRIDGES", "SPIRAL INKWELL", "PILLAR COURTYARD", "HAZARD GAUNTLET"]
	level_title = "DAILY: %s" % layout_names[layout_idx]

	# Graph-paper blueprint canvas tint
	var floor_layer := get_node_or_null("Environment/FloorLayer") as CanvasItem
	if is_instance_valid(floor_layer):
		floor_layer.modulate = Color(0.92, 0.96, 1.04, 1.0)
	var bg_rect := get_node_or_null("Environment/ColorRect") as ColorRect
	if is_instance_valid(bg_rect):
		bg_rect.color = Color("#EDF2F7")

	match layout_idx:
		0: # Crossroads
			for p in [Vector2(760, 480), Vector2(1160, 480), Vector2(760, 800), Vector2(1160, 800)]:
				_spawn_cover_prop(p, "barrels")
			_spawn_ink_jar(Vector2(960, 640))
			_spawn_collectable_at(Vector2(960, 500), 0)
		1: # Twin Bridges
			for x in [680, 960, 1240]:
				_spawn_cover_prop(Vector2(x, 540), "crate")
				_spawn_cover_prop(Vector2(x, 740), "crate")
			_spawn_dash_pad(Vector2(540, 640), Vector2.RIGHT)
			_spawn_dash_pad(Vector2(1380, 640), Vector2.LEFT)
			_spawn_collectable_at(Vector2(960, 640), 0)
		2: # Spiral Inkwell
			for ang_i in range(6):
				var a := float(ang_i) / 6.0 * TAU
				_spawn_cover_prop(Vector2(960, 640) + Vector2.RIGHT.rotated(a) * 230.0, "pillar")
			_spawn_ink_jar(Vector2(960, 520))
			_spawn_ink_jar(Vector2(960, 760))
			_spawn_collectable_at(Vector2(960, 640), 1)
		3: # Pillar Courtyard
			for x in [580, 840, 1080, 1340]:
				_spawn_cover_prop(Vector2(x, 460), "pillar")
				_spawn_cover_prop(Vector2(x, 820), "pillar")
			_spawn_collectable_at(Vector2(480, 640), 0)
			_spawn_collectable_at(Vector2(1440, 640), 3)
		4: # Hazard Gauntlet
			for p in [Vector2(700, 440), Vector2(1220, 440), Vector2(700, 840), Vector2(1220, 840)]:
				_spawn_ink_jar(p)
			_spawn_dash_pad(Vector2(960, 460), Vector2.DOWN)
			_spawn_dash_pad(Vector2(960, 820), Vector2.UP)
			_spawn_collectable_at(Vector2(960, 640), 2)


func _get_marker_positions(group_name: String, clearance: float = 28.0) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if not is_inside_tree():
		return out
	for m in get_tree().get_nodes_in_group(group_name):
		if is_instance_valid(m) and m is Node2D and not m.is_queued_for_deletion():
			if not (m as Node2D).is_visible_in_tree():
				continue
			out.append(_resolve_walkable_spawn((m as Node2D).global_position, 0.0, clearance))
	return out


func _setup_map_treasures_and_merchant() -> void:
	var chest_spots: Array[Vector2] = _get_marker_positions("ChestSpawn", 28.0)
	if chest_spots.is_empty():
		chest_spots = [
			Vector2(224.0, 224.0),
			Vector2(1480.0, 740.0),
		]
		if endless_arena_mode:
			chest_spots = [Vector2(240.0, 1020.0), Vector2(1660.0, 240.0)]
		elif level_number == 2:
			chest_spots = [Vector2(256.0, 240.0), Vector2(1520.0, 260.0)]
		elif level_number >= 3:
			chest_spots = [Vector2(240.0, 240.0), Vector2(1540.0, 820.0)]

		var props := get_node_or_null("Props")
		if props != null:
			for child in props.get_children():
				if child is Node2D and child.name.contains("Chest"):
					chest_spots.append((child as Node2D).global_position + Vector2(0.0, 44.0))

	for i in range(mini(chest_spots.size(), 2)):
		var chest := Area2D.new()
		chest.name = "RelicChest_%d" % (i + 1)
		chest.set_script(TREASURE_CHEST_SCRIPT)
		add_child(chest)
		chest.global_position = _resolve_walkable_spawn(chest_spots[i], 0.0, 28.0)

	var merchant := Area2D.new()
	merchant.name = "FieldMerchant"
	merchant.set_script(FIELD_MERCHANT_SCRIPT)
	var merch_pos := Vector2(288.0, 928.0)
	if endless_arena_mode:
		merch_pos = Vector2(240.0, 240.0)
	elif level_number == 2:
		merch_pos = Vector2(460.0, 960.0)
	elif level_number >= 3:
		merch_pos = Vector2(460.0, 980.0)
	add_child(merchant)
	merchant.global_position = _resolve_walkable_spawn(merch_pos, 0.0, 28.0)


func _setup_tactical_barrels() -> void:
	if EXPLOSIVE_BARREL_SCENE == null:
		return
	var parent_node := get_node_or_null("Breakables")
	if parent_node == null:
		parent_node = self

	var barrel_positions: Array[Vector2] = _get_marker_positions("BarrelSpawn", 24.0)
	if barrel_positions.is_empty():
		if endless_arena_mode:
			barrel_positions = [
				Vector2(736.0, 480.0),
				Vector2(1184.0, 480.0),
				Vector2(736.0, 800.0),
				Vector2(1184.0, 800.0),
			]
		else:
			var traps_node := get_node_or_null("Traps")
			if traps_node != null:
				for child in traps_node.get_children():
					if child is Node2D:
						barrel_positions.append((child as Node2D).global_position + Vector2(88.0, 12.0))
			if barrel_positions.size() < 2:
				barrel_positions.append_array([Vector2(620.0, 680.0), Vector2(1040.0, 520.0)])

	var count := mini(barrel_positions.size(), 4 if endless_arena_mode else 3)
	for i in range(count):
		var target_pos := _resolve_walkable_spawn(barrel_positions[i], 0.0, 24.0)
		var already_has := false
		for existing in get_tree().get_nodes_in_group("explosive_barrels"):
			if is_instance_valid(existing) and existing is Node2D and (existing as Node2D).global_position.distance_to(target_pos) < 48.0:
				already_has = true
				break
		if already_has:
			continue
		var barrel := EXPLOSIVE_BARREL_SCENE.instantiate() as Node2D
		if barrel == null:
			continue
		barrel.name = "ExplosiveBarrel_%d" % (i + 1) if _current_wave <= 1 else "ExplosiveBarrel_%d_%d" % [_current_wave, i + 1]
		barrel.position = target_pos
		parent_node.add_child(barrel)
		barrel.global_position = target_pos


func _setup_atmosphere() -> void:
	_atmosphere = ATMOSPHERE_SCRIPT.new()
	_atmosphere.name = "AtmosphereController"
	add_child(_atmosphere)
	_atmosphere.call("setup", self, level_number)


func _setup_minimap_hud() -> void:
	if not is_instance_valid(hud_layer):
		return
	var map_panel := MINIMAP_SCRIPT.new() as Panel
	map_panel.name = "MinimapPanel"
	map_panel.anchor_left = 1.0
	map_panel.anchor_right = 1.0
	map_panel.offset_left = -222.0
	map_panel.offset_top = 134.0
	map_panel.offset_right = -63.0
	map_panel.offset_bottom = 240.0
	map_panel.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(Color(0.08, 0.09, 0.13, 0.86), UI_THEME.COL_GOLD, 2, 10, 6))
	hud_layer.add_child(map_panel)
	map_panel.call("setup", self)
	_minimap = map_panel

	var leg := Label.new()
	leg.name = "MinimapLegend"
	leg.anchor_left = 1.0
	leg.anchor_right = 1.0
	leg.offset_left = -228.0
	leg.offset_top = 244.0
	leg.offset_right = -63.0
	leg.offset_bottom = 262.0
	leg.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	leg.text = "CHEST:GOLD • SHOP:CYAN"
	UI_THEME.style_label(leg, 9, Color(0.92, 0.94, 0.98, 0.90), Color(0.06, 0.06, 0.08, 0.95), 3)
	hud_layer.add_child(leg)


func _load_carryover_stats() -> void:
	if not _offline_mode:
		return
	var state: Dictionary = SceneManager.get_run_state()
	if state.get("active", false):
		_carryover_enemies_defeated = int(state.get("enemies_defeated", 0))
		_carryover_damage_taken = int(state.get("damage_taken", 0))
		_carryover_elapsed = float(state.get("elapsed_seconds", 0.0))
		_floors_cleared = int(state.get("floors_cleared", 0))
		_best_kill_streak = int(state.get("best_streak", 0))
		_carryover_shards = int(state.get("shards", 0))
		_carryover_hazard_kills = int(state.get("hazard_kills", 0))
		_run_gold = int(state.get("run_gold", 0))
	elif level_number == 1:
		var sv := get_node_or_null("/root/SaveManager")
		if sv != null and sv.has_method("consume_run_boosts"):
			var boosts: Array = sv.call("consume_run_boosts")
			for b in boosts:
				var bid := String(b)
				if bid == "starter_gold":
					_run_gold += 100
				elif bid == "starter_iron":
					SceneManager.run_state["starter_iron"] = true
					SceneManager.run_state["active"] = true
				elif bid == "starter_perk":
					var choices: Array[Dictionary] = PERK_CATALOG.pick_three_perks(SceneManager.get_run_perks())
					if not choices.is_empty():
						SceneManager.add_run_perk(String(choices[0]["id"]))


func _process(delta: float) -> void:
	if not _run_finished and not get_tree().paused:
		_elapsed_seconds += delta
		if _kill_streak_timer > 0.0:
			_kill_streak_timer = maxf(_kill_streak_timer - delta, 0.0)
			if _kill_streak_timer <= 0.0:
				_kill_streak = 0
				_refresh_style_hud()
			elif is_instance_valid(_style_decay_bar):
				_style_decay_bar.value = _kill_streak_timer
		if _exit_unlocked and is_instance_valid(_active_exit):
			_exit_hud_accum += delta
			if _exit_hud_accum >= 0.15:
				_exit_hud_accum = 0.0
				_update_exit_direction_hud()
		_update_damage_vignette(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back") and not _run_finished:
		_toggle_pause()


func _on_back_button_pressed() -> void:
	if not _run_finished:
		_toggle_pause()


func _setup_overlays() -> void:
	_pause_menu = PAUSE_MENU_SCENE.instantiate()
	add_child(_pause_menu)
	_pause_menu.connect("restart_requested", _restart_run)
	_pause_menu.connect("menu_requested", _return_to_menu)

	_end_screen = END_SCREEN_SCENE.instantiate()
	add_child(_end_screen)
	_end_screen.connect("retry_requested", _on_end_retry_requested)
	_end_screen.connect("menu_requested", _return_to_menu)


func _setup_combat_hud() -> void:
	if not is_instance_valid(hud_layer):
		return

	_joystick_control = get_tree().get_first_node_in_group("joystick")

	_damage_vignette = Panel.new()
	_damage_vignette.name = "DamageVignette"
	_damage_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_damage_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vig_style := StyleBoxFlat.new()
	vig_style.bg_color = Color(0.85, 0.06, 0.08, 0.14)
	vig_style.border_width_left = 34
	vig_style.border_width_top = 34
	vig_style.border_width_right = 34
	vig_style.border_width_bottom = 34
	vig_style.border_color = Color(0.92, 0.1, 0.12, 0.88)
	_damage_vignette.add_theme_stylebox_override("panel", vig_style)
	_damage_vignette.modulate.a = 0.0
	hud_layer.add_child(_damage_vignette)
	hud_layer.move_child(_damage_vignette, 0)

	var back_btn := hud_layer.get_node_or_null("BackButton") as Button
	if is_instance_valid(back_btn):
		back_btn.focus_mode = Control.FOCUS_NONE
		UI_THEME.style_button(back_btn, UI_THEME.COL_PARCHMENT, Color(1.0, 0.98, 0.92, 1.0), Color(0.84, 0.80, 0.74, 1.0), UI_THEME.COL_INK_DARK, 15)

	if is_instance_valid(health_bar):
		_hp_fill_style = UI_THEME.style_progress_bar(health_bar, UI_THEME.COL_EMERALD, Color(0.11, 0.12, 0.16, 0.88), 7)
		_hp_value_label = Label.new()
		_hp_value_label.name = "HpValueLabel"
		_hp_value_label.set_anchors_preset(Control.PRESET_FULL_RECT)
		_hp_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_hp_value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		UI_THEME.style_label(_hp_value_label, 12, Color.WHITE, Color(0.06, 0.06, 0.08, 1.0), 3)
		health_bar.add_child(_hp_value_label)

	_stamina_bar = ProgressBar.new()
	_stamina_bar.name = "StaminaBar"
	_stamina_bar.anchor_left = 1.0
	_stamina_bar.anchor_right = 1.0
	_stamina_bar.offset_left = -336.0
	_stamina_bar.offset_top = 68.0
	_stamina_bar.offset_right = -63.0
	_stamina_bar.offset_bottom = 88.0
	_stamina_bar.show_percentage = false
	_stamina_bar.max_value = 100.0
	_stamina_bar.value = 100.0
	_stamina_fill_style = UI_THEME.style_progress_bar(_stamina_bar, UI_THEME.COL_GOLD, Color(0.11, 0.12, 0.16, 0.88), 5)

	_stamina_value_label = Label.new()
	_stamina_value_label.name = "StaminaValueLabel"
	_stamina_value_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stamina_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stamina_value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UI_THEME.style_label(_stamina_value_label, 9, Color.WHITE, Color(0.06, 0.06, 0.08, 1.0), 2)
	_stamina_value_label.text = "GUARD READY"
	_stamina_bar.add_child(_stamina_value_label)
	hud_layer.add_child(_stamina_bar)

	_dash_bar = ProgressBar.new()
	_dash_bar.name = "DashCooldownBar"
	_dash_bar.offset_left = 47.0
	_dash_bar.offset_top = 88.0
	_dash_bar.offset_right = 215.0
	_dash_bar.offset_bottom = 114.0
	_dash_bar.show_percentage = false
	_dash_bar.max_value = 1.0
	_dash_bar.value = 1.0
	_dash_fill_style = UI_THEME.style_progress_bar(_dash_bar, UI_THEME.COL_CYAN, Color(0.11, 0.12, 0.16, 0.88), 6)

	_dash_label = Label.new()
	_dash_label.name = "DashLabel"
	_dash_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dash_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UI_THEME.style_label(_dash_label, 11, Color.WHITE, Color(0.06, 0.06, 0.08, 1.0), 3)
	_dash_label.text = "DASH READY"
	_dash_bar.add_child(_dash_label)
	hud_layer.add_child(_dash_bar)

	_weapon_button = Button.new()
	_weapon_button.name = "WeaponSlotButton"
	_weapon_button.offset_left = 47.0
	_weapon_button.offset_top = 122.0
	_weapon_button.offset_right = 285.0
	_weapon_button.offset_bottom = 172.0
	_weapon_button.focus_mode = Control.FOCUS_NONE
	UI_THEME.style_button(_weapon_button, UI_THEME.COL_PARCHMENT, Color(1.0, 0.98, 0.90, 1.0), Color(0.85, 0.80, 0.72, 1.0), UI_THEME.COL_INK_DARK, 12)
	_weapon_button.pressed.connect(_on_weapon_slot_pressed)

	var hbox := HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.offset_left = 8.0
	hbox.offset_right = -8.0
	hbox.add_theme_constant_override("separation", 8)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weapon_button.add_child(hbox)

	_weapon_icon = TextureRect.new()
	_weapon_icon.custom_minimum_size = Vector2(32.0, 32.0)
	_weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_weapon_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(_weapon_icon)

	_weapon_label = Label.new()
	_weapon_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_weapon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_weapon_label.add_theme_font_override("font", HUD_FONT)
	_weapon_label.add_theme_font_size_override("font_size", 13)
	_weapon_label.add_theme_color_override("font_color", Color(0.16, 0.16, 0.16, 1))
	_weapon_label.text = "SWORD [Q]"
	_weapon_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(_weapon_label)

	hud_layer.add_child(_weapon_button)

	_perks_label = Label.new()
	_perks_label.name = "HeroPerksLabel"
	_perks_label.offset_left = 47.0
	_perks_label.offset_top = 176.0
	_perks_label.offset_right = 340.0
	_perks_label.offset_bottom = 228.0
	_perks_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_perks_label.add_theme_font_override("font", HUD_FONT)
	_perks_label.add_theme_font_size_override("font_size", 11)
	_perks_label.add_theme_color_override("font_color", Color(0.18, 0.2, 0.24, 1.0))
	_perks_label.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.85))
	_perks_label.add_theme_constant_override("outline_size", 3)
	hud_layer.add_child(_perks_label)
	_refresh_hero_perks_hud()

	var currency_panel := PanelContainer.new()
	currency_panel.name = "CurrencyPanel"
	currency_panel.offset_left = 165.0
	currency_panel.offset_top = 30.0
	currency_panel.offset_right = 406.0
	currency_panel.offset_bottom = 66.0
	currency_panel.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(Color(0.09, 0.11, 0.15, 0.90), UI_THEME.COL_GOLD, 2, 8, 4))
	hud_layer.add_child(currency_panel)

	_currency_label = Label.new()
	_currency_label.name = "CurrencyHudLabel"
	_currency_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_currency_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UI_THEME.style_label(_currency_label, 11, UI_THEME.COL_GOLD)
	currency_panel.add_child(_currency_label)
	_refresh_currency_hud()

	_setup_style_combo_hud()
	_setup_boss_hud()
	_setup_onboarding_hints()

	_flask_button = Button.new()
	_flask_button.name = "HealFlaskButton"
	_flask_button.offset_left = 47.0
	_flask_button.offset_top = 236.0
	_flask_button.offset_right = 225.0
	_flask_button.offset_bottom = 274.0
	_flask_button.focus_mode = Control.FOCUS_NONE
	UI_THEME.style_button(_flask_button, UI_THEME.COL_EMERALD, Color(0.45, 0.98, 0.62, 1.0), Color(0.24, 0.72, 0.38, 1.0), UI_THEME.COL_INK_DARK, 12)
	_flask_button.text = "FLASK [H] (1/1)"
	_flask_button.pressed.connect(func() -> void:
		var p := get_tree().get_first_node_in_group("player")
		if is_instance_valid(p) and p.has_method("use_heal_flask"):
			p.call("use_heal_flask")
	)
	hud_layer.add_child(_flask_button)
	var sv_h := get_node_or_null("/root/SaveManager")
	if sv_h != null and sv_h.has_method("get_hud_layout") and sv_h.has_method("get_active_hud_slot"):
		var slots_d: Variant = sv_h.get("hud_slots")
		var act_k := str(sv_h.call("get_active_hud_slot"))
		if slots_d is Dictionary and (slots_d as Dictionary).has(act_k):
			apply_hud_layout(sv_h.call("get_hud_layout"))


func apply_hud_layout(layout: Dictionary) -> void:
	if not is_instance_valid(hud_layer):
		return
	var vp := get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1152.0, 648.0)
	var safe := HUD_LAYOUT.get_safe_area_rect(vp)
	var clean := HUD_LAYOUT.sanitize_layout(layout)
	var widgets := {
		"btn_heal": _flask_button,
		"btn_pause": hud_layer.get_node_or_null("PauseButton"),
		"minimap": hud_layer.get_node_or_null("MinimapPanel"),
	}
	for cid in widgets.keys():
		var ctrl := widgets[cid] as Control
		if not is_instance_valid(ctrl):
			continue
		var cfg: Dictionary = clean.get(cid, {})
		var sc := float(cfg.get("scale", 1.0))
		var op := float(cfg.get("opacity", 0.95))
		var vis := bool(cfg.get("visible", true))
		var c_pos := HUD_LAYOUT.norm_to_screen(Vector2(float(cfg.get("x", 0.5)), float(cfg.get("y", 0.5))), safe)
		ctrl.set_anchors_preset(Control.PRESET_TOP_LEFT)
		var sz := ctrl.size if ctrl.size.x > 1.0 else (HUD_LAYOUT.CONTROLS[cid]["base_size"] as Vector2)
		ctrl.position = c_pos - sz * 0.5
		ctrl.pivot_offset = sz * 0.5
		ctrl.scale = Vector2(sc, sc)
		ctrl.modulate.a = op
		ctrl.visible = vis
	var js := get_tree().get_first_node_in_group("joystick")
	if is_instance_valid(js) and js.has_method("apply_hud_layout"):
		js.call("apply_hud_layout", clean)


func _setup_onboarding_hints() -> void:
	if not is_instance_valid(hud_layer):
		return
	_onboarding_hints = ONBOARDING_HINTS_SCRIPT.new()
	_onboarding_hints.name = "OnboardingHints"
	add_child(_onboarding_hints)
	var enable_hints := _offline_mode and level_number == 1 and not endless_arena_mode
	_onboarding_hints.call("setup", hud_layer, enable_hints)


func notify_hint_action(hint_id: String) -> void:
	if is_instance_valid(_onboarding_hints) and _onboarding_hints.has_method("notify_action"):
		_onboarding_hints.call("notify_action", hint_id)


func restart_onboarding_hints() -> void:
	if is_instance_valid(_onboarding_hints) and _onboarding_hints.has_method("restart_hints"):
		_onboarding_hints.call("restart_hints")


func _get_fortune_multiplier() -> float:
	var sv := get_node_or_null("/root/SaveManager")
	if sv != null and sv.has_method("get_stat_level"):
		return 1.0 + 0.20 * float(sv.call("get_stat_level", "fortune"))
	return 1.0


func _resolve_walkable_spawn(desired_pos: Vector2, min_player_dist: float = 0.0, clearance_radius: float = 34.0) -> Vector2:
	var wall_layer := get_node_or_null("Wall/TileMapLayer") as TileMapLayer
	if wall_layer == null:
		return desired_pos
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var p_pos := player.global_position if is_instance_valid(player) else Vector2(-99999.0, -99999.0)

	var check_r := maxf(clearance_radius, 44.0)
	var offsets: Array[Vector2] = [
		Vector2.ZERO,
		Vector2(0, check_r),
		Vector2(0, -check_r),
		Vector2(check_r, 0),
		Vector2(-check_r, 0),
		Vector2(check_r * 0.7, check_r * 0.7),
		Vector2(-check_r * 0.7, check_r * 0.7),
		Vector2(check_r * 0.7, -check_r * 0.7),
		Vector2(-check_r * 0.7, -check_r * 0.7),
	]
	var used_rect := wall_layer.get_used_rect()
	var radii: Array[float] = [0.0, 64.0, 128.0, 192.0, 256.0, 320.0, 400.0]
	for rad: float in radii:
		var steps := 1 if rad == 0.0 else 12
		for s in range(steps):
			var ang := TAU * float(s) / float(steps)
			var probe: Vector2 = desired_pos + Vector2(cos(ang), sin(ang)) * rad
			if min_player_dist > 0.0 and is_instance_valid(player) and probe.distance_to(p_pos) < min_player_dist:
				continue
			var center_cell := wall_layer.local_to_map(wall_layer.to_local(probe))
			if center_cell.x <= used_rect.position.x + 1 or center_cell.x >= used_rect.end.x - 2:
				continue
			if center_cell.y <= used_rect.position.y + 1 or center_cell.y >= used_rect.end.y - 2:
				continue
			var all_clear := true
			for off: Vector2 in offsets:
				var cell := wall_layer.local_to_map(wall_layer.to_local(probe + off))
				var src := wall_layer.get_cell_source_id(cell)
				var td := wall_layer.get_cell_tile_data(cell)
				if src == -1 or td == null or td.get_collision_polygons_count(0) > 0:
					all_clear = false
					break
			if all_clear:
				return wall_layer.to_global(wall_layer.map_to_local(center_cell))
	return desired_pos


func _get_difficulty_multipliers() -> Dictionary:
	var sv := get_node_or_null("/root/SaveManager")
	var sm := get_node_or_null("/root/SceneManager")
	var diff_id := String(sm.call("get_difficulty")) if sm != null and sm.has_method("get_difficulty") else "normal"
	var loop_n := int(sm.call("get_endless_loop")) if sm != null and sm.has_method("get_endless_loop") else 0
	var endless_steps := maxi(_current_wave - 1, 0) if endless_arena_mode else 0
	var cfg: Dictionary = sv.call("get_difficulty_config", diff_id) if sv != null and sv.has_method("get_difficulty_config") else {}
	var base_hp := float(cfg.get("hp_mult", 1.0))
	var base_dmg := float(cfg.get("dmg_mult", 1.0))
	var base_spd := float(cfg.get("atk_spd", 1.0))
	var base_rew := float(cfg.get("reward_mult", 1.0))
	var elite_bonus := float(cfg.get("elite_bonus", 0.0))
	return {
		"id": String(cfg.get("id", diff_id)),
		"label": String(cfg.get("label", "NORMAL")),
		"loop": loop_n,
		"hp_mult": base_hp * (1.0 + 0.28 * float(loop_n) + 0.14 * float(endless_steps)),
		"dmg_mult": base_dmg * (1.0 + 0.18 * float(loop_n) + 0.08 * float(endless_steps)),
		"atk_spd": minf(base_spd * (1.0 + 0.08 * float(loop_n) + 0.04 * float(endless_steps)), 2.2),
		"reward_mult": base_rew * (1.0 + 0.35 * float(loop_n) + 0.15 * float(endless_steps)),
		"elite_bonus": elite_bonus + 0.10 * float(loop_n) + 0.05 * float(endless_steps),
	}


func get_style_tier() -> int:
	return _get_style_tier()


func _get_style_tier(streak: int = -1) -> int:
	var s := _kill_streak if streak < 0 else streak
	if s >= 8:
		return 4
	if s >= 5:
		return 3
	if s >= 3:
		return 2
	if s >= 2:
		return 1
	return 0


func _get_style_loot_multiplier() -> float:
	match _get_style_tier():
		4: return 2.00
		3: return 1.75
		2: return 1.50
		1: return 1.25
		_: return 1.0


func add_run_gold(amount: int) -> int:
	if amount <= 0:
		return 0
	var diff_mult := float(_get_difficulty_multipliers().get("reward_mult", 1.0))
	var gained := maxi(roundi(float(amount) * _get_fortune_multiplier() * _get_style_loot_multiplier() * diff_mult), 1)
	if SceneManager != null and SceneManager.has_run_perk("greed_stamp"):
		gained *= 2
	var mm := get_node_or_null("/root/ModMenu")
	if mm != null and bool(mm.get("loot_mult_10x")):
		gained *= 10
	_run_gold += gained
	_refresh_currency_hud()
	return gained


func spend_run_gold(amount: int) -> bool:
	var mm := get_node_or_null("/root/ModMenu")
	if mm != null and bool(mm.get("infinite_gold")) and amount >= 0:
		return true
	if amount < 0 or _run_gold < amount:
		return false
	_run_gold -= amount
	_refresh_currency_hud()
	return true


func add_run_shards(amount: int) -> int:
	if amount <= 0:
		return 0
	var diff_mult := float(_get_difficulty_multipliers().get("reward_mult", 1.0))
	var gained := maxi(roundi(float(amount) * _get_fortune_multiplier() * _get_style_loot_multiplier() * diff_mult), 1)
	if SceneManager != null and SceneManager.has_run_perk("greed_stamp"):
		gained *= 2
	var mm := get_node_or_null("/root/ModMenu")
	if mm != null and bool(mm.get("loot_mult_10x")):
		gained *= 10
	_shards_earned += gained
	_refresh_currency_hud()
	return gained


func _refresh_currency_hud() -> void:
	if not is_instance_valid(_currency_label):
		return
	var sv := get_node_or_null("/root/SaveManager")
	var mm := get_node_or_null("/root/ModMenu")
	var inf_gold := mm != null and bool(mm.get("infinite_gold"))
	var inf_shards := mm != null and bool(mm.get("infinite_shards"))
	var bank_shards := int(sv.call("get_shards")) if sv != null and sv.has_method("get_shards") else 0
	var gold_str := "INF" if inf_gold else str(_run_gold)
	var shard_str := "INF" if inf_shards else str(bank_shards)
	_currency_label.text = "GOLD: %s   •   SHARDS: %s (+%d)" % [gold_str, shard_str, _carryover_shards + _shards_earned]


func _refresh_hero_perks_hud() -> void:
	if not is_instance_valid(_perks_label):
		return
	var sv := get_node_or_null("/root/SaveManager")
	var hero_id := String(sv.get("selected_hero")) if sv != null else "vanguard"
	var hero := HERO_CATALOG.get_hero(hero_id)
	var txt := "HERO: %s" % String(hero["name"])
	var sm := get_node_or_null("/root/SceneManager")
	if sm != null and sm.has_method("get_run_perks"):
		var perks: Array = sm.call("get_run_perks")
		if not perks.is_empty():
			var names: Array[String] = []
			for pid in perks:
				var p_info := PERK_CATALOG.get_perk(String(pid))
				if not p_info.is_empty():
					names.append(String(p_info["title"]))
			if not names.is_empty():
				txt += "\nPERKS: " + ", ".join(names)
	_perks_label.text = txt


func _setup_wave_hud() -> void:
	if not _offline_mode or not is_instance_valid(hud_layer):
		return

	_wave_label = Label.new()
	_wave_label.name = "WaveLabel"
	_wave_label.anchor_left = 1.0
	_wave_label.anchor_right = 1.0
	_wave_label.offset_left = -430.0
	_wave_label.offset_top = 96.0
	_wave_label.offset_right = -63.0
	_wave_label.offset_bottom = 124.0
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UI_THEME.style_label(_wave_label, 14, UI_THEME.COL_INK_DARK, Color(1, 1, 1, 0.92), 4)
	hud_layer.add_child(_wave_label)

	_banner_label = Label.new()
	_banner_label.name = "BannerLabel"
	_banner_label.anchor_left = 0.5
	_banner_label.anchor_right = 0.5
	_banner_label.anchor_top = 0.0
	_banner_label.offset_left = -310.0
	_banner_label.offset_top = 88.0
	_banner_label.offset_right = 310.0
	_banner_label.offset_bottom = 136.0
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UI_THEME.style_label(_banner_label, 22, UI_THEME.COL_GOLD, UI_THEME.COL_INK_DARK, 6)
	_banner_label.visible = false
	hud_layer.add_child(_banner_label)


func _setup_style_combo_hud() -> void:
	if not is_instance_valid(hud_layer):
		return
	_style_panel = PanelContainer.new()
	_style_panel.name = "StyleGaugePanel"
	_style_panel.anchor_left = 1.0
	_style_panel.anchor_right = 1.0
	_style_panel.offset_left = -228.0
	_style_panel.offset_top = 266.0
	_style_panel.offset_right = -63.0
	_style_panel.offset_bottom = 334.0
	_style_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_panel.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(Color(0.08, 0.10, 0.15, 0.88), UI_THEME.COL_GOLD, 2, 10, 6))
	_style_panel.visible = false
	hud_layer.add_child(_style_panel)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 8)
	m.add_theme_constant_override("margin_right", 8)
	m.add_theme_constant_override("margin_top", 6)
	m.add_theme_constant_override("margin_bottom", 6)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_panel.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(vb)

	_style_rank_lbl = Label.new()
	_style_rank_lbl.name = "StyleRankLabel"
	_style_rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI_THEME.style_label(_style_rank_lbl, 13, UI_THEME.COL_GOLD, UI_THEME.COL_INK_DARK, 3)
	vb.add_child(_style_rank_lbl)

	_style_bonus_lbl = Label.new()
	_style_bonus_lbl.name = "StyleBonusLabel"
	_style_bonus_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI_THEME.style_label(_style_bonus_lbl, 9, UI_THEME.COL_CYAN)
	vb.add_child(_style_bonus_lbl)

	_style_decay_bar = ProgressBar.new()
	_style_decay_bar.name = "StyleDecayBar"
	_style_decay_bar.custom_minimum_size = Vector2(0.0, 8.0)
	_style_decay_bar.max_value = STYLE_WINDOW_MAX
	_style_decay_bar.value = 0.0
	_style_decay_bar.show_percentage = false
	_style_decay_fill = UI_THEME.style_progress_bar(_style_decay_bar, UI_THEME.COL_CYAN, Color(0.14, 0.16, 0.22, 0.9), 4)
	vb.add_child(_style_decay_bar)


func _refresh_style_hud() -> void:
	if not is_instance_valid(_style_panel):
		return
	if _kill_streak <= 0 or _kill_streak_timer <= 0.0:
		_style_panel.visible = false
		_style_last_tier = 0
		return
	_style_panel.visible = true
	var tier := _get_style_tier()
	var title := "STREAK x%d" % _kill_streak
	var col := UI_THEME.COL_PARCHMENT
	match tier:
		1:
			title = "2x CHAIN (%d)" % _kill_streak
			col = UI_THEME.COL_CYAN
		2:
			title = "3x FURY (%d)" % _kill_streak
			col = UI_THEME.COL_GOLD
		3:
			title = "5x CARNAGE (%d)" % _kill_streak
			col = Color(1.0, 0.56, 0.16, 1.0)
		4:
			title = "UNSTOPPABLE! (%d)" % _kill_streak
			col = Color(1.0, 0.26, 0.36, 1.0)
	var mult_pct := roundi((_get_style_loot_multiplier() - 1.0) * 100.0)
	if is_instance_valid(_style_rank_lbl):
		_style_rank_lbl.text = title
		_style_rank_lbl.add_theme_color_override("font_color", col)
	if is_instance_valid(_style_bonus_lbl):
		_style_bonus_lbl.text = "+%d%% GOLD & SHARDS" % mult_pct if mult_pct > 0 else "KEEP CHAINING!"
	if is_instance_valid(_style_decay_bar):
		_style_decay_bar.value = _kill_streak_timer
	if _style_decay_fill != null:
		_style_decay_fill.bg_color = col
	if tier > _style_last_tier:
		_style_last_tier = tier
		_style_panel.pivot_offset = _style_panel.size * 0.5
		_style_panel.scale = Vector2(1.16, 1.16)
		var tw := _style_panel.create_tween()
		tw.tween_property(_style_panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_parry_chime") and tier >= 2:
			am.call("play_parry_chime")


func register_style_parry() -> void:
	if not _offline_mode or _run_finished:
		return
	_kill_streak += 1
	if _kill_streak > _best_kill_streak:
		_best_kill_streak = _kill_streak
	_kill_streak_timer = STYLE_WINDOW_MAX
	var p_parry := get_tree().get_first_node_in_group("player")
	if is_instance_valid(p_parry) and p_parry.has_method("add_ink_burst_charge"):
		p_parry.call("add_ink_burst_charge", 24.0)
	var sv_p := get_node_or_null("/root/SaveManager")
	if sv_p != null and sv_p.has_method("record_parry"):
		sv_p.call("record_parry")
	_refresh_style_hud()


func _setup_boss_hud() -> void:
	if not is_instance_valid(hud_layer):
		return
	_boss_hud_panel = PanelContainer.new()
	_boss_hud_panel.name = "BossHudPanel"
	_boss_hud_panel.anchor_left = 0.5
	_boss_hud_panel.anchor_right = 0.5
	_boss_hud_panel.offset_left = -168.0
	_boss_hud_panel.offset_top = 12.0
	_boss_hud_panel.offset_right = 168.0
	_boss_hud_panel.offset_bottom = 78.0
	_boss_hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_hud_panel.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(Color(0.08, 0.06, 0.10, 0.94), UI_THEME.COL_CRIMSON, 2, 10, 8))
	_boss_hud_panel.visible = false
	hud_layer.add_child(_boss_hud_panel)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_right", 10)
	m.add_theme_constant_override("margin_top", 5)
	m.add_theme_constant_override("margin_bottom", 6)
	_boss_hud_panel.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	m.add_child(vb)

	_boss_name_lbl = Label.new()
	_boss_name_lbl.name = "BossNameLabel"
	_boss_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI_THEME.style_label(_boss_name_lbl, 11, UI_THEME.COL_GOLD, UI_THEME.COL_INK_DARK, 3)
	_boss_name_lbl.text = "THE INK WARLORD • PHASE I"
	vb.add_child(_boss_name_lbl)

	_boss_hp_bar = ProgressBar.new()
	_boss_hp_bar.name = "BossHpBar"
	_boss_hp_bar.custom_minimum_size = Vector2(0.0, 16.0)
	_boss_hp_bar.show_percentage = false
	UI_THEME.style_progress_bar(_boss_hp_bar, UI_THEME.COL_CRIMSON, Color(0.14, 0.10, 0.14, 0.95), 5)
	vb.add_child(_boss_hp_bar)

	_boss_hp_val_lbl = Label.new()
	_boss_hp_val_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_boss_hp_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_hp_val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UI_THEME.style_label(_boss_hp_val_lbl, 10, Color.WHITE, UI_THEME.COL_INK_DARK, 3)
	_boss_hp_bar.add_child(_boss_hp_val_lbl)

	_boss_stagger_bar = ProgressBar.new()
	_boss_stagger_bar.name = "BossStaggerBar"
	_boss_stagger_bar.custom_minimum_size = Vector2(0.0, 6.0)
	_boss_stagger_bar.max_value = 1.0
	_boss_stagger_bar.value = 0.0
	_boss_stagger_bar.show_percentage = false
	UI_THEME.style_progress_bar(_boss_stagger_bar, UI_THEME.COL_GOLD, Color(0.14, 0.14, 0.18, 0.85), 3)
	vb.add_child(_boss_stagger_bar)


func _on_boss_health_changed(cur_hp: int, max_hp: int, stagger_ratio: float, phase: int, boss_name: String) -> void:
	if not is_instance_valid(_boss_hud_panel):
		return
	if cur_hp <= 0:
		_boss_hud_panel.visible = false
		return
	_boss_hud_panel.visible = true
	if is_instance_valid(_boss_name_lbl):
		var ph_tag := "PHASE II (ENRAGED)" if phase >= 2 else "PHASE I"
		_boss_name_lbl.text = "%s • %s" % [boss_name, ph_tag]
		_boss_name_lbl.add_theme_color_override("font_color", UI_THEME.COL_CRIMSON if phase >= 2 else UI_THEME.COL_GOLD)
	if is_instance_valid(_boss_hp_bar):
		_boss_hp_bar.max_value = maxf(float(max_hp), 1.0)
		_boss_hp_bar.value = clampf(float(cur_hp), 0.0, _boss_hp_bar.max_value)
	if is_instance_valid(_boss_hp_val_lbl):
		_boss_hp_val_lbl.text = "%d / %d" % [cur_hp, max_hp]
	if is_instance_valid(_boss_stagger_bar):
		_boss_stagger_bar.value = clampf(stagger_ratio, 0.0, 1.0)


func _on_boss_summon_requested(boss_pos: Vector2) -> void:
	call_deferred("_spawn_boss_summons_deferred", boss_pos)


func _spawn_boss_summons_deferred(boss_pos: Vector2) -> void:
	if not is_inside_tree() or _run_finished:
		return
	var container := get_node_or_null("NPC")
	if container == null:
		container = self
	var summon_scenes: Array[PackedScene] = [SPEAR_SCENE, ARCHER_SCENE]
	for i in range(summon_scenes.size()):
		var en := summon_scenes[i].instantiate() as Node2D
		if en == null:
			continue
		en.scale = Vector2(0.5, 0.5)
		en.set("patrol_enabled", false)
		var off := Vector2(-96.0 if i == 0 else 96.0, 56.0)
		container.add_child(en)
		en.global_position = _resolve_walkable_spawn(boss_pos + off, 80.0, 26.0)
		if _register_enemy(en):
			_alive_enemies += 1
	_update_wave_hud()
	_show_banner("WARLORD SUMMONS GUARDS!", 1.8)


func _toggle_pause() -> void:
	if _pause_menu == null:
		return
	AudioManager.play_button_click()
	if _pause_menu.visible:
		_pause_menu.call("close_menu")
	else:
		_pause_menu.call("open_menu", _offline_mode)


func _restart_run() -> void:
	get_tree().paused = false
	if NetworkClient.is_connected_to_server():
		NetworkClient.disconnect_from_server()
	SceneManager.restart_current_scene()


func _on_end_retry_requested() -> void:
	get_tree().paused = false
	if endless_arena_mode:
		SceneManager.start_endless_game()
	elif _last_run_victory:
		SceneManager.start_new_game()
	else:
		SceneManager.restart_current_scene()


func _return_to_menu() -> void:
	get_tree().paused = false
	if NetworkClient.is_connected_to_server():
		NetworkClient.disconnect_from_server()
	AudioManager.play_button_click()
	SceneManager.go_to_menu()


func _connect_to_player() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		push_warning("HUD: Player node not found.")
		return

	if _offline_mode:
		var run_state: Dictionary = SceneManager.get_run_state()
		if run_state.get("active", false):
			if run_state.has("player_health"):
				var max_hp: int = int(player.get("max_health"))
				var restored_hp: int = clampi(int(run_state["player_health"]), 1, max_hp)
				player.set("current_health", restored_hp)
			if run_state.has("weapon_index") and player.has_method("equip_weapon_index"):
				player.call("equip_weapon_index", int(run_state["weapon_index"]), false)

	if player.has_signal("health_changed"):
		var callback := Callable(self, "_on_health_changed")
		if not player.is_connected("health_changed", callback):
			player.connect("health_changed", callback)

	if player.has_signal("stamina_changed"):
		var stam_cb := Callable(self, "_on_stamina_changed")
		if not player.is_connected("stamina_changed", stam_cb):
			player.connect("stamina_changed", stam_cb)

	if player.has_signal("dash_cooldown_changed"):
		var dash_cb := Callable(self, "_on_dash_cooldown_changed")
		if not player.is_connected("dash_cooldown_changed", dash_cb):
			player.connect("dash_cooldown_changed", dash_cb)

	if player.has_signal("weapon_changed"):
		var weap_cb := Callable(self, "_on_weapon_changed")
		if not player.is_connected("weapon_changed", weap_cb):
			player.connect("weapon_changed", weap_cb)

	if player.has_signal("flask_changed"):
		var fl_cb := Callable(self, "_on_flask_changed")
		if not player.is_connected("flask_changed", fl_cb):
			player.connect("flask_changed", fl_cb)

	if _offline_mode and player.has_signal("player_died"):
		var death_cb := Callable(self, "_on_player_died")
		if not player.is_connected("player_died", death_cb):
			player.connect("player_died", death_cb)

	var current_health: int = int(player.get("current_health"))
	var max_health: int = int(player.get("max_health"))
	_last_player_health = current_health
	_on_health_changed(current_health, max_health)

	if player.get("current_stamina") != null and player.get("max_stamina") != null:
		_on_stamina_changed(
			float(player.get("current_stamina")),
			float(player.get("max_stamina")),
			bool(player.get("is_guard_broken"))
		)

	_on_dash_cooldown_changed(0.0, float(player.get("dash_cooldown")))

	var right_item: Variant = player.get("right_hand_item")
	if is_instance_valid(right_item) and right_item is Node:
		var item_node := right_item as Node
		var w_name := String(item_node.get("item_name")) if item_node.get("item_name") != null else "Sword"
		var w_icon := item_node.get("weapon_icon") as Texture2D
		var loadout: Variant = player.get("weapon_loadout")
		var count: int = loadout.size() if loadout is Array else 1
		_on_weapon_changed(w_name, w_icon, int(player.get("current_weapon_index")), count)
	if player.get("flask_charges") != null and player.get("max_flask_charges") != null:
		_on_flask_changed(int(player.get("flask_charges")), int(player.get("max_flask_charges")), int(player.get("flask_heal_amount")))


func _on_flask_changed(cur_c: int, max_c: int, _heal_amt: int) -> void:
	if not is_instance_valid(_flask_button):
		return
	_flask_button.text = "FLASK [H] (%d/%d)" % [cur_c, max_c]
	_flask_button.disabled = cur_c <= 0
	_flask_button.modulate = Color(0.68, 1.0, 0.72, 1.0) if cur_c > 0 else Color(0.65, 0.68, 0.7, 0.65)


func _on_stamina_changed(
	current_stamina: float,
	max_stamina: float,
	is_guard_broken: bool
) -> void:
	if is_instance_valid(_stamina_bar):
		_stamina_bar.max_value = maxf(max_stamina, 1.0)
		_stamina_bar.value = clampf(current_stamina, 0.0, _stamina_bar.max_value)
	if _stamina_fill_style != null:
		_stamina_fill_style.bg_color = (
			UI_THEME.COL_CRIMSON
			if is_guard_broken
			else UI_THEME.COL_GOLD
		)
	if is_instance_valid(_stamina_value_label):
		if is_guard_broken:
			_stamina_value_label.text = "GUARD BROKEN!"
		else:
			_stamina_value_label.text = "GUARD %d%%" % roundi((current_stamina / maxf(max_stamina, 1.0)) * 100.0)
	if is_instance_valid(_joystick_control) and _joystick_control.has_method("set_shield_guard_broken"):
		_joystick_control.call("set_shield_guard_broken", is_guard_broken)


func _on_dash_cooldown_changed(remaining: float, total: float) -> void:
	var safe_total := maxf(total, 0.05)
	var ready_ratio := clampf(1.0 - (remaining / safe_total), 0.0, 1.0)
	if is_instance_valid(_dash_bar):
		_dash_bar.max_value = 1.0
		_dash_bar.value = ready_ratio
	if _dash_fill_style != null:
		_dash_fill_style.bg_color = (
			Color(0.28, 0.75, 0.92, 1.0)
			if remaining <= 0.0
			else Color(0.55, 0.62, 0.68, 1.0)
		)
	if is_instance_valid(_dash_label):
		_dash_label.text = "DASH READY" if remaining <= 0.0 else "DASH %.1fs" % remaining
	if is_instance_valid(_joystick_control) and _joystick_control.has_method("set_dash_cooldown_visual"):
		_joystick_control.call("set_dash_cooldown_visual", remaining, safe_total)


func _on_weapon_changed(
	weapon_name: String,
	weapon_icon: Texture2D,
	weapon_index: int,
	weapon_count: int
) -> void:
	if is_instance_valid(_weapon_icon):
		_weapon_icon.texture = weapon_icon
	if is_instance_valid(_weapon_label):
		var sv := get_node_or_null("/root/SaveManager")
		var wid := WEAPON_CATALOG.id_from_item_name(weapon_name)
		var lv := int(sv.call("get_weapon_level", wid)) if sv != null and sv.has_method("get_weapon_level") else 1
		var lv_tag := " LV%d" % lv if lv > 1 else ""
		_weapon_label.text = "%d/%d %s%s [Q]" % [
			weapon_index + 1,
			maxi(weapon_count, 1),
			weapon_name.to_upper(),
			lv_tag
		]


func _on_weapon_slot_pressed() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if is_instance_valid(player) and player.has_method("swap_weapon"):
		player.call("swap_weapon")


func _on_health_changed(current_health: int, max_health: int) -> void:
	if _last_player_health >= 0 and current_health < _last_player_health:
		_damage_taken += _last_player_health - current_health
		_vignette_flash = 0.85
		if _kill_streak > 0:
			_kill_streak = 0
			_kill_streak_timer = 0.0
			_refresh_style_hud()
	_last_player_health = current_health
	_low_hp_ratio = float(current_health) / maxf(float(max_health), 1.0)
	health_bar.max_value = max_health
	health_bar.value = current_health
	if _hp_fill_style != null:
		_hp_fill_style.bg_color = UI_THEME.COL_CRIMSON if _low_hp_ratio <= 0.35 else (UI_THEME.COL_GOLD if _low_hp_ratio <= 0.65 else UI_THEME.COL_EMERALD)
	if is_instance_valid(_hp_value_label):
		_hp_value_label.text = "HP %d / %d" % [current_health, max_health]


func _update_damage_vignette(delta: float) -> void:
	if not is_instance_valid(_damage_vignette):
		return
	if _vignette_flash <= 0.0 and (_low_hp_ratio > 0.35 or _low_hp_ratio <= 0.0):
		if _damage_vignette.modulate.a > 0.0:
			_damage_vignette.modulate.a = 0.0
		return
	_vignette_flash = maxf(_vignette_flash - delta * 2.8, 0.0)
	var low_hp_pulse := 0.0
	if _low_hp_ratio <= 0.35 and _low_hp_ratio > 0.0:
		low_hp_pulse = (0.28 + 0.18 * sin(_elapsed_seconds * 6.5)) * (1.0 - _low_hp_ratio / 0.35)
	_damage_vignette.modulate.a = clampf(maxf(_vignette_flash, low_hp_pulse), 0.0, 0.9)


func _on_player_died() -> void:
	if _run_finished:
		return
	_run_finished = true
	await get_tree().create_timer(0.75).timeout
	if not is_inside_tree():
		return
	_show_end_screen(false)


func _init_offline_encounter() -> void:
	if SceneManager != null and bool(SceneManager.run_state.get("daily_mode", false)):
		seed(int(SceneManager.run_state.get("daily_seed", 20260101)) + level_number)
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("set_music_intensity"):
		am.call("set_music_intensity", "")
	var initial_enemies := get_tree().get_nodes_in_group("enemies")
	_alive_enemies = 0
	for enemy in initial_enemies:
		if _register_enemy(enemy):
			_alive_enemies += 1

	_update_wave_hud()
	var dm := _get_difficulty_multipliers()
	var prefix := ""
	if int(dm["loop"]) > 0:
		prefix += "LOOP %d • " % int(dm["loop"])
	if String(dm["id"]) != "normal":
		prefix += "[%s] " % String(dm["label"])
	if endless_arena_mode:
		_show_banner("%s%s • WAVE 1" % [prefix, level_title], 2.0)
	else:
		_show_banner("%s%s • WAVE 1/%d" % [prefix, level_title, total_waves], 2.0)
	_apply_next_room_modifier()


func _apply_next_room_modifier() -> void:
	if not _offline_mode or SceneManager == null:
		return
	var mod_id := String(SceneManager.run_state.get("next_room_modifier", ""))
	if mod_id.is_empty():
		return
	SceneManager.run_state["next_room_modifier"] = ""
	var p := get_tree().get_first_node_in_group("player")
	match mod_id:
		"gold_room":
			add_run_gold(120)
			_show_banner("GOLD VAULT: +120 RUN GOLD!", 2.2)
		"elite_bounty":
			add_run_shards(25)
			var promoted := 0
			for en in get_tree().get_nodes_in_group("enemy"):
				if is_instance_valid(en) and en.has_method("promote_to_elite") and not en.get("is_elite"):
					en.call("promote_to_elite")
					promoted += 1
					if promoted >= 2:
						break
			_show_banner("ELITE BOUNTY: +25 SHARDS!", 2.2)
		"cursed_shrine":
			var cur_mult := float(SceneManager.run_state.get("cursed_dmg_mult", 1.0))
			SceneManager.run_state["cursed_dmg_mult"] = cur_mult + 0.25
			if is_instance_valid(p):
				var new_max := maxi(int(p.get("max_health")) - 15, 50)
				p.set("max_health", new_max)
				p.set("current_health", mini(int(p.get("current_health")), new_max))
				p.emit_signal("health_changed", int(p.get("current_health")), new_max)
				if p.has_method("_apply_hero_and_run_perks"):
					p.call("_apply_hero_and_run_perks")
			_show_banner("RED-INK SHRINE: +25% DMG / -15 MAX HP!", 2.2)
		"merchant_haven":
			if is_instance_valid(p):
				if p.has_method("heal"):
					p.call("heal", 30)
				if p.has_method("refill_heal_flask"):
					p.call("refill_heal_flask", 1)
			_show_banner("FIELD BAZAAR: +30 HP & FLASK REFILL!", 2.2)


func _register_enemy(enemy: Node) -> bool:
	if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
		return false
	var sv_d := get_node_or_null("/root/SaveManager")
	if sv_d != null and sv_d.has_method("record_enemy_discovery"):
		var nm := String(enemy.name).to_lower()
		var eid := ""
		if nm.contains("spear"): eid = "spear"
		elif nm.contains("dual"): eid = "dual_axe"
		elif nm.contains("archer"): eid = "archer"
		elif nm.contains("gunner"): eid = "gunner"
		elif nm.contains("shieldbearer"): eid = "shieldbearer"
		elif nm.contains("blotter"): eid = "ink_blotter"
		elif nm.contains("warlord") or enemy.is_in_group("boss"): eid = "boss_warlord"
		if not eid.is_empty():
			sv_d.call("record_enemy_discovery", eid)
	var dm := _get_difficulty_multipliers()
	if enemy.has_method("apply_difficulty_scaling"):
		enemy.call("apply_difficulty_scaling", float(dm["hp_mult"]), float(dm["dmg_mult"]), float(dm["atk_spd"]))
	if enemy.has_signal("enemy_defeated"):
		var cb := Callable(self, "_on_enemy_defeated")
		if not enemy.is_connected("enemy_defeated", cb):
			enemy.connect("enemy_defeated", cb)
	if enemy.is_in_group("boss") or enemy.get("is_boss") == true:
		var bh_cb := Callable(self, "_on_boss_health_changed")
		if enemy.has_signal("boss_health_changed") and not enemy.is_connected("boss_health_changed", bh_cb):
			enemy.connect("boss_health_changed", bh_cb)
		var bs_cb := Callable(self, "_on_boss_summon_requested")
		if enemy.has_signal("boss_summon_requested") and not enemy.is_connected("boss_summon_requested", bs_cb):
			enemy.connect("boss_summon_requested", bs_cb)
		_on_boss_health_changed(
			int(enemy.get("current_health")),
			int(enemy.get("max_health")),
			0.0,
			int(enemy.get("phase")) if enemy.get("phase") != null else 1,
			String(enemy.get("boss_title")) if enemy.get("boss_title") != null else "THE INK WARLORD"
		)
	return true


func _on_enemy_defeated(enemy: Node2D) -> void:
	if not _offline_mode or _run_finished:
		return

	_enemies_defeated += 1
	_alive_enemies = maxi(_alive_enemies - 1, 0)
	_update_wave_hud()

	var is_elite: bool = is_instance_valid(enemy) and (enemy.get("is_elite") == true or enemy.has_meta("is_elite"))
	var is_boss_unit: bool = is_instance_valid(enemy) and (enemy.get("is_boss") == true or enemy.is_in_group("boss"))

	var streak_gain := 3 if is_boss_unit else (2 if is_elite else 1)
	_kill_streak += streak_gain
	if _kill_streak > _best_kill_streak:
		_best_kill_streak = _kill_streak
	_kill_streak_timer = STYLE_WINDOW_MAX

	var reward_shards := 5
	if is_boss_unit:
		reward_shards += 50
		var sv_b := get_node_or_null("/root/SaveManager")
		if sv_b != null and sv_b.has_method("record_boss_kill"):
			sv_b.call("record_boss_kill")
		if is_instance_valid(enemy):
			FLOATING_DAMAGE.spawn(self, enemy.global_position + Vector2(0.0, -48.0), "WARLORD VANQUISHED! +50 SHARDS", UI_THEME.COL_GOLD, 21)
		if is_instance_valid(_boss_hud_panel):
			_boss_hud_panel.visible = false
	elif is_elite:
		reward_shards += 20
		if is_instance_valid(enemy):
			FLOATING_DAMAGE.spawn(self, enemy.global_position + Vector2(0.0, -42.0), "ELITE SLAIN! +20 SHARDS", UI_THEME.COL_GOLD, 18)

	if is_instance_valid(enemy) and enemy.has_meta("last_hazard_msec"):
		var h_msec := int(enemy.get_meta("last_hazard_msec"))
		if Time.get_ticks_msec() - h_msec <= 1600:
			_hazard_kills += 1
			_kill_streak += 1
			var sv_h := get_node_or_null("/root/SaveManager")
			if sv_h != null and sv_h.has_method("record_hazard_kill"):
				sv_h.call("record_hazard_kill", 1)
			var haz_shards := 45 if (SceneManager != null and SceneManager.has_run_perk("hazard_3x_shards")) else 15
			reward_shards += haz_shards
			var h_src := String(enemy.get_meta("last_hazard_source", "HAZARD"))
			FLOATING_DAMAGE.spawn(self, enemy.global_position + Vector2(0.0, -34.0), "HAZARD KILL! (%s) +%d SHARDS" % [h_src, haz_shards], Color(1.0, 0.72, 0.2, 1.0), 17)
			if SceneManager != null and SceneManager.has_run_perk("chain_barrel_blast"):
				COMBAT_VFX.spawn_explosion_blast(self, enemy.global_position, 120.0, Color("#D9383A"))
				for cand in get_tree().get_nodes_in_group("enemy"):
					if is_instance_valid(cand) and cand is Node2D and cand != enemy and cand.get("is_dead") != true:
						if (cand as Node2D).global_position.distance_to(enemy.global_position) <= 120.0 and cand.has_method("take_damage"):
							cand.call("take_damage", 40, get_tree().get_first_node_in_group("player"))
	add_run_shards(reward_shards + (5 if _kill_streak >= 2 else 0))
	var p_kill := get_tree().get_first_node_in_group("player")
	if is_instance_valid(p_kill) and p_kill.has_method("add_ink_burst_charge"):
		var burst_gain := 28.0 if (is_elite or is_boss_unit) else 18.0
		p_kill.call("add_ink_burst_charge", burst_gain)
	_refresh_style_hud()

	if is_instance_valid(enemy):
		var gold_drop := randi_range(8, 15)
		if is_boss_unit:
			gold_drop = randi_range(45, 70)
		elif is_elite:
			gold_drop = randi_range(18, 28)
		_spawn_coin_drop(enemy.global_position, gold_drop)

	var sm := get_node_or_null("/root/SceneManager")
	if sm != null and sm.has_method("has_run_perk") and bool(sm.call("has_run_perk", "vampiric_strikes")):
		var p := get_tree().get_first_node_in_group("player")
		if is_instance_valid(p) and p.has_method("heal"):
			p.call("heal", 4)
	if _kill_streak >= 2 and is_instance_valid(enemy):
		var streak_text := (
			"DOUBLE KILL!" if _kill_streak == 2
			else ("TRIPLE KILL!" if _kill_streak == 3 else "STREAK x%d!" % _kill_streak)
		)
		FLOATING_DAMAGE.spawn(self, enemy.global_position + Vector2(0.0, -18.0), streak_text, Color(1.0, 0.65, 0.2, 1.0), 19)

	if is_instance_valid(enemy) and (is_elite or is_boss_unit or randf() <= 0.4):
		_spawn_health_pickup(enemy.global_position)

	if _alive_enemies == 0 and not _wave_transition_active:
		if _current_wave >= total_waves and is_instance_valid(enemy):
			COMBAT_VFX.trigger_kill_cam(get_tree(), 0.25, 0.24)
			var p_cam := get_tree().get_first_node_in_group("player")
			if is_instance_valid(p_cam) and p_cam.has_method("trigger_kill_cam_framing"):
				p_cam.call("trigger_kill_cam_framing", enemy.global_position, 0.27)
		_handle_wave_cleared()


func _handle_wave_cleared() -> void:
	_wave_transition_active = true
	_waves_cleared = _current_wave

	if endless_arena_mode:
		var sv_endless := get_node_or_null("/root/SaveManager")
		if sv_endless != null and sv_endless.has_method("update_best_endless_wave"):
			sv_endless.call("update_best_endless_wave", _current_wave)
		var p_e := get_tree().get_first_node_in_group("player") as Node2D
		if is_instance_valid(p_e):
			_spawn_health_pickup(p_e.global_position + Vector2(0.0, -48.0))
		var am_e := get_node_or_null("/root/AudioManager")
		if am_e != null and am_e.has_method("play_wave_fanfare"):
			am_e.call("play_wave_fanfare")

		if _current_wave % 3 == 0:
			_restock_endless_arena()
			_show_banner("WAVE %d CLEAR! RESTOCK + PERK DRAFT" % _current_wave, 1.8)
			await get_tree().create_timer(0.9).timeout
			if not is_inside_tree() or _run_finished:
				return
			var draft := PERK_DRAFT_SCRIPT.new()
			add_child(draft)
			draft.call("show_choices", SceneManager.get_run_perks())
			await draft.perk_selected
			if not is_inside_tree() or _run_finished:
				return
			if is_instance_valid(p_e) and p_e.has_method("_apply_hero_and_run_perks"):
				p_e.call("_apply_hero_and_run_perks")
			_refresh_hero_perks_hud()
			_current_wave += 1
			_spawn_wave(_current_wave)
			_wave_transition_active = false
			return

		_show_banner("ENDLESS WAVE %d CLEARED!" % _current_wave, 1.6)
		await get_tree().create_timer(1.7).timeout
		if not is_inside_tree() or _run_finished:
			return
		_current_wave += 1
		_spawn_wave(_current_wave)
		_wave_transition_active = false
		return

	if _current_wave >= total_waves:
		_floors_cleared = maxi(_floors_cleared, level_number)
		if not next_level_path.is_empty() and ResourceLoader.exists(next_level_path):
			_unlock_floor_exit()
			return

		_run_finished = true
		_show_banner("THE INK WARLORD DEFEATED!", 1.5)
		await get_tree().create_timer(0.95).timeout
		if is_inside_tree():
			_show_endless_choice()
		return

	var player := get_tree().get_first_node_in_group("player") as Node2D
	if is_instance_valid(player):
		_spawn_health_pickup(player.global_position + Vector2(0.0, -48.0))

	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_wave_fanfare"):
		am.call("play_wave_fanfare")
	_show_banner("WAVE %d CLEARED!" % _current_wave, 1.6)
	await get_tree().create_timer(1.8).timeout
	if not is_inside_tree() or _run_finished:
		return

	_current_wave += 1
	_spawn_wave(_current_wave)
	_wave_transition_active = false


func _unlock_floor_exit() -> void:
	_exit_unlocked = true
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		if am.has_method("set_music_intensity"):
			am.call("set_music_intensity", "explore")
		if am.has_method("play_level_clear_fanfare"):
			am.call("play_level_clear_fanfare")
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if is_instance_valid(player):
		_spawn_health_pickup(player.global_position + Vector2(0.0, -48.0))
	_show_banner("FLOOR %d CLEAR! ENTER STAIRS ->" % level_number, 2.5)
	call_deferred("_spawn_level_exit_deferred")


func _spawn_level_exit_deferred() -> void:
	if not is_inside_tree() or is_instance_valid(_active_exit):
		return
	var exit_marker := get_node_or_null("ExitSpawn") as Node2D
	var base_pos := exit_marker.global_position if is_instance_valid(exit_marker) else default_exit_position

	var pool: Array[Dictionary] = [
		{"id": "gold_room", "label": "GOLD VAULT\n+120 GOLD", "col": UI_THEME.HIGHLIGHT_GOLD},
		{"id": "elite_bounty", "label": "ELITE BOUNTY\n+25 SHARDS", "col": UI_THEME.RED_MARGIN},
		{"id": "cursed_shrine", "label": "RED-INK SHRINE\n+25% DMG", "col": UI_THEME.PURPLE_MARKER},
		{"id": "merchant_haven", "label": "FIELD BAZAAR\n+30 HP & FLASK", "col": UI_THEME.COBALT_INK},
	]
	pool.shuffle()
	var offsets := [Vector2(-108.0, 0.0), Vector2(0.0, 0.0), Vector2(108.0, 0.0)]

	for i in range(3):
		var exit_node := LEVEL_EXIT_SCENE.instantiate() as Area2D
		if exit_node == null:
			continue
		exit_node.set("target_scene_path", next_level_path)
		exit_node.set("auto_change_scene", false)
		add_child(exit_node)
		exit_node.global_position = _resolve_walkable_spawn(base_pos + offsets[i], 0.0, 22.0)
		var b: Dictionary = pool[i]
		if exit_node.has_method("configure_branch"):
			exit_node.call("configure_branch", String(b["id"]), String(b["label"]), b["col"])
		exit_node.connect("exit_entered", _on_level_exit_entered)
		if i == 1 or _active_exit == null:
			_active_exit = exit_node
		if is_instance_valid(_atmosphere) and _atmosphere.has_method("attach_exit_beacon"):
			_atmosphere.call("attach_exit_beacon", exit_node)
	_update_exit_direction_hud()


func _on_level_exit_entered(player_node: Node2D) -> void:
	_run_finished = true
	var hp := int(player_node.get("current_health")) if is_instance_valid(player_node) else 100
	var max_hp := int(player_node.get("max_health")) if is_instance_valid(player_node) else 100
	var weap_idx := int(player_node.get("current_weapon_index")) if is_instance_valid(player_node) else 0
	SceneManager.save_floor_carryover(
		hp,
		weap_idx,
		_carryover_enemies_defeated + _enemies_defeated,
		_carryover_damage_taken + _damage_taken,
		_carryover_elapsed + _elapsed_seconds,
		maxi(_floors_cleared, level_number),
		_best_kill_streak,
		_carryover_shards + _shards_earned,
		_carryover_hazard_kills + _hazard_kills,
		_run_gold
	)
	var draft := PERK_DRAFT_SCRIPT.new()
	add_child(draft)
	draft.call("show_choices", SceneManager.get_run_perks())
	draft.connect("perk_selected", func(perk_id: String) -> void:
		SceneManager.add_run_perk(perk_id)
		if perk_id == "vitality_surge":
			SceneManager.run_state["player_health"] = mini(hp + 45, max_hp + 30)
		SceneManager.change_scene(next_level_path)
	)


func _update_exit_direction_hud() -> void:
	if not is_instance_valid(_wave_label) or not is_instance_valid(_active_exit):
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if not is_instance_valid(player):
		_wave_label.text = "EXIT UNLOCKED • FIND STAIRS"
		return
	var delta := _active_exit.global_position - player.global_position
	var dist := int(delta.length())
	var compass := _vector_to_compass(delta)
	_wave_label.text = "STAIRS: %s (%dpx)" % [compass, dist]


func _vector_to_compass(vec: Vector2) -> String:
	if vec.length_squared() < 1.0:
		return "HERE"
	var angle := rad_to_deg(vec.angle())
	if angle >= -22.5 and angle < 22.5:
		return "E"
	if angle >= 22.5 and angle < 67.5:
		return "SE"
	if angle >= 67.5 and angle < 112.5:
		return "S"
	if angle >= 112.5 and angle < 157.5:
		return "SW"
	if angle >= -67.5 and angle < -22.5:
		return "NE"
	if angle >= -112.5 and angle < -67.5:
		return "N"
	if angle >= -157.5 and angle < -112.5:
		return "NW"
	return "W"


func _restock_endless_arena() -> void:
	for ch in get_tree().get_nodes_in_group("chests"):
		if is_instance_valid(ch) and ch.has_method("reset_chest"):
			ch.call("reset_chest")
	for fm in get_tree().get_nodes_in_group("field_merchant"):
		if is_instance_valid(fm) and fm.has_method("restock_for_endless_wave"):
			fm.call("restock_for_endless_wave")
	var breakables := get_node_or_null("Breakables")
	if breakables != null and breakables.get_child_count() < 4:
		call_deferred("_setup_tactical_barrels")
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if is_instance_valid(p) and p.has_method("refill_heal_flask"):
		p.call("refill_heal_flask", 1)
	var col_markers := _get_marker_positions("CollectableSpawn", 24.0)
	if not col_markers.is_empty():
		col_markers.shuffle()
		_spawn_collectable_at(col_markers[0])


func _get_endless_wave_roster(wave_number: int) -> Array[PackedScene]:
	var is_boss := wave_number >= 5 and wave_number % 5 == 0
	if is_boss:
		var escorts: Array[PackedScene] = [ARCHER_SCENE, GUNNER_SCENE]
		var extra := mini(floori(float(wave_number) / 5.0), 3)
		for k in range(extra):
			escorts.append(SPEAR_SCENE if k % 2 == 0 else DUAL_AXE_SCENE)
		return escorts
	var count := clampi(3 + floori(float(wave_number) * 0.5), 4, 12)
	var pool: Array[PackedScene] = [SPEAR_SCENE, ARCHER_SCENE, DUAL_AXE_SCENE, GUNNER_SCENE, SHIELDBEARER_SCENE, INK_BLOTTER_SCENE]
	var out: Array[PackedScene] = []
	for i in range(count):
		out.append(pool[(i + wave_number) % pool.size()])
	return out


func _get_wave_roster(wave_number: int) -> Array[PackedScene]:
	if endless_arena_mode:
		return _get_endless_wave_roster(wave_number)
	if level_number == 1:
		match wave_number:
			2:
				return [SPEAR_SCENE, ARCHER_SCENE, DUAL_AXE_SCENE, GUNNER_SCENE, SPEAR_SCENE]
			3:
				return [DUAL_AXE_SCENE, DUAL_AXE_SCENE, SPEAR_SCENE, ARCHER_SCENE, GUNNER_SCENE, GUNNER_SCENE]
	elif level_number == 2:
		match wave_number:
			2:
				return [SPEAR_SCENE, SHIELDBEARER_SCENE, ARCHER_SCENE, INK_BLOTTER_SCENE, DUAL_AXE_SCENE, GUNNER_SCENE]
			3:
				return [DUAL_AXE_SCENE, SHIELDBEARER_SCENE, GUNNER_SCENE, INK_BLOTTER_SCENE, SPEAR_SCENE, ARCHER_SCENE]
	else:
		match wave_number:
			2:
				return [DUAL_AXE_SCENE, SHIELDBEARER_SCENE, SPEAR_SCENE, ARCHER_SCENE, INK_BLOTTER_SCENE, GUNNER_SCENE, GUNNER_SCENE]
			3:
				return [SPEAR_SCENE, ARCHER_SCENE, GUNNER_SCENE]
	return [SPEAR_SCENE, ARCHER_SCENE]


func _spawn_wave(wave_number: int) -> void:
	var wave_roster := _get_wave_roster(wave_number)
	var container := get_node_or_null("NPC")
	if container == null:
		container = self

	var paths := _get_or_create_wave_paths(container)
	paths.shuffle()

	var gates: Array[Node2D] = []
	var portals_node := get_node_or_null("PortalSpawns")
	if portals_node != null:
		for g in portals_node.get_children():
			if g is Node2D:
				gates.append(g as Node2D)
		gates.shuffle()

	if endless_arena_mode and wave_number >= 3 and wave_number % 3 == 0:
		var mut_pool := ["EXPLOSIVE INK", "SWIFT SKETCH", "ELITE SURGE"]
		var next_mut := String(mut_pool[(wave_number / 3 - 1) % mut_pool.size()])
		if not _endless_mutators.has(next_mut):
			_endless_mutators.append(next_mut)
		_show_banner("MUTATOR ACTIVE: %s!" % next_mut, 2.2)
		if is_instance_valid(_atmosphere) and _atmosphere.has_method("apply_floor_biome"):
			_atmosphere.call("apply_floor_biome", self, 1 + (wave_number / 3))
	if not endless_arena_mode and level_number <= 2 and wave_number == total_waves:
		_show_banner("INK AMBUSH: DEFEAT THE ELITE CAPTAIN!", 2.2)

	var is_boss_wave := (
		(endless_arena_mode and wave_number >= 5 and wave_number % 5 == 0)
		or (not endless_arena_mode and level_number >= 3 and wave_number >= total_waves)
	)
	var dm := _get_difficulty_multipliers()
	var elite_slots := 0
	if not is_boss_wave:
		if endless_arena_mode:
			elite_slots = mini(floori(float(wave_number) * 0.5), 4)
			if _endless_mutators.has("ELITE SURGE"):
				elite_slots += 1
		elif level_number == 1 and wave_number >= 2:
			elite_slots = 1
		elif level_number >= 2:
			elite_slots = 1 if wave_number == 2 else 2
		if int(dm["loop"]) > 0 or String(dm["id"]) == "nightmare":
			elite_slots += 1
		if SceneManager != null and SceneManager.has_run_perk("greed_stamp"):
			elite_slots += 1

	_alive_enemies = 0
	for i in range(wave_roster.size()):
		var scene: PackedScene = wave_roster[i]
		var enemy := scene.instantiate() as Node2D
		if enemy == null:
			continue

		enemy.scale = Vector2(0.5, 0.5)
		if not gates.is_empty():
			enemy.set("patrol_enabled", false)
			var gate_pos := gates[i % gates.size()].global_position + Vector2(randf_range(-24.0, 24.0), randf_range(-24.0, 24.0))
			var safe_pos := _resolve_walkable_spawn(gate_pos, 180.0, 44.0)
			enemy.position = safe_pos
			container.add_child(enemy)
			enemy.global_position = safe_pos
			COMBAT_VFX.spawn_hit_sparks(self, enemy.global_position, Vector2.UP, UI_THEME.COL_CYAN, 7, 0.42)
		elif not paths.is_empty():
			enemy.set("patrol_enabled", true)
			var path: Path2D = paths[i % paths.size()]
			var follower := PathFollow2D.new()
			follower.name = "WaveFollower_%d_%d" % [wave_number, i]
			follower.loop = false
			follower.rotates = false
			path.add_child(follower)
			var path_len := path.curve.get_baked_length() if path.curve != null else 0.0
			if path_len > 0.0:
				follower.progress = path_len * fmod(0.1 + float(i) * 0.23, 0.9)
			enemy.position = Vector2.ZERO
			follower.add_child(enemy)
		else:
			enemy.set("patrol_enabled", false)
			var safe_fallback := _resolve_walkable_spawn(Vector2(960.0, 560.0), 180.0, 44.0)
			enemy.position = safe_fallback
			container.add_child(enemy)
			enemy.global_position = safe_fallback

		if _register_enemy(enemy):
			_alive_enemies += 1
			if elite_slots > 0 and i < elite_slots and enemy.has_method("promote_to_elite"):
				enemy.call("promote_to_elite")

	if is_boss_wave:
		var boss := BOSS_WARLORD_SCRIPT.new() as Node2D
		if boss != null:
			if endless_arena_mode:
				boss.set("boss_title", "THE INK WARLORD • WAVE %d" % wave_number)
			var boss_markers := _get_marker_positions("BossSpawn", 48.0)
			var desired_boss_pos: Vector2 = boss_markers[0] if not boss_markers.is_empty() else (Vector2(960.0, 320.0) if endless_arena_mode else Vector2(1568.0, 672.0))
			var safe_boss_pos := _resolve_walkable_spawn(desired_boss_pos, 220.0, 48.0)
			boss.position = safe_boss_pos
			container.add_child(boss)
			boss.global_position = safe_boss_pos
			COMBAT_VFX.spawn_explosion_blast(self, safe_boss_pos, 110.0, Color(1.0, 0.28, 0.22, 0.85))
			if _register_enemy(boss):
				_alive_enemies += 1

	var am_wave := get_node_or_null("/root/AudioManager")
	if am_wave != null and am_wave.has_method("set_music_intensity"):
		am_wave.call("set_music_intensity", "boss" if is_boss_wave or (not endless_arena_mode and _current_wave >= total_waves) else "")
	_update_wave_hud()
	if is_boss_wave:
		_show_banner("BOSS APPROACHES: THE INK WARLORD!", 2.4)
	elif endless_arena_mode:
		_show_banner("%s • WAVE %d" % [level_title, _current_wave], 1.8)
	else:
		_show_banner("%s • WAVE %d/%d" % [level_title, _current_wave, total_waves], 1.8)


func _get_or_create_wave_paths(container: Node) -> Array[Path2D]:
	var paths: Array[Path2D] = []
	for child in container.get_children():
		if child is Path2D:
			var path := child as Path2D
			for follower in path.get_children():
				if follower is PathFollow2D and follower.get_child_count() == 0:
					follower.queue_free()
			paths.append(path)

	return paths


func _spawn_health_pickup(world_pos: Vector2) -> void:
	call_deferred("_spawn_health_pickup_deferred", world_pos)


func _spawn_health_pickup_deferred(world_pos: Vector2) -> void:
	if not is_inside_tree():
		return
	var pickup := HEALTH_PICKUP_SCENE.instantiate() as Node2D
	if pickup == null:
		return
	add_child(pickup)
	pickup.global_position = world_pos


func _spawn_coin_drop(world_pos: Vector2, amount: int) -> void:
	call_deferred("_spawn_coin_drop_deferred", world_pos, amount)


func _spawn_coin_drop_deferred(world_pos: Vector2, amount: int) -> void:
	if not is_inside_tree():
		return
	var coin := Area2D.new()
	coin.set_script(CURRENCY_SCRIPT)
	coin.call("configure", "gold", amount)
	add_child(coin)
	coin.global_position = world_pos + Vector2(randf_range(-16.0, 16.0), randf_range(-16.0, 16.0))


func _update_wave_hud() -> void:
	if is_instance_valid(_wave_label):
		if endless_arena_mode:
			var sv := get_node_or_null("/root/SaveManager")
			var best_w := maxi(int(sv.get("best_endless_wave")) if sv != null and sv.get("best_endless_wave") != null else 0, _current_wave)
			_wave_label.text = "ENDLESS W%d • BEST W%d • FOES: %d" % [_current_wave, best_w, _alive_enemies]
		else:
			_wave_label.text = "F%d/%d • W%d/%d • ENEMIES: %d" % [
				level_number,
				total_levels,
				_current_wave,
				total_waves,
				_alive_enemies
			]


func _show_banner(text: String, duration: float) -> void:
	if not is_instance_valid(_banner_label):
		return
	_banner_label.text = text
	_banner_label.modulate.a = 0.0
	_banner_label.pivot_offset = Vector2(310.0, 24.0)
	_banner_label.scale = Vector2(0.84, 0.84)
	_banner_label.visible = true
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_banner_label, "modulate:a", 1.0, 0.16)
	tween.tween_property(_banner_label, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.set_parallel(false)
	tween.tween_interval(maxf(duration - 0.50, 0.2))
	tween.tween_property(_banner_label, "modulate:a", 0.0, 0.32)
	tween.tween_callback(func() -> void:
		if is_instance_valid(_banner_label):
			_banner_label.visible = false
	)


func _show_endless_choice() -> void:
	if is_instance_valid(_endless_overlay):
		return
	var next_loop := SceneManager.get_endless_loop() + 1 if SceneManager.has_method("get_endless_loop") else 1
	get_tree().paused = true

	var layer := CanvasLayer.new()
	layer.name = "EndlessChoiceOverlay"
	layer.layer = 75
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_endless_overlay = layer

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.05, 0.09, 0.72)
	layer.add_child(bg)

	var panel := PanelContainer.new()
	panel.name = "EndlessPanel"
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -265.0
	panel.offset_top = -175.0
	panel.offset_right = 265.0
	panel.offset_bottom = 175.0
	panel.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(UI_THEME.COL_SLATE_CARD, UI_THEME.COL_GOLD, 4, 16, 12))
	layer.add_child(panel)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 22)
	m.add_theme_constant_override("margin_right", 22)
	m.add_theme_constant_override("margin_top", 18)
	m.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	m.add_child(vb)

	var title := Label.new()
	title.text = "DUNGEON CONQUERED!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI_THEME.style_label(title, 24, UI_THEME.COL_GOLD, UI_THEME.COL_INK_DARK, 4)
	vb.add_child(title)

	var sub := Label.new()
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.text = (
		"You defeated The Ink Warlord!\n"
		+ "Keep all %d Perks, Weapons & Shards (%d) and enter ENDLESS LOOP %d\n" % [SceneManager.get_run_perks().size(), _carryover_shards + _shards_earned, next_loop]
		+ "for +28%% Enemy HP, +18%% DMG & +35%% SHARDS/GOLD Rewards!"
	)
	UI_THEME.style_label(sub, 12, UI_THEME.COL_PARCHMENT)
	vb.add_child(sub)

	var loop_btn := Button.new()
	loop_btn.name = "LoopDeeperButton"
	loop_btn.text = "LOOP DEEPER (ENDLESS LOOP %d)" % next_loop
	loop_btn.custom_minimum_size = Vector2(0.0, 48.0)
	UI_THEME.style_button(loop_btn, UI_THEME.COL_CRIMSON, Color(1.0, 0.36, 0.42, 1.0), Color(0.76, 0.16, 0.22, 1.0), Color.WHITE, 14, UI_THEME.COL_GOLD)
	loop_btn.pressed.connect(func() -> void:
		AudioManager.play_button_click()
		_begin_endless_loop_transition()
	)
	vb.add_child(loop_btn)

	var claim_btn := Button.new()
	claim_btn.name = "ClaimVictoryButton"
	claim_btn.text = "CLAIM VICTORY & END RUN"
	claim_btn.custom_minimum_size = Vector2(0.0, 44.0)
	UI_THEME.style_button(claim_btn, UI_THEME.COL_GOLD, Color(1.0, 0.88, 0.42, 1.0), Color(0.84, 0.66, 0.16, 1.0), UI_THEME.COL_INK_DARK, 14, UI_THEME.COL_INK_DARK)
	claim_btn.pressed.connect(func() -> void:
		AudioManager.play_button_click()
		if is_instance_valid(_endless_overlay):
			_endless_overlay.queue_free()
			_endless_overlay = null
		_show_end_screen(true)
	)
	vb.add_child(claim_btn)

	UI_THEME.pop_in(panel, 0.22)
	loop_btn.grab_focus()


func _begin_endless_loop_transition() -> void:
	if is_instance_valid(_endless_overlay):
		_endless_overlay.queue_free()
		_endless_overlay = null
	var p := get_tree().get_first_node_in_group("player") as Node2D
	var max_hp := int(p.get("max_health")) if is_instance_valid(p) else 100
	var hp := mini(int(p.get("current_health")) + roundi(float(max_hp) * 0.40), max_hp) if is_instance_valid(p) else 100
	var weap_idx := int(p.get("current_weapon_index")) if is_instance_valid(p) else 0
	SceneManager.save_floor_carryover(
		hp,
		weap_idx,
		_carryover_enemies_defeated + _enemies_defeated,
		_carryover_damage_taken + _damage_taken,
		_carryover_elapsed + _elapsed_seconds,
		maxi(_floors_cleared, level_number),
		_best_kill_streak,
		_carryover_shards + _shards_earned,
		_carryover_hazard_kills + _hazard_kills,
		_run_gold
	)
	var draft := PERK_DRAFT_SCRIPT.new()
	add_child(draft)
	draft.call("show_choices", SceneManager.get_run_perks())
	draft.connect("perk_selected", func(perk_id: String) -> void:
		SceneManager.add_run_perk(perk_id)
		if perk_id == "vitality_surge":
			SceneManager.run_state["player_health"] = mini(hp + 45, max_hp + 30)
		SceneManager.advance_endless_loop()
	)


func _show_end_screen(victory: bool) -> void:
	_last_run_victory = victory
	if _end_screen == null:
		SceneManager.go_to_menu()
		return
	_end_screen.call("show_result", victory, {
		"floors_cleared": _floors_cleared,
		"total_floors": total_levels,
		"waves_cleared": _waves_cleared,
		"total_waves": total_waves,
		"enemies_defeated": _carryover_enemies_defeated + _enemies_defeated,
		"damage_taken": _carryover_damage_taken + _damage_taken,
		"elapsed_seconds": _carryover_elapsed + _elapsed_seconds,
		"best_streak": _best_kill_streak,
		"shards": _carryover_shards + _shards_earned,
		"hazard_kills": _carryover_hazard_kills + _hazard_kills,
		"endless_loop": SceneManager.get_endless_loop() if SceneManager.has_method("get_endless_loop") else 0,
		"endless_mode": endless_arena_mode,
		"endless_wave": _current_wave if endless_arena_mode else 0,
		"difficulty": SceneManager.get_difficulty() if SceneManager.has_method("get_difficulty") else "normal",
	})
