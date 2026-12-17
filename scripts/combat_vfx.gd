extends Object
## Shared combat juice helpers: safe hitstop freeze-frames, directional hit sparks,
## muzzle blasts, and dash afterimage ghosts.

const BLAST_TEX_PATH := "res://assets/PNG/other (128px)/effect_blast.png"
const SHOT_BLAST_TEX_PATH := "res://assets/PNG/other (128px)/effect_shotLarge.png"

static var _hitstop_token: int = 0
static var _blast_tex: Texture2D = null
static var _shot_blast_tex: Texture2D = null


static func hitstop(tree: SceneTree, duration: float = 0.04, scale: float = 0.12) -> void:
	if tree == null or duration <= 0.0:
		return
	_hitstop_token += 1
	var my_token := _hitstop_token
	Engine.time_scale = clampf(scale, 0.05, 1.0)
	_restore_hitstop_async(tree, duration, my_token)


static func _restore_hitstop_async(tree: SceneTree, duration: float, token: int) -> void:
	await tree.create_timer(duration, true, false, true).timeout
	if _hitstop_token == token:
		var target_scale := 1.0
		if is_instance_valid(tree) and tree.root != null:
			var mm := tree.root.get_node_or_null("ModMenu")
			if mm != null and mm.has_method("get_target_time_scale"):
				target_scale = float(mm.call("get_target_time_scale"))
		Engine.time_scale = target_scale


static func _get_blast_tex() -> Texture2D:
	if _blast_tex == null and ResourceLoader.exists(BLAST_TEX_PATH):
		_blast_tex = load(BLAST_TEX_PATH) as Texture2D
	return _blast_tex


static func _get_shot_blast_tex() -> Texture2D:
	if _shot_blast_tex == null and ResourceLoader.exists(SHOT_BLAST_TEX_PATH):
		_shot_blast_tex = load(SHOT_BLAST_TEX_PATH) as Texture2D
	return _shot_blast_tex


static func spawn_hit_sparks(
	parent: Node,
	world_pos: Vector2,
	direction: Vector2 = Vector2.RIGHT,
	color: Color = Color(1.0, 0.9, 0.45, 1.0),
	spark_count: int = 7,
	ring_scale: float = 0.34
) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return

	var base_dir := direction.normalized() if direction.length_squared() > 0.001 else Vector2.RIGHT

	# Expanding scribble shockwave ring
	var ring_tex := _get_blast_tex()
	if ring_tex != null:
		var ring := Sprite2D.new()
		ring.texture = ring_tex
		ring.top_level = true
		ring.global_position = world_pos
		ring.scale = Vector2.ONE * (ring_scale * 0.45)
		ring.modulate = Color(color.r, color.g, color.b, 0.9)
		ring.z_index = 140
		parent.add_child(ring)

		var ring_tween := ring.create_tween().set_parallel(true)
		ring_tween.tween_property(ring, "scale", Vector2.ONE * ring_scale, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ring_tween.tween_property(ring, "modulate:a", 0.0, 0.14)
		ring_tween.chain().tween_callback(ring.queue_free)

	# Sharp scribble spark shards
	for i in range(spark_count):
		var spark := Polygon2D.new()
		spark.polygon = PackedVector2Array([
			Vector2(-6.0, -2.0),
			Vector2(8.0, 0.0),
			Vector2(-6.0, 2.0),
		])
		spark.color = color
		spark.top_level = true
		spark.global_position = world_pos
		spark.z_index = 145

		var spread_angle := base_dir.angle() + randf_range(-1.35, 1.35)
		var spark_dir := Vector2.RIGHT.rotated(spread_angle)
		spark.rotation = spread_angle
		var travel := randf_range(26.0, 68.0)
		var dur := randf_range(0.11, 0.22)
		parent.add_child(spark)

		var tw := spark.create_tween().set_parallel(true)
		tw.tween_property(spark, "global_position", world_pos + spark_dir * travel, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(spark, "scale", Vector2(0.3, 0.3), dur)
		tw.tween_property(spark, "modulate:a", 0.0, dur)
		tw.chain().tween_callback(spark.queue_free)


static func spawn_muzzle_flash(
	parent: Node,
	world_pos: Vector2,
	direction: Vector2,
	color: Color = Color(1.0, 0.92, 0.55, 1.0)
) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return

	var tex := _get_shot_blast_tex()
	if tex != null:
		var flash := Sprite2D.new()
		flash.texture = tex
		flash.top_level = true
		flash.global_position = world_pos
		flash.rotation = direction.angle()
		flash.scale = Vector2(0.32, 0.32)
		flash.modulate = color
		flash.z_index = 145
		parent.add_child(flash)

		var tw := flash.create_tween().set_parallel(true)
		tw.tween_property(flash, "scale", Vector2(0.48, 0.24), 0.08)
		tw.tween_property(flash, "modulate:a", 0.0, 0.08)
		tw.chain().tween_callback(flash.queue_free)

	spawn_hit_sparks(parent, world_pos, direction, color, 4, 0.22)


static func spawn_dash_ghost(
	parent: Node,
	source_sprite: Sprite2D,
	world_pos: Vector2,
	world_rot: float,
	world_scale: Vector2,
	tint: Color = Color(0.55, 0.92, 1.0, 0.45)
) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree() or not is_instance_valid(source_sprite):
		return
	if source_sprite.texture == null:
		return

	var ghost := Sprite2D.new()
	ghost.texture = source_sprite.texture
	ghost.top_level = true
	ghost.global_position = world_pos
	ghost.global_rotation = world_rot
	ghost.global_scale = world_scale
	ghost.modulate = tint
	ghost.z_index = 80
	parent.add_child(ghost)

	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.22)
	tw.tween_callback(ghost.queue_free)


static func create_trail(parent: Node, color: Color = Color(0.5, 0.95, 1.0, 0.65), width: float = 5.0) -> Line2D:
	if not is_instance_valid(parent):
		return null
	var line := Line2D.new()
	line.top_level = true
	line.z_index = 90
	line.width = width
	line.default_color = color
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	parent.add_child(line)
	return line


static func update_trail(line: Line2D, world_pos: Vector2, max_points: int = 8) -> void:
	if not is_instance_valid(line):
		return
	line.add_point(world_pos)
	while line.get_point_count() > max_points:
		line.remove_point(0)


static func spawn_slash_arc(
	parent: Node,
	world_pos: Vector2,
	direction: Vector2,
	color: Color = Color(1.0, 0.96, 0.82, 0.72),
	radius: float = 54.0,
	arc_span_deg: float = 110.0
) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var dir := direction.normalized() if direction.length_squared() > 0.001 else Vector2.RIGHT
	var base_angle := dir.angle()
	var half_span := deg_to_rad(arc_span_deg * 0.5)
	var arc := Line2D.new()
	arc.top_level = true
	arc.z_index = 135
	arc.width = 9.0
	arc.default_color = color
	arc.begin_cap_mode = Line2D.LINE_CAP_ROUND
	arc.end_cap_mode = Line2D.LINE_CAP_ROUND
	for i in range(9):
		var frac := float(i) / 8.0
		var ang := lerpf(base_angle - half_span, base_angle + half_span, frac)
		arc.add_point(world_pos + Vector2.RIGHT.rotated(ang) * radius)
	parent.add_child(arc)
	var tw := arc.create_tween().set_parallel(true)
	tw.tween_property(arc, "width", 1.5, 0.14)
	tw.tween_property(arc, "default_color:a", 0.0, 0.14)
	tw.chain().tween_callback(arc.queue_free)


static func spawn_footstep_dust(
	parent: Node,
	world_pos: Vector2,
	color: Color = Color(0.85, 0.84, 0.78, 0.48)
) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var puff := Polygon2D.new()
	puff.polygon = PackedVector2Array([
		Vector2(-4, -3), Vector2(3, -5), Vector2(5, 2), Vector2(-2, 4)
	])
	puff.color = color
	puff.top_level = true
	puff.global_position = world_pos + Vector2(randf_range(-6.0, 6.0), randf_range(12.0, 20.0))
	puff.z_index = 45
	parent.add_child(puff)
	var tw := puff.create_tween().set_parallel(true)
	tw.tween_property(puff, "scale", Vector2(1.8, 1.8), 0.24)
	tw.tween_property(puff, "modulate:a", 0.0, 0.24)
	tw.chain().tween_callback(puff.queue_free)
