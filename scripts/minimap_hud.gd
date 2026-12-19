extends Panel
## Live top-down scribble minimap for dungeon levels.

const UI_THEME := preload("res://scripts/ui_theme.gd")
const TILE_SIZE := 64.0

var _dungeon_root: Node2D = null
var _map_texture: ImageTexture = null
var _map_origin: Vector2 = Vector2.ZERO
var _map_world_size: Vector2 = Vector2(1920.0, 1280.0)
var _pulse: float = 0.0
var _redraw_accum: float = 0.0
var _is_collapsed: bool = false
var _expanded_size: Vector2 = Vector2.ZERO
var _toggle_btn: Button = null


func setup(dungeon_root: Node2D) -> void:
	_dungeon_root = dungeon_root
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UI_THEME.make_panel_style(Color(0.957, 0.945, 0.918, 0.92), UI_THEME.INK_PRIMARY, 2, 8, 1))
	_expanded_size = custom_minimum_size if custom_minimum_size.x > 0.0 else size
	_ensure_toggle_button()
	_build_map_texture()


func _ensure_toggle_button() -> void:
	if is_instance_valid(_toggle_btn):
		return
	_toggle_btn = Button.new()
	_toggle_btn.name = "MinimapToggleBtn"
	_toggle_btn.text = "-"
	_toggle_btn.focus_mode = Control.FOCUS_NONE
	_toggle_btn.anchor_left = 1.0
	_toggle_btn.anchor_right = 1.0
	_toggle_btn.offset_left = -24.0
	_toggle_btn.offset_top = 4.0
	_toggle_btn.offset_right = -4.0
	_toggle_btn.offset_bottom = 24.0
	UI_THEME.style_secondary_button(_toggle_btn, 11)
	_toggle_btn.pressed.connect(_toggle_collapsed)
	add_child(_toggle_btn)


func _toggle_collapsed() -> void:
	_is_collapsed = not _is_collapsed
	if is_instance_valid(_toggle_btn):
		_toggle_btn.text = "+" if _is_collapsed else "-"
	if _is_collapsed:
		if _expanded_size == Vector2.ZERO:
			_expanded_size = size
		custom_minimum_size = Vector2(36.0, 30.0)
		size = Vector2(36.0, 30.0)
	else:
		custom_minimum_size = _expanded_size
		size = _expanded_size
	queue_redraw()


func _build_map_texture() -> void:
	if not is_instance_valid(_dungeon_root):
		return
	var wall_layer := _dungeon_root.get_node_or_null("Wall/TileMapLayer") as TileMapLayer
	if wall_layer == null:
		return

	var used := wall_layer.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return

	_map_origin = Vector2(used.position) * TILE_SIZE
	_map_world_size = Vector2(used.size) * TILE_SIZE

	var img := Image.create(used.size.x, used.size.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.08, 0.09, 0.11, 0.0))

	for ty in range(used.position.y, used.position.y + used.size.y):
		for tx in range(used.position.x, used.position.x + used.size.x):
			var cell := Vector2i(tx, ty)
			var src := wall_layer.get_cell_source_id(cell)
			if src == -1:
				continue
			var td := wall_layer.get_cell_tile_data(cell)
			var coll_count := td.get_collision_polygons_count(0) if td != null else 0
			var px := tx - used.position.x
			var py := ty - used.position.y
			if coll_count > 0:
				img.set_pixel(px, py, Color(0.24, 0.25, 0.30, 0.92))
			else:
				img.set_pixel(px, py, Color(0.76, 0.78, 0.74, 0.88))

	_map_texture = ImageTexture.create_from_image(img)
	queue_redraw()


func _process(delta: float) -> void:
	_pulse += delta * 5.0
	_redraw_accum += delta
	if _redraw_accum >= 0.066:
		_redraw_accum = 0.0
		queue_redraw()


func _world_to_minimap(world_pos: Vector2, map_rect: Rect2) -> Vector2:
	var norm := (world_pos - _map_origin) / _map_world_size.max(Vector2.ONE)
	return Vector2(
		lerpf(map_rect.position.x, map_rect.position.x + map_rect.size.x, clampf(norm.x, 0.0, 1.0)),
		lerpf(map_rect.position.y, map_rect.position.y + map_rect.size.y, clampf(norm.y, 0.0, 1.0))
	)


func _draw() -> void:
	if _is_collapsed or _map_texture == null or not is_instance_valid(_dungeon_root):
		return

	var pad := 6.0
	var inner := Rect2(Vector2(pad, pad), size - Vector2(pad * 2.0, pad * 2.0))
	if inner.size.x <= 4.0 or inner.size.y <= 4.0:
		return

	# Aspect-fit dungeon map inside panel
	var aspect := _map_world_size.x / maxf(_map_world_size.y, 1.0)
	var draw_size := inner.size
	if inner.size.x / maxf(inner.size.y, 1.0) > aspect:
		draw_size.x = inner.size.y * aspect
	else:
		draw_size.y = inner.size.x / maxf(aspect, 0.01)
	var draw_pos := inner.position + (inner.size - draw_size) * 0.5
	var map_rect := Rect2(draw_pos, draw_size)

	draw_texture_rect(_map_texture, map_rect, false)

	var tree := get_tree()
	if tree == null:
		return

	# Breakables (subtle amber squares)
	for brk in tree.get_nodes_in_group("breakable"):
		if is_instance_valid(brk) and brk is Node2D and not brk.is_queued_for_deletion():
			var pt := _world_to_minimap((brk as Node2D).global_position, map_rect)
			draw_rect(Rect2(pt - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), Color(0.88, 0.68, 0.3, 0.85))

	# Treasure Chests (gold squares)
	for ch in tree.get_nodes_in_group("chests"):
		if is_instance_valid(ch) and ch is Node2D and ch.get("is_opened") != true:
			var pt := _world_to_minimap((ch as Node2D).global_position, map_rect)
			draw_rect(Rect2(pt - Vector2(2.5, 2.5), Vector2(5.0, 5.0)), Color(1.0, 0.85, 0.22, 0.95))

	# Field Merchant (bright cyan-gold marker)
	for merch in tree.get_nodes_in_group("merchants"):
		if is_instance_valid(merch) and merch is Node2D:
			var pt := _world_to_minimap((merch as Node2D).global_position, map_rect)
			draw_circle(pt, 3.6, Color(0.32, 0.95, 1.0, 0.95))

	# Enemies (red dots)
	for en in tree.get_nodes_in_group("enemy"):
		if is_instance_valid(en) and en is Node2D and not en.is_queued_for_deletion():
			if en.get("is_dead") == true:
				continue
			var pt := _world_to_minimap((en as Node2D).global_position, map_rect)
			draw_circle(pt, 2.8, Color(0.96, 0.24, 0.24, 0.95))

	# Active Exit Stairs (pulsing gold diamond)
	var exit_node := _dungeon_root.get("_active_exit") as Node2D
	if is_instance_valid(exit_node):
		var e_pt := _world_to_minimap(exit_node.global_position, map_rect)
		var r := 3.8 + 1.1 * sin(_pulse)
		draw_circle(e_pt, r, Color(1.0, 0.88, 0.22, 0.95))

	# Player (bright cyan-green dot with white outline)
	var player := _dungeon_root.get_node_or_null("Player") as Node2D
	if is_instance_valid(player) and player.get("is_dead") != true:
		var p_pt := _world_to_minimap(player.global_position, map_rect)
		draw_circle(p_pt, 4.2, Color.WHITE)
		draw_circle(p_pt, 3.0, Color(0.22, 0.92, 0.55, 1.0))
