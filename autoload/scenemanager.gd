
extends Node

signal scene_changed(scene_path: String)

const MAIN_MENU_PATH: String = "res://scenes/main_menu.tscn"
const LOADING_SCREEN_PATH: String = "res://scenes/loading_screen.tscn"
const FIRST_DUNGEON_PATH: String = "res://scenes/dungeon_01.tscn"
const ENDLESS_ARENA_PATH: String = "res://scenes/dungeon_endless.tscn"
const DAILY_DUNGEON_PATH: String = "res://scenes/dungeon_daily.tscn"
const SERVER_LIST_PATH: String = "res://scenes/server_list.tscn"

var target_level_path: String = ""
var is_transitioning: bool = false
var run_state: Dictionary = {}


func reset_run_state() -> void:
	run_state.clear()


func save_floor_carryover(
	player_health: int,
	weapon_index: int,
	enemies_defeated: int,
	damage_taken: int,
	elapsed_seconds: float,
	floors_cleared: int,
	best_streak: int = 0,
	shards: int = 0,
	hazard_kills: int = 0,
	run_gold: int = 0
) -> void:
	var existing_perks: Array = get_run_perks()
	var existing_dmg_mult := float(run_state.get("bonus_damage_mult", 1.0))
	var existing_iron := bool(run_state.get("starter_iron", false))
	var existing_loop := int(run_state.get("endless_loop", 0))
	var existing_diff := String(run_state.get("difficulty", _get_saved_difficulty()))
	run_state = {
		"active": true,
		"player_health": player_health,
		"weapon_index": weapon_index,
		"enemies_defeated": enemies_defeated,
		"damage_taken": damage_taken,
		"elapsed_seconds": elapsed_seconds,
		"floors_cleared": floors_cleared,
		"best_streak": best_streak,
		"shards": shards,
		"hazard_kills": hazard_kills,
		"run_gold": run_gold,
		"bonus_damage_mult": existing_dmg_mult,
		"starter_iron": existing_iron,
		"endless_loop": existing_loop,
		"difficulty": existing_diff,
		"perks": existing_perks,
	}


func _get_saved_difficulty() -> String:
	var sv := get_node_or_null("/root/SaveManager")
	if sv != null and sv.get("selected_difficulty") != null:
		return String(sv.get("selected_difficulty"))
	return "normal"


func get_endless_loop() -> int:
	return maxi(int(run_state.get("endless_loop", 0)), 0)


func get_difficulty() -> String:
	return String(run_state.get("difficulty", _get_saved_difficulty()))


func advance_endless_loop() -> void:
	run_state["active"] = true
	run_state["endless_loop"] = get_endless_loop() + 1
	change_scene(FIRST_DUNGEON_PATH)


func add_run_perk(perk_id: String) -> void:
	var perks: Array = get_run_perks()
	if not perks.has(perk_id):
		perks.append(perk_id)
	run_state["perks"] = perks
	run_state["active"] = true


func get_run_perks() -> Array:
	var perks: Variant = run_state.get("perks", [])
	return perks.duplicate() if perks is Array else []


func has_run_perk(perk_id: String) -> bool:
	return get_run_perks().has(perk_id)


func get_run_state() -> Dictionary:
	return run_state


func clear_carryover_health() -> void:
	if run_state.has("player_health"):
		run_state.erase("player_health")


func go_to_menu() -> void:
	reset_run_state()
	change_scene(MAIN_MENU_PATH)


func start_new_game() -> void:
	Engine.time_scale = 1.0
	reset_run_state()
	run_state["difficulty"] = _get_saved_difficulty()
	run_state["endless_loop"] = 0
	run_state["endless_mode"] = false
	change_scene(DAILY_DUNGEON_PATH)


func start_endless_game() -> void:
	Engine.time_scale = 1.0
	reset_run_state()
	run_state["difficulty"] = _get_saved_difficulty()
	run_state["endless_loop"] = 0
	run_state["endless_mode"] = true
	change_scene(ENDLESS_ARENA_PATH)


func start_daily_doodle_game() -> void:
	Engine.time_scale = 1.0
	reset_run_state()
	var sv := get_node_or_null("/root/SaveManager")
	var info: Dictionary = sv.call("get_daily_seed_info") if sv != null and sv.has_method("get_daily_seed_info") else {"seed": 20260101, "hero_id": "vanguard", "difficulty": "normal"}
	run_state["daily_mode"] = true
	run_state["daily_seed"] = int(info.get("seed", 20260101))
	run_state["daily_hero"] = String(info.get("hero_id", "vanguard"))
	run_state["difficulty"] = String(info.get("difficulty", "normal"))
	run_state["endless_loop"] = 0
	run_state["endless_mode"] = false
	change_scene(DAILY_DUNGEON_PATH)

func go_to_server_list() -> void:
	change_scene(SERVER_LIST_PATH)

func change_scene(scene_path: String) -> void:
	if is_transitioning:
		return

	get_tree().paused = false

	if not ResourceLoader.exists(scene_path):
		push_error("Destination scene not found: " + scene_path)
		return

	if not ResourceLoader.exists(LOADING_SCREEN_PATH):
		push_error("Loading screen not found: " + LOADING_SCREEN_PATH)
		return

	target_level_path = scene_path
	is_transitioning = true

	var error := get_tree().change_scene_to_file(LOADING_SCREEN_PATH)

	if error != OK:
		push_error("Could not open loading screen. Error: " + str(error))
		cancel_transition()


func finish_transition(packed_scene: PackedScene) -> Error:
	if not is_transitioning or packed_scene == null:
		return ERR_INVALID_PARAMETER

	var completed_path := target_level_path

	var error := get_tree().change_scene_to_packed(packed_scene)

	if error != OK:
		push_error("Failed to activate scene: " + completed_path)
		cancel_transition()
		return error

	target_level_path = ""
	is_transitioning = false

	scene_changed.emit(completed_path)
	return OK


func cancel_transition() -> void:
	target_level_path = ""
	is_transitioning = false


func restart_current_scene() -> void:
	var current_scene := get_tree().current_scene

	if current_scene == null:
		push_error("There is no current scene to restart.")
		return

	var path := current_scene.scene_file_path

	if path.is_empty():
		push_error("Current scene has no file path.")
		return

	clear_carryover_health()
	change_scene(path)
