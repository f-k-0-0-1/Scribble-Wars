class_name SquadTactics
extends Object
## Cooperative enemy squad coordinator: limits simultaneous melee attackers,
## cleans expired/staggered slots safely, and computes flanking + ally separation.

const META_KEY := "_scribble_squad_slots"
const DEFAULT_MAX_MELEE_SLOTS := 2


static func _get_slots(tree: SceneTree) -> Array:
	if tree == null or tree.root == null:
		return []
	if not tree.root.has_meta(META_KEY):
		tree.root.set_meta(META_KEY, [])
	var raw: Variant = tree.root.get_meta(META_KEY)
	if raw is Array:
		return raw as Array
	var fresh: Array = []
	tree.root.set_meta(META_KEY, fresh)
	return fresh


static func _prune(slots: Array, now_msec: int) -> void:
	for i in range(slots.size() - 1, -1, -1):
		var entry: Variant = slots[i]
		if not (entry is Dictionary):
			slots.remove_at(i)
			continue
		var holder: Variant = entry.get("node")
		var exp_msec: int = int(entry.get("expires_msec", 0))
		if not is_instance_valid(holder) or not (holder is Node2D):
			slots.remove_at(i)
			continue
		var h := holder as Node2D
		if h.is_queued_for_deletion() or h.get("is_dead") == true or h.get("is_staggered") == true or now_msec >= exp_msec:
			slots.remove_at(i)


static func try_acquire_attack_slot(
	enemy: Node2D,
	max_slots: int = DEFAULT_MAX_MELEE_SLOTS,
	hold_seconds: float = 1.15
) -> bool:
	if not is_instance_valid(enemy) or not enemy.is_inside_tree():
		return true
	var tree := enemy.get_tree()
	var slots := _get_slots(tree)
	var now_msec := Time.get_ticks_msec()
	_prune(slots, now_msec)
	var new_exp := now_msec + int(maxf(hold_seconds, 0.25) * 1000.0)

	for entry in slots:
		if entry.get("node") == enemy:
			entry["expires_msec"] = new_exp
			return true

	if slots.size() >= maxi(max_slots, 1):
		return false

	slots.append({
		"node": enemy,
		"expires_msec": new_exp,
	})
	return true


static func release_attack_slot(enemy: Node2D) -> void:
	if not is_instance_valid(enemy) or not enemy.is_inside_tree():
		return
	var slots := _get_slots(enemy.get_tree())
	for i in range(slots.size() - 1, -1, -1):
		if slots[i] is Dictionary and slots[i].get("node") == enemy:
			slots.remove_at(i)


static func get_active_attacker_count(tree: SceneTree) -> int:
	if tree == null:
		return 0
	var slots := _get_slots(tree)
	_prune(slots, Time.get_ticks_msec())
	return slots.size()


static func compute_flank_and_separation(
	enemy: Node2D,
	target: Node2D,
	wait_radius: float = 115.0,
	orbit_speed: float = 95.0,
	separation_radius: float = 72.0
) -> Vector2:
	if not is_instance_valid(enemy) or not is_instance_valid(target) or not enemy.is_inside_tree():
		return Vector2.ZERO

	var to_target := target.global_position - enemy.global_position
	var dist := to_target.length()
	var dir_to_target := to_target / dist if dist > 0.001 else Vector2.RIGHT

	# Menacing orbit around target when holding attack turn
	var orbit_sign := 1.0 if (enemy.get_instance_id() % 2 == 0) else -1.0
	var tangent := Vector2(-dir_to_target.y, dir_to_target.x) * orbit_sign
	var radial_err := dist - wait_radius
	var radial_dir := dir_to_target * clampf(radial_err / 45.0, -1.0, 1.0)
	var flank_vel := tangent * orbit_speed + radial_dir * (orbit_speed * 0.65)

	# Keep breathing room from other nearby enemies so squads spread out naturally
	var sep := Vector2.ZERO
	var sep_sq := separation_radius * separation_radius
	for ally in enemy.get_tree().get_nodes_in_group("enemy"):
		if not ally is Node2D or ally == enemy:
			continue
		var a := ally as Node2D
		if a.is_queued_for_deletion() or a.get("is_dead") == true:
			continue
		var away := enemy.global_position - a.global_position
		var dist_sq := away.length_squared()
		if dist_sq > 0.001 and dist_sq < sep_sq:
			var ad := sqrt(dist_sq)
			sep += (away / ad) * ((separation_radius - ad) / separation_radius) * orbit_speed * 1.15

	return (flank_vel + sep).limit_length(orbit_speed * 1.35)
