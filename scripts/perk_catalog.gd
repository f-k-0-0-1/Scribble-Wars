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
]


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
