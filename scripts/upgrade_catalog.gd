class_name UpgradeCatalog
extends Object
## Permanent Armory Hero Upgrades and Black Market Run Boosters.

const STAT_UPGRADES: Array[Dictionary] = [
	{
		"id": "vitality",
		"name": "Ink Heart",
		"max_level": 5,
		"base_cost": 40,
		"desc": "+15 Max HP per level",
		"tint": Color(0.95, 0.35, 0.38, 1.0),
	},
	{
		"id": "buckler",
		"name": "Iron Buckler",
		"max_level": 5,
		"base_cost": 40,
		"desc": "+15 Stamina & -6% Block Drain per level",
		"tint": Color(0.45, 0.85, 1.0, 1.0),
	},
	{
		"id": "agility",
		"name": "Fleet Boots",
		"max_level": 5,
		"base_cost": 45,
		"desc": "+5% Move Speed & -6% Dash CD per level",
		"tint": Color(0.38, 0.96, 0.65, 1.0),
	},
	{
		"id": "fortune",
		"name": "Golden Pouch",
		"max_level": 5,
		"base_cost": 50,
		"desc": "+20% Gold & Shard Gain per level",
		"tint": Color(1.0, 0.84, 0.25, 1.0),
	},
	{
		"id": "alchemist",
		"name": "Heal Flask",
		"max_level": 5,
		"base_cost": 45,
		"desc": "Stronger [H] Flask (+10 HP/lv, extra charge at Lv2 & Lv4)",
		"tint": Color(0.42, 0.96, 0.48, 1.0),
	},
]

const RUN_BOOSTS: Array[Dictionary] = [
	{
		"id": "starter_gold",
		"name": "Merchant Purse",
		"cost": 20,
		"desc": "Start next run with +100 Gold for Dungeon Shops.",
		"tint": Color(1.0, 0.85, 0.28, 1.0),
	},
	{
		"id": "starter_iron",
		"name": "Warden Tonic",
		"cost": 25,
		"desc": "Start next run with +35 Bonus Max HP.",
		"tint": Color(0.42, 0.92, 1.0, 1.0),
	},
	{
		"id": "starter_perk",
		"name": "Mystery Relic",
		"cost": 35,
		"desc": "Begin Floor 1 with a random Scribble Perk already active!",
		"tint": Color(0.82, 0.52, 1.0, 1.0),
	},
]


static func get_stat_upgrades() -> Array[Dictionary]:
	return STAT_UPGRADES


static func get_run_boosts() -> Array[Dictionary]:
	return RUN_BOOSTS


static func get_stat(stat_id: String) -> Dictionary:
	for s in STAT_UPGRADES:
		if String(s["id"]) == stat_id:
			return s
	return {}


static func get_stat_cost(stat_id: String, current_level: int) -> int:
	var s := get_stat(stat_id)
	var base := int(s.get("base_cost", 40))
	return base * (current_level + 1)
