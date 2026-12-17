extends Node2D

const PAUSE_MENU_SCENE: PackedScene = preload("res://scenes/pause_menu.tscn")
const END_SCREEN_SCENE: PackedScene = preload("res://scenes/end_screen.tscn")
const HEALTH_PICKUP_SCENE: PackedScene = preload("res://scenes/health_pickup.tscn")
const LEVEL_EXIT_SCENE: PackedScene = preload("res://scenes/level_exit.tscn")
const ARCHER_SCENE: PackedScene = preload("res://scenes/ArcherEnemy.tscn")
const SPEAR_SCENE: PackedScene = preload("res://scenes/SpearEnemy.tscn")
const DUAL_AXE_SCENE: PackedScene = preload("res://scenes/DualAxeEnemy.tscn")
const GUNNER_SCENE: PackedScene = preload("res://scenes/GunnerEnemy.tscn")
const HUD_FONT: Font = preload("res://fonts/EightBitDragon-anqx.ttf")
const BUTTON_STYLE: StyleBox = preload("res://resources/button_style.tres")
const FLOATING_DAMAGE := preload("res://scripts/floating_damage.gd")
const ATMOSPHERE_SCRIPT := preload("res://scripts/atmosphere_controller.gd")
const MINIMAP_SCRIPT := preload("res://scripts/minimap_hud.gd")

@export_group("Level Progression")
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

var _carryover_enemies_defeated: int = 0
var _carryover_damage_taken: int = 0
var _carryover_elapsed: float = 0.0
var _floors_cleared: int = 0
var _atmosphere: Node2D = null
var _minimap: Control = null


func _ready() -> void:
	_offline_mode = not NetworkClient.is_connected_to_server()
	_load_carryover_stats()
	_setup_atmosphere()
	_setup_overlays()
	_setup_combat_hud()
	_setup_wave_hud()
	_setup_minimap_hud()
	call_deferred("_connect_to_player")
	if _offline_mode:
		call_deferred("_init_offline_encounter")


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
	map_panel.offset_left = -215.0
	map_panel.offset_top = 132.0
	map_panel.offset_right = -63.0
	map_panel.offset_bottom = 236.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.09, 0.12, 0.72)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.92, 0.92, 0.92, 0.75)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_right = 8
	style.corner_radius_bottom_left = 8
	map_panel.add_theme_stylebox_override("panel", style)
	hud_layer.add_child(map_panel)
	map_panel.call("setup", self)
	_minimap = map_panel


func _load_carryover_stats() -> void:
	if not _offline_mode:
		return
	var state: Dictionary = SceneManager.get_run_state()
	if state.get("active", false):
		_carryover_enemies_defeated = int(state.get("enemies_defeated", 0))
		_carryover_damage_taken = int(state.get("damage_taken", 0))
		_carryover_elapsed = float(state.get("elapsed_seconds", 0.0))
		_floors_cleared = int(state.get("floors_cleared", 0))


func _process(delta: float) -> void:
	if not _run_finished and not get_tree().paused:
		_elapsed_seconds += delta
		if _kill_streak_timer > 0.0:
			_kill_streak_timer = maxf(_kill_streak_timer - delta, 0.0)
			if _kill_streak_timer <= 0.0:
				_kill_streak = 0
		if _exit_unlocked and is_instance_valid(_active_exit):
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

	_stamina_bar = ProgressBar.new()
	_stamina_bar.name = "StaminaBar"
	_stamina_bar.anchor_left = 1.0
	_stamina_bar.anchor_right = 1.0
	_stamina_bar.offset_left = -376.0
	_stamina_bar.offset_top = 70.0
	_stamina_bar.offset_right = -63.0
	_stamina_bar.offset_bottom = 88.0
	_stamina_bar.show_percentage = false
	_stamina_bar.max_value = 100.0
	_stamina_bar.value = 100.0

	var stamina_bg := StyleBoxFlat.new()
	stamina_bg.bg_color = Color(0.18, 0.18, 0.18, 0.55)
	stamina_bg.border_width_left = 2
	stamina_bg.border_width_top = 2
	stamina_bg.border_width_right = 2
	stamina_bg.border_width_bottom = 2
	stamina_bg.border_color = Color(0, 0, 0, 0.7)
	stamina_bg.corner_radius_top_left = 6
	stamina_bg.corner_radius_top_right = 6
	stamina_bg.corner_radius_bottom_right = 6
	stamina_bg.corner_radius_bottom_left = 6

	_stamina_fill_style = StyleBoxFlat.new()
	_stamina_fill_style.bg_color = Color(0.95, 0.76, 0.18, 1.0)
	_stamina_fill_style.corner_radius_top_left = 5
	_stamina_fill_style.corner_radius_top_right = 5
	_stamina_fill_style.corner_radius_bottom_right = 5
	_stamina_fill_style.corner_radius_bottom_left = 5

	_stamina_bar.add_theme_stylebox_override("background", stamina_bg)
	_stamina_bar.add_theme_stylebox_override("fill", _stamina_fill_style)
	hud_layer.add_child(_stamina_bar)

	_dash_bar = ProgressBar.new()
	_dash_bar.name = "DashCooldownBar"
	_dash_bar.offset_left = 47.0
	_dash_bar.offset_top = 88.0
	_dash_bar.offset_right = 215.0
	_dash_bar.offset_bottom = 112.0
	_dash_bar.show_percentage = false
	_dash_bar.max_value = 1.0
	_dash_bar.value = 1.0

	var dash_bg := stamina_bg.duplicate() as StyleBoxFlat
	_dash_fill_style = StyleBoxFlat.new()
	_dash_fill_style.bg_color = Color(0.28, 0.75, 0.92, 1.0)
	_dash_fill_style.corner_radius_top_left = 5
	_dash_fill_style.corner_radius_top_right = 5
	_dash_fill_style.corner_radius_bottom_right = 5
	_dash_fill_style.corner_radius_bottom_left = 5
	_dash_bar.add_theme_stylebox_override("background", dash_bg)
	_dash_bar.add_theme_stylebox_override("fill", _dash_fill_style)

	_dash_label = Label.new()
	_dash_label.name = "DashLabel"
	_dash_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dash_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dash_label.add_theme_font_override("font", HUD_FONT)
	_dash_label.add_theme_font_size_override("font_size", 11)
	_dash_label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	_dash_label.add_theme_color_override("font_outline_color", Color(0.08, 0.08, 0.08, 1))
	_dash_label.add_theme_constant_override("outline_size", 3)
	_dash_label.text = "DASH READY"
	_dash_bar.add_child(_dash_label)
	hud_layer.add_child(_dash_bar)

	_weapon_button = Button.new()
	_weapon_button.name = "WeaponSlotButton"
	_weapon_button.offset_left = 47.0
	_weapon_button.offset_top = 122.0
	_weapon_button.offset_right = 265.0
	_weapon_button.offset_bottom = 170.0
	_weapon_button.focus_mode = Control.FOCUS_NONE
	_weapon_button.add_theme_stylebox_override("normal", BUTTON_STYLE)
	_weapon_button.add_theme_stylebox_override("pressed", BUTTON_STYLE)
	_weapon_button.add_theme_stylebox_override("hover", BUTTON_STYLE)
	_weapon_button.add_theme_stylebox_override("focus", BUTTON_STYLE)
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
	_wave_label.add_theme_font_override("font", HUD_FONT)
	_wave_label.add_theme_font_size_override("font_size", 15)
	_wave_label.add_theme_color_override("font_color", Color(0.16, 0.16, 0.16, 1))
	_wave_label.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.85))
	_wave_label.add_theme_constant_override("outline_size", 3)
	hud_layer.add_child(_wave_label)

	_banner_label = Label.new()
	_banner_label.name = "BannerLabel"
	_banner_label.anchor_left = 0.5
	_banner_label.anchor_right = 0.5
	_banner_label.anchor_top = 0.0
	_banner_label.offset_left = -280.0
	_banner_label.offset_top = 92.0
	_banner_label.offset_right = 280.0
	_banner_label.offset_bottom = 136.0
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner_label.add_theme_font_override("font", HUD_FONT)
	_banner_label.add_theme_font_size_override("font_size", 22)
	_banner_label.add_theme_color_override("font_color", Color(0.15, 0.15, 0.15, 1))
	_banner_label.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.92))
	_banner_label.add_theme_constant_override("outline_size", 5)
	_banner_label.visible = false
	hud_layer.add_child(_banner_label)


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
	if _last_run_victory:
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
			Color(0.92, 0.28, 0.22, 1.0)
			if is_guard_broken
			else Color(0.95, 0.76, 0.18, 1.0)
		)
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
		_weapon_label.text = "%d/%d %s [Q]" % [
			weapon_index + 1,
			maxi(weapon_count, 1),
			weapon_name.to_upper()
		]


func _on_weapon_slot_pressed() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if is_instance_valid(player) and player.has_method("swap_weapon"):
		player.call("swap_weapon")


func _on_health_changed(current_health: int, max_health: int) -> void:
	if _last_player_health >= 0 and current_health < _last_player_health:
		_damage_taken += _last_player_health - current_health
		_vignette_flash = 0.85
	_last_player_health = current_health
	_low_hp_ratio = float(current_health) / maxf(float(max_health), 1.0)
	health_bar.max_value = max_health
	health_bar.value = current_health


func _update_damage_vignette(delta: float) -> void:
	if not is_instance_valid(_damage_vignette):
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
	var initial_enemies := get_tree().get_nodes_in_group("enemies")
	_alive_enemies = 0
	for enemy in initial_enemies:
		if _register_enemy(enemy):
			_alive_enemies += 1

	_update_wave_hud()
	_show_banner("%s • WAVE 1/%d" % [level_title, total_waves], 1.8)


func _register_enemy(enemy: Node) -> bool:
	if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
		return false
	if enemy.has_signal("enemy_defeated"):
		var cb := Callable(self, "_on_enemy_defeated")
		if not enemy.is_connected("enemy_defeated", cb):
			enemy.connect("enemy_defeated", cb)
	return true


func _on_enemy_defeated(enemy: Node2D) -> void:
	if not _offline_mode or _run_finished:
		return

	_enemies_defeated += 1
	_alive_enemies = maxi(_alive_enemies - 1, 0)
	_update_wave_hud()

	_kill_streak += 1
	_kill_streak_timer = 3.5
	if _kill_streak >= 2 and is_instance_valid(enemy):
		var streak_text := (
			"DOUBLE KILL!" if _kill_streak == 2
			else ("TRIPLE KILL!" if _kill_streak == 3 else "STREAK x%d!" % _kill_streak)
		)
		FLOATING_DAMAGE.spawn(self, enemy.global_position + Vector2(0.0, -18.0), streak_text, Color(1.0, 0.65, 0.2, 1.0), 19)

	if is_instance_valid(enemy) and randf() <= 0.4:
		_spawn_health_pickup(enemy.global_position)

	if _alive_enemies == 0 and not _wave_transition_active:
		_handle_wave_cleared()


func _handle_wave_cleared() -> void:
	_wave_transition_active = true
	_waves_cleared = _current_wave

	if _current_wave >= total_waves:
		_floors_cleared = maxi(_floors_cleared, level_number)
		if not next_level_path.is_empty() and ResourceLoader.exists(next_level_path):
			_unlock_floor_exit()
			return

		_run_finished = true
		_show_banner("DUNGEON CONQUERED!", 1.5)
		await get_tree().create_timer(1.0).timeout
		if is_inside_tree():
			_show_end_screen(true)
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
	if am != null and am.has_method("play_level_clear_fanfare"):
		am.call("play_level_clear_fanfare")
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if is_instance_valid(player):
		_spawn_health_pickup(player.global_position + Vector2(0.0, -48.0))
	_show_banner("FLOOR %d CLEAR! ENTER STAIRS ->" % level_number, 2.5)
	call_deferred("_spawn_level_exit_deferred")


func _spawn_level_exit_deferred() -> void:
	if not is_inside_tree() or is_instance_valid(_active_exit):
		return
	var exit_node := LEVEL_EXIT_SCENE.instantiate() as Area2D
	if exit_node == null:
		return
	exit_node.set("target_scene_path", next_level_path)
	var exit_marker := get_node_or_null("ExitSpawn") as Node2D
	var spawn_pos := exit_marker.global_position if is_instance_valid(exit_marker) else default_exit_position
	add_child(exit_node)
	exit_node.global_position = spawn_pos
	exit_node.connect("exit_entered", _on_level_exit_entered)
	_active_exit = exit_node
	if is_instance_valid(_atmosphere) and _atmosphere.has_method("attach_exit_beacon"):
		_atmosphere.call("attach_exit_beacon", exit_node)
	_update_exit_direction_hud()


func _on_level_exit_entered(player_node: Node2D) -> void:
	_run_finished = true
	var hp := int(player_node.get("current_health")) if is_instance_valid(player_node) else 100
	var weap_idx := int(player_node.get("current_weapon_index")) if is_instance_valid(player_node) else 0
	SceneManager.save_floor_carryover(
		hp,
		weap_idx,
		_carryover_enemies_defeated + _enemies_defeated,
		_carryover_damage_taken + _damage_taken,
		_carryover_elapsed + _elapsed_seconds,
		maxi(_floors_cleared, level_number)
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


func _get_wave_roster(wave_number: int) -> Array[PackedScene]:
	if level_number == 1:
		match wave_number:
			2:
				return [SPEAR_SCENE, ARCHER_SCENE, DUAL_AXE_SCENE, GUNNER_SCENE, SPEAR_SCENE]
			3:
				return [DUAL_AXE_SCENE, DUAL_AXE_SCENE, SPEAR_SCENE, ARCHER_SCENE, GUNNER_SCENE, GUNNER_SCENE]
	elif level_number == 2:
		match wave_number:
			2:
				return [SPEAR_SCENE, SPEAR_SCENE, ARCHER_SCENE, ARCHER_SCENE, DUAL_AXE_SCENE, GUNNER_SCENE]
			3:
				return [DUAL_AXE_SCENE, DUAL_AXE_SCENE, GUNNER_SCENE, GUNNER_SCENE, SPEAR_SCENE, ARCHER_SCENE]
	else:
		match wave_number:
			2:
				return [DUAL_AXE_SCENE, SPEAR_SCENE, SPEAR_SCENE, ARCHER_SCENE, ARCHER_SCENE, GUNNER_SCENE, GUNNER_SCENE]
			3:
				return [DUAL_AXE_SCENE, DUAL_AXE_SCENE, DUAL_AXE_SCENE, SPEAR_SCENE, SPEAR_SCENE, ARCHER_SCENE, GUNNER_SCENE, GUNNER_SCENE]
	return [SPEAR_SCENE, ARCHER_SCENE]


func _spawn_wave(wave_number: int) -> void:
	var wave_roster := _get_wave_roster(wave_number)
	var container := get_node_or_null("NPC")
	if container == null:
		container = self

	var paths := _get_or_create_wave_paths(container)
	paths.shuffle()

	_alive_enemies = 0
	for i in range(wave_roster.size()):
		var scene: PackedScene = wave_roster[i]
		var enemy := scene.instantiate() as Node2D
		if enemy == null:
			continue

		enemy.scale = Vector2(0.5, 0.5)
		enemy.set("patrol_enabled", true)

		if not paths.is_empty():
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
			container.add_child(enemy)

		if _register_enemy(enemy):
			_alive_enemies += 1

	_update_wave_hud()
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


func _update_wave_hud() -> void:
	if is_instance_valid(_wave_label):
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
	_banner_label.modulate.a = 1.0
	_banner_label.visible = true
	var tween := create_tween()
	tween.tween_interval(maxf(duration - 0.35, 0.2))
	tween.tween_property(_banner_label, "modulate:a", 0.0, 0.35)
	tween.tween_callback(func() -> void:
		if is_instance_valid(_banner_label):
			_banner_label.visible = false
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
	})
