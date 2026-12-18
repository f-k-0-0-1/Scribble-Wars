extends Object
## Playable Scribble Hero definitions (art paths + balanced combat passives).

const HEROES: Array[Dictionary] = [
	{
		"id": "vanguard",
		"name": "KNIGHT",
		"subtitle": "+25 Max HP • Heavy Guard",
		"body_tex": "res://assets/PNG/Double (128px)/Characters/green_character.png",
		"hand_tex": "res://assets/PNG/Double (128px)/Characters/green_hand.png",
		"hat_tex": "res://assets/PNG/other (128px)/item_helmet.png",
		"accent": Color(0.35, 0.92, 0.52, 1.0),
		"max_health_bonus": 25,
		"max_stamina_bonus": 0.0,
		"block_cost_mult": 0.67,
		"speed_mult": 1.0,
		"dash_cd_mult": 1.0,
		"melee_dmg_mult": 1.0,
		"ranged_dmg_mult": 1.0,
		"attack_speed_mult": 1.0,
	},
	{
		"id": "gunslinger",
		"name": "OUTLAW",
		"subtitle": "+15% Speed • Quick Trigger",
		"body_tex": "res://assets/PNG/Double (128px)/Characters/yellow_character.png",
		"hand_tex": "res://assets/PNG/Double (128px)/Characters/yellow_hand.png",
		"hat_tex": "res://assets/PNG/other (128px)/item_hatTop.png",
		"accent": Color(1.0, 0.85, 0.28, 1.0),
		"max_health_bonus": 0,
		"max_stamina_bonus": 0.0,
		"block_cost_mult": 1.0,
		"speed_mult": 1.15,
		"dash_cd_mult": 1.0,
		"melee_dmg_mult": 1.0,
		"ranged_dmg_mult": 1.12,
		"attack_speed_mult": 1.18,
	},
	{
		"id": "shadow",
		"name": "ROGUE",
		"subtitle": "-30% Dash CD • +15% Damage",
		"body_tex": "res://assets/PNG/Double (128px)/Characters/purple_character.png",
		"hand_tex": "res://assets/PNG/Double (128px)/Characters/purple_hand.png",
		"hat_tex": "res://assets/PNG/other (128px)/item_helmetModern.png",
		"accent": Color(0.75, 0.48, 1.0, 1.0),
		"max_health_bonus": -10,
		"max_stamina_bonus": 0.0,
		"block_cost_mult": 1.0,
		"speed_mult": 1.08,
		"dash_cd_mult": 0.70,
		"melee_dmg_mult": 1.15,
		"ranged_dmg_mult": 1.15,
		"attack_speed_mult": 1.08,
	},
	{
		"id": "berserker",
		"name": "WARDEN",
		"subtitle": "+20 Stamina • +20% Melee Dmg",
		"body_tex": "res://assets/PNG/Double (128px)/Characters/red_character.png",
		"hand_tex": "res://assets/PNG/Double (128px)/Characters/red_hand.png",
		"hat_tex": "",
		"accent": Color(1.0, 0.36, 0.36, 1.0),
		"max_health_bonus": 10,
		"max_stamina_bonus": 20.0,
		"block_cost_mult": 0.9,
		"speed_mult": 1.0,
		"dash_cd_mult": 1.0,
		"melee_dmg_mult": 1.20,
		"ranged_dmg_mult": 1.0,
		"attack_speed_mult": 1.0,
	},
]


static func get_hero(hero_id: String) -> Dictionary:
	for h in HEROES:
		if String(h["id"]) == hero_id:
			return h
	return HEROES[0]


static func get_all_heroes() -> Array[Dictionary]:
	return HEROES
