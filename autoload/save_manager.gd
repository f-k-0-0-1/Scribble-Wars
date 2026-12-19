extends Node
## Persistent settings, run records, hero selection, and clear-grade calculator.

const DEFAULT_SAVE_PATH := "user://save.cfg"
const HUD_LAYOUT := preload("res://scripts/hud_layout_data.gd")

var save_path: String = DEFAULT_SAVE_PATH

var music_volume: float = 0.35
var sfx_volume: float = 0.60
var haptics_enabled: bool = true
var haptics_intensity: float = 0.8
var touch_scale: float = 1.0
var touch_opacity: float = 0.85
var screen_shake_scale: float = 1.0
var damage_numbers_enabled: bool = true
var auto_aim_enabled: bool = true
var selected_hero: String = "vanguard"
var selected_difficulty: String = "normal"
var completed_hints: Array[String] = []

var best_clear_seconds: float = 0.0
var best_rank: String = ""
var best_endless_loop: int = 0
var best_endless_wave: int = 0
var total_runs: int = 0
var total_wins: int = 0
var total_kills: int = 0
var best_streak: int = 0
var total_shards: int = 0

var unlocked_weapons: Array[String] = ["sword"]
var weapon_levels: Dictionary = {"sword": 1}
var stat_upgrades: Dictionary = {
	"vitality": 0,
	"buckler": 0,
	"agility": 0,
	"fortune": 0,
	"alchemist": 0,
}
var queued_run_boosts: Array[String] = []

var discovered_enemies: Array[String] = []
var total_parries: int = 0
var total_hazard_kills: int = 0
var total_boss_kills: int = 0
var unlocked_milestones: Array[String] = []
var daily_best_records: Dictionary = {}
var hud_active_slot: int = 1
var hud_grid_snap: bool = true
var hud_slots: Dictionary = {}


func _ready() -> void:
	load_data()


func load_data() -> void:
	var cfg := ConfigFile.new()
	var err := cfg.load(save_path)
	if err != OK:
		return

	music_volume = clampf(float(cfg.get_value("settings", "music_volume", 0.35)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("settings", "sfx_volume", 0.60)), 0.0, 1.0)
	haptics_enabled = bool(cfg.get_value("settings", "haptics_enabled", true))
	haptics_intensity = clampf(float(cfg.get_value("settings", "haptics_intensity", 0.8)), 0.35, 1.0)
	touch_scale = clampf(float(cfg.get_value("settings", "touch_scale", 1.0)), 0.70, 1.40)
	touch_opacity = clampf(float(cfg.get_value("settings", "touch_opacity", 0.85)), 0.35, 1.0)
	screen_shake_scale = clampf(float(cfg.get_value("settings", "screen_shake_scale", 1.0)), 0.0, 1.0)
	damage_numbers_enabled = bool(cfg.get_value("settings", "damage_numbers_enabled", true))
	auto_aim_enabled = bool(cfg.get_value("settings", "auto_aim_enabled", true))
	selected_hero = String(cfg.get_value("settings", "selected_hero", "vanguard"))
	var saved_hints: Variant = cfg.get_value("onboarding", "completed_hints", [])
	completed_hints.clear()
	if saved_hints is Array:
		for h in saved_hints:
			var hs := String(h)
			if not hs.is_empty() and not completed_hints.has(hs):
				completed_hints.append(hs)
	selected_difficulty = String(cfg.get_value("settings", "selected_difficulty", "normal")).to_lower()
	if not ["normal", "hard", "nightmare"].has(selected_difficulty):
		selected_difficulty = "normal"

	best_clear_seconds = maxf(float(cfg.get_value("records", "best_clear_seconds", 0.0)), 0.0)
	best_rank = String(cfg.get_value("records", "best_rank", ""))
	best_endless_loop = maxi(int(cfg.get_value("records", "best_endless_loop", 0)), 0)
	best_endless_wave = maxi(int(cfg.get_value("records", "best_endless_wave", 0)), 0)
	total_runs = maxi(int(cfg.get_value("records", "total_runs", 0)), 0)
	total_wins = maxi(int(cfg.get_value("records", "total_wins", 0)), 0)
	total_kills = maxi(int(cfg.get_value("records", "total_kills", 0)), 0)
	best_streak = maxi(int(cfg.get_value("records", "best_streak", 0)), 0)
	total_shards = maxi(int(cfg.get_value("records", "total_shards", 0)), 0)

	var saved_weapons: Variant = cfg.get_value("armory", "unlocked_weapons", ["sword"])
	unlocked_weapons = ["sword"]
	if saved_weapons is Array:
		for wid in saved_weapons:
			var s := String(wid).to_lower()
			if not s.is_empty() and not unlocked_weapons.has(s):
				unlocked_weapons.append(s)

	var saved_levels: Variant = cfg.get_value("armory", "weapon_levels", {"sword": 1})
	weapon_levels = {"sword": 1}
	if saved_levels is Dictionary:
		for k in (saved_levels as Dictionary).keys():
			weapon_levels[String(k).to_lower()] = clampi(int((saved_levels as Dictionary)[k]), 1, 5)
	if not weapon_levels.has("sword"):
		weapon_levels["sword"] = 1

	var saved_stats: Variant = cfg.get_value("armory", "stat_upgrades", {})
	if saved_stats is Dictionary:
		for k in stat_upgrades.keys():
			if (saved_stats as Dictionary).has(k):
				stat_upgrades[k] = clampi(int((saved_stats as Dictionary)[k]), 0, 5)

	var saved_boosts: Variant = cfg.get_value("armory", "queued_run_boosts", [])
	queued_run_boosts.clear()
	if saved_boosts is Array:
		for b in saved_boosts:
			var bs := String(b)
			if not bs.is_empty() and not queued_run_boosts.has(bs):
				queued_run_boosts.append(bs)

	var saved_enemies: Variant = cfg.get_value("compendium", "discovered_enemies", [])
	discovered_enemies.clear()
	if saved_enemies is Array:
		for eid in saved_enemies:
			var s := String(eid)
			if not s.is_empty() and not discovered_enemies.has(s):
				discovered_enemies.append(s)
	total_parries = maxi(int(cfg.get_value("compendium", "total_parries", 0)), 0)
	total_hazard_kills = maxi(int(cfg.get_value("compendium", "total_hazard_kills", 0)), 0)
	total_boss_kills = maxi(int(cfg.get_value("compendium", "total_boss_kills", 0)), 0)
	var saved_ms: Variant = cfg.get_value("compendium", "unlocked_milestones", [])
	unlocked_milestones.clear()
	if saved_ms is Array:
		for mid in saved_ms:
			var ms := String(mid)
			if not ms.is_empty() and not unlocked_milestones.has(ms):
				unlocked_milestones.append(ms)
	var saved_daily: Variant = cfg.get_value("daily", "best_records", {})
	daily_best_records = saved_daily.duplicate() if saved_daily is Dictionary else {}

	hud_active_slot = clampi(int(cfg.get_value("hud_customization", "active_slot", 1)), 1, 3)
	hud_grid_snap = bool(cfg.get_value("hud_customization", "grid_snap", true))
	var saved_slots: Variant = cfg.get_value("hud_customization", "slots", {})
	hud_slots = {}
	if saved_slots is Dictionary:
		for sk in (saved_slots as Dictionary).keys():
			var s_idx := clampi(int(sk), 1, 3)
			var raw_l: Variant = (saved_slots as Dictionary)[sk]
			if raw_l is Dictionary:
				hud_slots[str(s_idx)] = HUD_LAYOUT.sanitize_layout(raw_l as Dictionary)


func save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "music_volume", music_volume)
	cfg.set_value("settings", "sfx_volume", sfx_volume)
	cfg.set_value("settings", "haptics_enabled", haptics_enabled)
	cfg.set_value("settings", "haptics_intensity", haptics_intensity)
	cfg.set_value("settings", "touch_scale", touch_scale)
	cfg.set_value("settings", "touch_opacity", touch_opacity)
	cfg.set_value("settings", "screen_shake_scale", screen_shake_scale)
	cfg.set_value("settings", "damage_numbers_enabled", damage_numbers_enabled)
	cfg.set_value("settings", "auto_aim_enabled", auto_aim_enabled)
	cfg.set_value("settings", "selected_hero", selected_hero)
	cfg.set_value("onboarding", "completed_hints", completed_hints)
	cfg.set_value("settings", "selected_difficulty", selected_difficulty)

	cfg.set_value("records", "best_clear_seconds", best_clear_seconds)
	cfg.set_value("records", "best_rank", best_rank)
	cfg.set_value("records", "best_endless_loop", best_endless_loop)
	cfg.set_value("records", "best_endless_wave", best_endless_wave)
	cfg.set_value("records", "total_runs", total_runs)
	cfg.set_value("records", "total_wins", total_wins)
	cfg.set_value("records", "total_kills", total_kills)
	cfg.set_value("records", "best_streak", best_streak)
	cfg.set_value("records", "total_shards", total_shards)

	cfg.set_value("armory", "unlocked_weapons", unlocked_weapons)
	cfg.set_value("armory", "weapon_levels", weapon_levels)
	cfg.set_value("armory", "stat_upgrades", stat_upgrades)
	cfg.set_value("armory", "queued_run_boosts", queued_run_boosts)
	cfg.set_value("compendium", "discovered_enemies", discovered_enemies)
	cfg.set_value("compendium", "total_parries", total_parries)
	cfg.set_value("compendium", "total_hazard_kills", total_hazard_kills)
	cfg.set_value("compendium", "total_boss_kills", total_boss_kills)
	cfg.set_value("compendium", "unlocked_milestones", unlocked_milestones)
	cfg.set_value("daily", "best_records", daily_best_records)
	cfg.set_value("hud_customization", "schema_version", 1)
	cfg.set_value("hud_customization", "active_slot", hud_active_slot)
	cfg.set_value("hud_customization", "grid_snap", hud_grid_snap)
	cfg.set_value("hud_customization", "slots", hud_slots)
	cfg.save(save_path)


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	save_data()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	save_data()


func set_haptics_enabled(enabled: bool) -> void:
	haptics_enabled = enabled
	save_data()


func set_haptics_intensity(value: float) -> void:
	haptics_intensity = clampf(value, 0.35, 1.0)
	save_data()


func set_touch_scale(value: float) -> void:
	touch_scale = clampf(value, 0.70, 1.40)
	save_data()


func set_touch_opacity(value: float) -> void:
	touch_opacity = clampf(value, 0.35, 1.0)
	save_data()


func set_screen_shake_scale(value: float) -> void:
	screen_shake_scale = clampf(value, 0.0, 1.0)
	save_data()


func set_damage_numbers_enabled(enabled: bool) -> void:
	damage_numbers_enabled = enabled
	save_data()


func set_auto_aim_enabled(enabled: bool) -> void:
	auto_aim_enabled = enabled
	save_data()


func is_hint_completed(hint_id: String) -> bool:
	return completed_hints.has(hint_id)


func mark_hint_completed(hint_id: String) -> void:
	if hint_id.is_empty() or completed_hints.has(hint_id):
		return
	completed_hints.append(hint_id)
	save_data()


func reset_hints() -> void:
	completed_hints.clear()
	save_data()


func set_selected_hero(hero_id: String) -> void:
	selected_hero = hero_id
	save_data()


func set_selected_difficulty(diff_id: String) -> void:
	var key := diff_id.to_lower()
	if not ["normal", "hard", "nightmare"].has(key):
		key = "normal"
	selected_difficulty = key
	save_data()


func get_difficulty_config(diff_id: String = "") -> Dictionary:
	var key := (diff_id if not diff_id.is_empty() else selected_difficulty).to_lower()
	match key:
		"hard":
			return {
				"id": "hard",
				"label": "HARD",
				"desc": "Foes +35% HP, +30% DMG, +15% Speed • +50% Shards",
				"hp_mult": 1.35,
				"dmg_mult": 1.30,
				"atk_spd": 1.15,
				"reward_mult": 1.50,
				"elite_bonus": 0.14,
				"color": Color(0.96, 0.65, 0.18, 1.0),
			}
		"nightmare":
			return {
				"id": "nightmare",
				"label": "NIGHTMARE",
				"desc": "Foes +75% HP, +65% DMG, +30% Speed • +100% Shards",
				"hp_mult": 1.75,
				"dmg_mult": 1.65,
				"atk_spd": 1.30,
				"reward_mult": 2.00,
				"elite_bonus": 0.25,
				"color": Color(0.94, 0.26, 0.30, 1.0),
			}
		_:
			return {
				"id": "normal",
				"label": "NORMAL",
				"desc": "Standard dungeon challenge • 1.0x Rewards",
				"hp_mult": 1.0,
				"dmg_mult": 1.0,
				"atk_spd": 1.0,
				"reward_mult": 1.0,
				"elite_bonus": 0.0,
				"color": Color(0.28, 0.80, 0.48, 1.0),
			}


func calculate_grade(victory: bool, stats: Dictionary) -> String:
	var dmg_taken := int(stats.get("damage_taken", 0))
	var elapsed := float(stats.get("elapsed_seconds", 999.0))
	var kills := int(stats.get("enemies_defeated", 0))
	var floors := int(stats.get("floors_cleared", 0))

	if not victory:
		if floors >= 2 or kills >= 15:
			return "C"
		return "D"

	if elapsed <= 210.0 and dmg_taken <= 75:
		return "S"
	if elapsed <= 300.0 and dmg_taken <= 150:
		return "A"
	if elapsed <= 420.0:
		return "B"
	return "C"


func _rank_score(rank: String) -> int:
	match rank:
		"S": return 5
		"A": return 4
		"B": return 3
		"C": return 2
		"D": return 1
		_: return 0


func record_run_result(victory: bool, stats: Dictionary) -> Dictionary:
	var grade := calculate_grade(victory, stats)
	var elapsed := maxf(float(stats.get("elapsed_seconds", 0.0)), 0.0)
	var kills := maxi(int(stats.get("enemies_defeated", 0)), 0)
	var run_streak := maxi(int(stats.get("best_streak", 0)), 0)
	var run_shards := maxi(int(stats.get("shards", 0)), 0)

	total_runs += 1
	total_kills += kills
	total_shards += run_shards
	if run_streak > best_streak:
		best_streak = run_streak

	var is_new_best_time := false
	if victory:
		total_wins += 1
		if elapsed > 0.0 and (best_clear_seconds <= 0.0 or elapsed < best_clear_seconds):
			best_clear_seconds = elapsed
			is_new_best_time = true

	if _rank_score(grade) > _rank_score(best_rank):
		best_rank = grade
	var loop_num := maxi(int(stats.get("endless_loop", 0)), 0)
	if loop_num > best_endless_loop:
		best_endless_loop = loop_num
	var e_wave := maxi(int(stats.get("endless_wave", 0)), 0)
	if e_wave > best_endless_wave:
		best_endless_wave = e_wave

	save_data()
	return {
		"rank": grade,
		"is_new_best_time": is_new_best_time,
		"best_clear_seconds": best_clear_seconds,
		"best_rank": best_rank,
		"total_wins": total_wins,
		"best_streak": best_streak,
		"best_endless_loop": best_endless_loop,
		"best_endless_wave": best_endless_wave,
	}


func update_best_endless_wave(wave_num: int) -> void:
	if wave_num > best_endless_wave:
		best_endless_wave = wave_num
		save_data()


func reset_records() -> void:
	best_clear_seconds = 0.0
	best_rank = ""
	best_endless_loop = 0
	best_endless_wave = 0
	total_runs = 0
	total_wins = 0
	total_kills = 0
	best_streak = 0
	total_shards = 0
	unlocked_weapons = ["sword"]
	weapon_levels = {"sword": 1}
	stat_upgrades = {"vitality": 0, "buckler": 0, "agility": 0, "fortune": 0, "alchemist": 0}
	queued_run_boosts.clear()
	save_data()


func get_shards() -> int:
	var mm := get_node_or_null("/root/ModMenu")
	if mm != null and bool(mm.get("infinite_shards")):
		return maxi(total_shards, 999999)
	return total_shards


func add_shards(amount: int) -> void:
	if amount <= 0:
		return
	total_shards += amount
	save_data()


func spend_shards(amount: int) -> bool:
	var mm := get_node_or_null("/root/ModMenu")
	if mm != null and bool(mm.get("infinite_shards")) and amount >= 0:
		return true
	if amount < 0 or total_shards < amount:
		return false
	total_shards -= amount
	save_data()
	return true


func is_weapon_unlocked(weapon_id: String) -> bool:
	var key := weapon_id.to_lower()
	return key == "sword" or unlocked_weapons.has(key)


func get_unlocked_weapons() -> Array[String]:
	if not unlocked_weapons.has("sword"):
		unlocked_weapons.insert(0, "sword")
	return unlocked_weapons.duplicate()


func get_weapon_level(weapon_id: String) -> int:
	var key := weapon_id.to_lower()
	if not is_weapon_unlocked(key):
		return 0
	return maxi(int(weapon_levels.get(key, 1)), 1)


func unlock_weapon(weapon_id: String, cost: int) -> bool:
	var key := weapon_id.to_lower()
	if is_weapon_unlocked(key):
		return false
	if not spend_shards(cost):
		return false
	unlocked_weapons.append(key)
	weapon_levels[key] = 1
	save_data()
	return true


func upgrade_weapon(weapon_id: String, cost: int, max_level: int = 5) -> bool:
	var key := weapon_id.to_lower()
	if not is_weapon_unlocked(key):
		return false
	var cur := get_weapon_level(key)
	if cur >= max_level:
		return false
	if not spend_shards(cost):
		return false
	weapon_levels[key] = cur + 1
	save_data()
	return true


func get_stat_level(stat_id: String) -> int:
	return clampi(int(stat_upgrades.get(stat_id, 0)), 0, 5)


func upgrade_stat(stat_id: String, cost: int, max_level: int = 5) -> bool:
	if not stat_upgrades.has(stat_id):
		return false
	var cur := get_stat_level(stat_id)
	if cur >= max_level:
		return false
	if not spend_shards(cost):
		return false
	stat_upgrades[stat_id] = cur + 1
	save_data()
	return true


func has_run_boost(boost_id: String) -> bool:
	return queued_run_boosts.has(boost_id)


func buy_run_boost(boost_id: String, cost: int) -> bool:
	if queued_run_boosts.has(boost_id):
		return false
	if not spend_shards(cost):
		return false
	queued_run_boosts.append(boost_id)
	save_data()
	return true


func consume_run_boosts() -> Array[String]:
	if queued_run_boosts.is_empty():
		return []
	var out: Array[String] = queued_run_boosts.duplicate()
	queued_run_boosts.clear()
	save_data()
	return out


func unlock_all_armory_dev() -> void:
	for wid in ["sword", "spear", "pistol", "bow", "smg", "axe"]:
		if not unlocked_weapons.has(wid):
			unlocked_weapons.append(wid)
		weapon_levels[wid] = 5
	for k in stat_upgrades.keys():
		stat_upgrades[k] = 5
	total_shards += 500
	save_data()


func max_stats_dev() -> void:
	for k in stat_upgrades.keys():
		stat_upgrades[k] = 5
	save_data()


func set_shards_dev(amount: int) -> void:
	total_shards = maxi(amount, 0)
	save_data()


func record_enemy_discovery(enemy_id: String) -> void:
	var key := enemy_id.strip_edges().to_lower()
	if key.is_empty() or discovered_enemies.has(key):
		return
	discovered_enemies.append(key)
	save_data()


func record_parry() -> void:
	total_parries += 1
	evaluate_milestones()
	save_data()


func record_hazard_kill(count: int = 1) -> void:
	total_hazard_kills += maxi(count, 1)
	evaluate_milestones()


func record_boss_kill() -> void:
	total_boss_kills += 1
	evaluate_milestones()


func get_milestone_catalog() -> Array[Dictionary]:
	return [
		{"id": "parry_15", "title": "AEGIS INITIATE", "desc": "Land 15 timed Parries", "cur": total_parries, "goal": 15, "reward_shards": 40},
		{"id": "warlord_slayer", "title": "INK SLAYER", "desc": "Defeat The Ink Warlord", "cur": total_boss_kills, "goal": 1, "reward_shards": 75},
		{"id": "hazard_25", "title": "TRAP ARCHITECT", "desc": "Score 25 Hazard Kills", "cur": total_hazard_kills, "goal": 25, "reward_shards": 50},
		{"id": "endless_w6", "title": "ENDLESS CHALLENGER", "desc": "Reach Endless Wave 6", "cur": best_endless_wave, "goal": 6, "reward_shards": 65},
		{"id": "kills_100", "title": "CENTURION", "desc": "Defeat 100 Enemies", "cur": total_kills, "goal": 100, "reward_shards": 60},
		{"id": "wins_5", "title": "MASTER SCRIBBLER", "desc": "Win 5 Dungeon Runs", "cur": total_wins, "goal": 5, "reward_shards": 100},
	]


func evaluate_milestones() -> Array[String]:
	var newly_unlocked: Array[String] = []
	for m in get_milestone_catalog():
		var mid := String(m["id"])
		if unlocked_milestones.has(mid):
			continue
		if int(m["cur"]) >= int(m["goal"]):
			unlocked_milestones.append(mid)
			total_shards += int(m["reward_shards"])
			newly_unlocked.append(String(m["title"]))
	if not newly_unlocked.is_empty():
		save_data()
	return newly_unlocked


func get_daily_seed_info() -> Dictionary:
	var dt := Time.get_date_dict_from_system(true)
	var y := int(dt.get("year", 2026))
	var m := int(dt.get("month", 1))
	var d := int(dt.get("day", 1))
	var date_key := "%04d%02d%02d" % [y, m, d]
	var seed_val := y * 10000 + m * 100 + d
	var heroes := ["vanguard", "outlaw", "rogue"]
	var diffs := ["normal", "hard", "nightmare"]
	var hero_id := String(heroes[seed_val % heroes.size()])
	var diff_id := String(diffs[(seed_val / 3) % diffs.size()])
	var today_rec: Dictionary = daily_best_records.get(date_key, {})
	return {
		"date_key": date_key,
		"seed": seed_val,
		"hero_id": hero_id,
		"difficulty": diff_id,
		"best_rank": String(today_rec.get("rank", "-")),
		"best_kills": int(today_rec.get("kills", 0)),
	}


func record_daily_result(rank: String, kills: int) -> void:
	var info := get_daily_seed_info()
	var date_key := String(info["date_key"])
	var prev: Dictionary = daily_best_records.get(date_key, {})
	var prev_rank := String(prev.get("rank", ""))
	var rank_order := {"S": 4, "A": 3, "B": 2, "C": 1, "D": 0}
	var better_rank := int(rank_order.get(rank, 0)) > int(rank_order.get(prev_rank, -1))
	daily_best_records[date_key] = {
		"rank": rank if (prev_rank.is_empty() or better_rank) else prev_rank,
		"kills": maxi(kills, int(prev.get("kills", 0))),
	}
	save_data()


func get_active_hud_slot() -> int:
	return clampi(hud_active_slot, 1, 3)


func set_active_hud_slot(slot: int) -> void:
	hud_active_slot = clampi(slot, 1, 3)
	save_data()


func get_hud_grid_snap() -> bool:
	return hud_grid_snap


func set_hud_grid_snap(enabled: bool) -> void:
	hud_grid_snap = enabled
	save_data()


func get_hud_layout(slot: int = -1) -> Dictionary:
	var s_idx := clampi(slot if slot > 0 else hud_active_slot, 1, 3)
	var key := str(s_idx)
	if hud_slots.has(key) and hud_slots[key] is Dictionary:
		return HUD_LAYOUT.sanitize_layout(hud_slots[key] as Dictionary)
	return HUD_LAYOUT.get_preset("2_thumb")


func save_hud_layout(slot: int, data: Dictionary) -> void:
	var s_idx := clampi(slot, 1, 3)
	hud_slots[str(s_idx)] = HUD_LAYOUT.sanitize_layout(data)
	hud_active_slot = s_idx
	save_data()
