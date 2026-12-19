extends Node2D
## Lightweight baked environmental glow halos & subtle ambient particles.
## Uses cheap additive Sprite2D quads (no PointLight2D / CanvasModulate passes).

var _level_number: int = 1
var _glow_tex: Texture2D = null
var _add_material: CanvasItemMaterial = null
var _ambient_particles: CPUParticles2D = null
var _glow_sprites: Array[Sprite2D] = []


func setup(dungeon_root: Node2D, level_num: int) -> void:
	_level_number = level_num
	_glow_tex = _create_baked_glow_texture()
	_add_material = CanvasItemMaterial.new()
	_add_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_setup_prop_glows(dungeon_root)
	_setup_ambient_particles(dungeon_root)
	apply_floor_biome(dungeon_root, level_num)


func apply_floor_biome(dungeon_root: Node2D, floor_num: int) -> void:
	if not is_instance_valid(dungeon_root):
		return
	var floor_layer := dungeon_root.get_node_or_null("Floor/TileMapLayer") as CanvasItem
	var wall_layer := dungeon_root.get_node_or_null("Wall/TileMapLayer") as CanvasItem
	var biome_idx := ((maxi(floor_num, 1) - 1) % 3) + 1
	var floor_tint := Color.WHITE
	var wall_tint := Color.WHITE
	match biome_idx:
		1:
			floor_tint = Color(1.0, 1.0, 1.0, 1.0)
			wall_tint = Color(0.98, 0.98, 1.0, 1.0)
		2:
			floor_tint = Color(0.90, 0.95, 1.02, 1.0) # Blueprint graph paper tint
			wall_tint = Color(0.84, 0.90, 0.98, 1.0)
		3:
			floor_tint = Color(0.97, 0.92, 0.84, 1.0) # Aged parchment / ink sanctum
			wall_tint = Color(0.88, 0.82, 0.76, 1.0)
	if is_instance_valid(floor_layer):
		floor_layer.modulate = floor_tint
	if is_instance_valid(wall_layer):
		wall_layer.modulate = wall_tint


func set_particles_enabled(enabled: bool) -> void:
	if is_instance_valid(_ambient_particles):
		_ambient_particles.visible = enabled
		_ambient_particles.emitting = enabled


func attach_exit_beacon(exit_node: Node2D) -> void:
	if not is_instance_valid(exit_node):
		return
	var halo := _create_baked_glow(
		exit_node,
		Vector2.ZERO,
		Color(1.0, 0.85, 0.28, 0.48),
		2.2
	)
	var tw := halo.create_tween().set_loops()
	tw.tween_property(halo, "modulate:a", 0.24, 0.75)
	tw.tween_property(halo, "modulate:a", 0.55, 0.75)

	var sparks := CPUParticles2D.new()
	sparks.name = "ExitBeaconParticles"
	sparks.amount = 10
	sparks.lifetime = 1.0
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 20.0
	sparks.direction = Vector2.UP
	sparks.spread = 28.0
	sparks.gravity = Vector2(0.0, -18.0)
	sparks.initial_velocity_min = 12.0
	sparks.initial_velocity_max = 28.0
	sparks.scale_amount_min = 2.0
	sparks.scale_amount_max = 4.0
	sparks.color = Color(1.0, 0.9, 0.35, 0.8)
	exit_node.add_child(sparks)


func _setup_prop_glows(dungeon_root: Node2D) -> void:
	var props := dungeon_root.get_node_or_null("Props")
	if props == null:
		return
	for child in props.get_children():
		if not child is Node2D:
			continue
		var prop := child as Node2D
		var p_name := prop.name.to_lower()
		if p_name.contains("campfire"):
			_create_baked_glow(prop, Vector2.ZERO, Color(1.0, 0.55, 0.16, 0.48), 2.8)
			_attach_campfire_embers(prop)
		elif p_name.contains("dragon"):
			var col := Color(1.0, 0.38, 0.2, 0.40) if _level_number == 3 else Color(0.35, 0.82, 1.0, 0.38)
			_create_baked_glow(prop, Vector2.ZERO, col, 2.5)
		elif p_name.contains("chest"):
			_create_baked_glow(prop, Vector2.ZERO, Color(1.0, 0.84, 0.35, 0.34), 1.6)
		elif p_name.contains("coffin"):
			_create_baked_glow(prop, Vector2.ZERO, Color(0.42, 0.65, 0.92, 0.22), 1.7)
		elif p_name.contains("carpet"):
			_create_baked_glow(prop, Vector2.ZERO, Color(0.95, 0.32, 0.28, 0.22), 2.0)


func _attach_campfire_embers(camp: Node2D) -> void:
	var embers := CPUParticles2D.new()
	embers.name = "CampfireEmbers"
	embers.amount = 8
	embers.lifetime = 0.85
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	embers.emission_sphere_radius = 12.0
	embers.direction = Vector2.UP
	embers.spread = 35.0
	embers.gravity = Vector2(0.0, -35.0)
	embers.initial_velocity_min = 10.0
	embers.initial_velocity_max = 24.0
	embers.scale_amount_min = 1.5
	embers.scale_amount_max = 3.2
	embers.color = Color(1.0, 0.58, 0.18, 0.85)
	camp.add_child(embers)


func _setup_ambient_particles(dungeon_root: Node2D) -> void:
	_ambient_particles = CPUParticles2D.new()
	_ambient_particles.name = "AmbientMotes"
	_ambient_particles.z_index = 120
	_ambient_particles.position = Vector2(960.0, 640.0)
	_ambient_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_ambient_particles.emission_rect_extents = Vector2(1050.0, 750.0)
	_ambient_particles.amount = 24
	_ambient_particles.lifetime = 5.0
	_ambient_particles.preprocess = 1.5
	_ambient_particles.scale_amount_min = 1.5
	_ambient_particles.scale_amount_max = 3.2

	match _level_number:
		1:
			_ambient_particles.direction = Vector2(0.6, -0.4)
			_ambient_particles.gravity = Vector2(2.0, -4.0)
			_ambient_particles.initial_velocity_min = 8.0
			_ambient_particles.initial_velocity_max = 16.0
			_ambient_particles.color = Color(0.88, 0.96, 0.72, 0.34)
		2:
			_ambient_particles.direction = Vector2(0.2, -1.0)
			_ambient_particles.gravity = Vector2(0.0, -6.0)
			_ambient_particles.initial_velocity_min = 6.0
			_ambient_particles.initial_velocity_max = 14.0
			_ambient_particles.color = Color(0.62, 0.85, 1.0, 0.30)
		_:
			_ambient_particles.direction = Vector2(0.15, -1.0)
			_ambient_particles.gravity = Vector2(0.0, -14.0)
			_ambient_particles.initial_velocity_min = 14.0
			_ambient_particles.initial_velocity_max = 28.0
			_ambient_particles.color = Color(1.0, 0.55, 0.2, 0.38)

	dungeon_root.add_child(_ambient_particles)


func _create_baked_glow(
	target_parent: Node2D,
	local_pos: Vector2,
	color: Color,
	halo_scale: float
) -> Sprite2D:
	var halo := Sprite2D.new()
	halo.name = "BakedGlow"
	halo.texture = _glow_tex
	halo.material = _add_material
	halo.position = local_pos
	halo.scale = Vector2(halo_scale, halo_scale)
	halo.modulate = color
	halo.show_behind_parent = true
	target_parent.add_child(halo)
	_glow_sprites.append(halo)
	return halo


func _create_baked_glow_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(1, 1, 1, 1),
		Color(1, 1, 1, 0.45),
		Color(1, 1, 1, 0.12),
		Color(1, 1, 1, 0),
	])
	grad.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])

	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 96
	tex.height = 96
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	return tex
