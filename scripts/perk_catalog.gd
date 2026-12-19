extends Object
## Between-floor Scribble Perk definitions for roguelite floor progression.

const PERKS: Array[Dictionary] = [
	{
		"id": "piercing_arrows",
		"title": "WIND PIERCER",
		"desc": "Bow arrows pierce +2 enemies and fly 25% faster.",
		"icon": "res://assets/PNG/Double (128px)/Items/weapon_bow_arrow.png",
		"color": Color(0.45, 0.96, 0.58, 1.0),
	},
	{
		"id": "ricochet_rounds",
		"title": "RICOCHET LEAD",
		"desc": "Pistol rounds bounce once off enemies/walls (+20% gun dmg).",
		"icon": "res://assets/PNG/other (128px)/item_gun.png",
		"color": Color(1.0, 0.84, 0.32, 1.0),
	},
	{
		"id": "vampiric_strikes",
		"title": "BLOOD BLADE",
		"desc": "Every enemy kill & combo finisher heals +4 HP.",
		"icon": "res://assets/PNG/Double (128px)/Items/weapon_sword.png",
		"color": Color(1.0, 0.36, 0.42, 1.0),
	},
	{
		"id": "double_dash",
		"title": "PHANTOM STEP",
		"desc": "Gain +1 extra Dash charge (2 dashes before cooldown).",
		"icon": "res://assets/PNG/Default (64px)/arrow_head.png",
		"color": Color(0.36, 0.88, 1.0, 1.0),
	},
	{
		"id": "iron_parry",
		"title": "AEGIS MASTER",
		"desc": "+0.14s wider Parry timing & +30 Max Shield Stamina.",
		"icon": "res://assets/PNG/Double (128px)/Items/shield_curved.png",
		"color": Color(0.55, 0.85, 1.0, 1.0),
	},
	{
		"id": "vitality_surge",
		"title": "TITAN HEART",
		"desc": "+30 Max HP permanently and restore +45 HP.",
		"icon": "res://assets/PNG/Double (128px)/chest.png",
		"color": Color(0.95, 0.48, 0.65, 1.0),
	},
	{
		"id": "heavy_caliber",
		"title": "HEAVY IMPACT",
		"desc": "+25% All Weapon Damage & stronger hit knockback.",
		"icon": "res://assets/PNG/Double (128px)/Items/weapon_spear.png",
		"color": Color(1.0, 0.62, 0.25, 1.0),
	},
	{
		"id": "battle_haste",
		"title": "BLITZ TEMPO",
		"desc": "+20% Attack Speed & +15% Move Speed.",
		"icon": "res://assets/PNG/Default (64px)/arrow_circle.png",
		"color": Color(0.85, 0.58, 1.0, 1.0),
	},
	# --- Synergy Archetype 1: Ink Bleed ---
	{
		"id": "ink_blot_arrows",
		"title": "INK BLOT ROUNDS",
		"rarity": "Common",
		"desc": "Ranged hits apply Ink Blot stacks (up to 5) on foes.",
		"icon": "res://assets/PNG/other (128px)/item_gun.png",
		"color": Color("#7B4AE2"),
	},
	{
		"id": "ink_detonation",
		"title": "BLOT DETONATION",
		"rarity": "Rare",
		"desc": "Melee finishers & Dash Strikes detonate Ink Blots in AoE.",
		"icon": "res://assets/PNG/Double (128px)/Items/weapon_sword.png",
		"color": Color("#7B4AE2"),
	},
	{
		"id": "crimson_ink_plague",
		"title": "CRIMSON PLAGUE",
		"rarity": "Epic",
		"desc": "Ink Blot blasts spread 2 stacks nearby & heal +2 HP.",
		"icon": "res://assets/PNG/Double (128px)/Items/weapon_axe_double.png",
		"color": Color("#D9383A"),
	},
	# --- Synergy Archetype 2: Parry Riposte ---
	{
		"id": "parry_shockwave",
		"title": "AEGIS SHOCKWAVE",
		"rarity": "Common",
		"desc": "Successful Parry unleashes a counter-wave hitting nearby foes.",
		"icon": "res://assets/PNG/Double (128px)/Items/shield_curved.png",
		"color": Color("#2D6CDF"),
	},
	{
		"id": "parry_instant_reload",
		"title": "SNAP RELOAD",
		"rarity": "Rare",
		"desc": "Successful Parry instantly reloads guns with Overcharge.",
		"icon": "res://assets/PNG/other (128px)/item_gun.png",
		"color": Color("#2D6CDF"),
	},
	{
		"id": "riposte_overload",
		"title": "RIPOSTE OVERLOAD",
		"rarity": "Epic",
		"desc": "Counter Empower crits deal +65% dmg & restore +18 Stamina.",
		"icon": "res://assets/PNG/Double (128px)/Items/shield_straight.png",
		"color": Color("#7B4AE2"),
	},
	# --- Synergy Archetype 3: Hazard Master ---
	{
		"id": "hazard_3x_shards",
		"title": "TRAP HARVESTER",
		"rarity": "Common",
		"desc": "Spike & Barrel kills drop 3x bonus Ink Shards.",
		"icon": "res://assets/PNG/Double (128px)/chest.png",
		"color": Color("#F4D03F"),
	},
	{
		"id": "chain_barrel_blast",
		"title": "CHAIN DETONATION",
		"rarity": "Rare",
		"desc": "Hazard kills trigger a secondary 120px ink explosion.",
		"icon": "res://assets/PNG/Double (128px)/tiles_decorative.png",
		"color": Color("#D9383A"),
	},
	{
		"id": "heavy_shove",
		"title": "TITAN SHOVE",
		"rarity": "Epic",
		"desc": "Dash-Attacks & finishers launch enemies 60% farther.",
		"icon": "res://assets/PNG/Double (128px)/Items/weapon_spear.png",
		"color": Color("#F4D03F"),
	},
]

const CURSED_DEALS: Array[Dictionary] = [
	{
		"id": "blood_ink",
		"title": "BLOOD INK",
		"desc": "+45% All Damage  |  -1 Max Heal Flask",
		"upside": "+45% DMG",
		"downside": "-1 FLASK",
	},
	{
		"id": "paper_thin",
		"title": "PAPER THIN",
		"desc": "+35% Atk & Move Spd  |  +25% Dmg Taken",
		"upside": "+35% SPD",
		"downside": "+25% DMG TAKEN",
	},
	{
		"id": "greed_stamp",
		"title": "GREED STAMP",
		"desc": "2x Gold & Shards  |  More Elites Spawn",
		"upside": "2X LOOT",
		"downside": "MORE ELITES",
	},
]


static func pick_cursed_deal(owned_ids: Array) -> Dictionary:
	var pool: Array[Dictionary] = []
	for d in CURSED_DEALS:
		if not owned_ids.has(d["id"]):
			pool.append(d)
	if pool.is_empty():
		pool = CURSED_DEALS.duplicate()
	pool.shuffle()
	return pool[0]


static func get_perk(perk_id: String) -> Dictionary:
	for p in PERKS:
		if String(p["id"]) == perk_id:
			return p
	return {}


static func pick_three_perks(owned_ids: Array) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for p in PERKS:
		if not owned_ids.has(p["id"]):
			pool.append(p)
	if pool.size() < 3:
		pool = PERKS.duplicate()
	pool.shuffle()
	var result: Array[Dictionary] = []
	for i in range(mini(3, pool.size())):
		result.append(pool[i])
	return result
