class_name WeaponCatalog
extends Object
## Single source of truth for unlockable weapons, SMG, costs, icons, and upgrade scaling.

const WEAPONS: Array[Dictionary] = [
	{
		"id": "sword",
		"name": "Ink Blade",
		"short": "SWORD",
		"scene_path": "res://scenes/Sword.tscn",
		"icon_path": "res://assets/PNG/Double (128px)/Items/weapon_sword.png",
		"unlock_cost": 0,
		"max_level": 5,
		"upgrade_base_cost": 35,
		"desc": "Balanced 3-hit cleave + Shield Bash finisher + Dash Strike.",
		"upgrade_note": "+16% Damage & +6% Swing Speed per level",
		"tint": Color(0.95, 0.96, 1.0, 1.0),
	},
	{
		"id": "spear",
		"name": "Hoplite Pike",
		"short": "SPEAR",
		"scene_path": "res://scenes/SpearWeapon.tscn",
		"icon_path": "res://assets/PNG/Double (128px)/Items/weapon_spear.png",
		"unlock_cost": 60,
		"max_level": 5,
		"upgrade_base_cost": 45,
		"desc": "Long-reach linear thrust + piercing Dash Impale.",
		"upgrade_note": "+16% Damage & +6% Thrust Speed per level",
		"tint": Color(0.68, 0.90, 1.0, 1.0),
	},
	{
		"id": "pistol",
		"name": "Flintlock Pistol",
		"short": "PISTOL",
		"scene_path": "res://scenes/GunWeapon.tscn",
		"icon_path": "res://assets/PNG/other (128px)/item_gun.png",
		"unlock_cost": 90,
		"max_level": 5,
		"upgrade_base_cost": 55,
		"desc": "7-round mag with Active Reload Overcharge & final crit round.",
		"upgrade_note": "+15% Damage, Faster Reload, +1 Mag at Lv3 & Lv5",
		"tint": Color(1.0, 0.86, 0.42, 1.0),
	},
	{
		"id": "bow",
		"name": "Ranger Longbow",
		"short": "BOW",
		"scene_path": "res://scenes/BowWeapon.tscn",
		"icon_path": "res://assets/PNG/Double (128px)/Items/weapon_bow_arrow.png",
		"unlock_cost": 120,
		"max_level": 5,
		"upgrade_base_cost": 65,
		"desc": "Hold Attack to charge high-velocity piercing Power Shots.",
		"upgrade_note": "+16% Damage & -10% Draw Time per level",
		"tint": Color(0.68, 1.0, 0.72, 1.0),
	},
	{
		"id": "smg",
		"name": "Scrapfire SMG",
		"short": "SMG",
		"scene_path": "res://scenes/SmgWeapon.tscn",
		"icon_path": "res://assets/PNG/other (128px)/item_blaster.png",
		"unlock_cost": 160,
		"max_level": 5,
		"upgrade_base_cost": 75,
		"desc": "Full-auto 24-round spray with Active Reload Overdrive bursts.",
		"upgrade_note": "+14% Damage, Faster Spray, +3 Mag at Lv3 & Lv5",
		"tint": Color(1.0, 0.56, 0.24, 1.0),
	},
	{
		"id": "axe",
		"name": "Executioner's Axe",
		"short": "AXE",
		"scene_path": "res://scenes/AxeWeapon.tscn",
		"icon_path": "res://assets/PNG/Double (128px)/Items/weapon_axe_double.png",
		"unlock_cost": 110,
		"max_level": 5,
		"upgrade_base_cost": 60,
		"desc": "Heavy wide cleave with massive knockback for trap & barrel kills.",
		"upgrade_note": "+18% Damage & +5% Cleave Speed per level",
		"tint": Color(0.96, 0.42, 0.38, 1.0),
	},
]


static func get_all() -> Array[Dictionary]:
	return WEAPONS


static func get_weapon(weapon_id: String) -> Dictionary:
	var key := weapon_id.to_lower()
	for w in WEAPONS:
		if String(w["id"]) == key:
			return w
	return WEAPONS[0]


static func id_from_item_name(item_name: String) -> String:
	var low := item_name.to_lower()
	match low:
		"sword": return "sword"
		"spear": return "spear"
		"pistol": return "pistol"
		"bow": return "bow"
		"smg": return "smg"
		"axe", "battle axe": return "axe"
		_: return "sword"


static func is_weapon_overclocked(weapon_id: String, host_node: Node = null) -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var root := tree.root if tree != null else (host_node.get_tree().root if is_instance_valid(host_node) and host_node.is_inside_tree() else null)
	if root != null:
		var sv := root.get_node_or_null("SaveManager")
		if sv != null and sv.has_method("get_weapon_level") and int(sv.call("get_weapon_level", weapon_id)) >= 2:
			return true
		var sm := root.get_node_or_null("SceneManager")
		if sm != null:
			var oc: Array = sm.run_state.get("overclocked_weapons", [])
			if oc.has(weapon_id):
				return true
	return false


static func get_upgrade_cost(weapon_id: String, current_level: int) -> int:
	var w := get_weapon(weapon_id)
	var base := int(w.get("upgrade_base_cost", 40))
	return base * maxi(current_level, 1)


static func get_unlocked_scenes(unlocked_ids: Array) -> Array[PackedScene]:
	var out: Array[PackedScene] = []
	for w in WEAPONS:
		var wid := String(w["id"])
		if wid == "sword" or unlocked_ids.has(wid):
			var sp := String(w["scene_path"])
			if ResourceLoader.exists(sp):
				var ps := load(sp) as PackedScene
				if ps != null:
					out.append(ps)
	return out
