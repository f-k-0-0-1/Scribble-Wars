extends Area2D

enum TrapState {
	IDLE,
	WARNING,
	ACTIVE
}

const FLOATING_DAMAGE := preload("res://scripts/floating_damage.gd")
const COMBAT_VFX := preload("res://scripts/combat_vfx.gd")

@export var damage: int = 18
@export var idle_duration: float = 1.6
@export var warning_duration: float = 0.65
@export var active_duration: float = 0.75
@export var cycle_offset: float = 0.0

var state: TrapState = TrapState.IDLE
var _timer: float = 0.0
var _hit_bodies: Array[Node2D] = []
var _baked_glow: Sprite2D = null

@onready var sprite: Sprite2D = $Sprite2D
@onready var spike_overlay: Node2D = $SpikeOverlay


func _ready() -> void:
	add_to_group("traps")
	_setup_baked_glow()
	_timer = maxf(cycle_offset, 0.0)
	_set_state(TrapState.IDLE)
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _setup_baked_glow() -> void:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(1, 1, 1, 1),
		Color(1, 1, 1, 0.45),
		Color(1, 1, 1, 0),
	])
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 64
	tex.height = 64
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)

	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_baked_glow = Sprite2D.new()
	_baked_glow.name = "BakedSpikeGlow"
	_baked_glow.texture = tex
	_baked_glow.material = mat
	_baked_glow.scale = Vector2(1.45, 1.45)
	_baked_glow.modulate = Color(1.0, 0.72, 0.25, 0.16)
	_baked_glow.show_behind_parent = true
	add_child(_baked_glow)


func _process(delta: float) -> void:
	_timer += delta
	match state:
		TrapState.IDLE:
			if _timer >= idle_duration:
				_timer = 0.0
				_set_state(TrapState.WARNING)
		TrapState.WARNING:
			var flicker := 0.5 + 0.5 * sin(_timer * 24.0)
			if is_instance_valid(sprite):
				sprite.modulate = Color(1.0, 0.65 - 0.35 * flicker, 0.25, 1.0)
			if _timer >= warning_duration:
				_timer = 0.0
				_set_state(TrapState.ACTIVE)
		TrapState.ACTIVE:
			_damage_overlapping_bodies()
			if _timer >= active_duration:
				_timer = 0.0
				_set_state(TrapState.IDLE)


func _set_state(next_state: TrapState) -> void:
	state = next_state
	_hit_bodies.clear()
	match state:
		TrapState.IDLE:
			if is_instance_valid(sprite):
				sprite.modulate = Color(0.85, 0.85, 0.85, 0.85)
			if is_instance_valid(_baked_glow):
				_baked_glow.modulate = Color(0.95, 0.75, 0.35, 0.16)
				_baked_glow.scale = Vector2(1.3, 1.3)
			if is_instance_valid(spike_overlay):
				spike_overlay.visible = false
		TrapState.WARNING:
			if is_instance_valid(spike_overlay):
				spike_overlay.visible = false
			if is_instance_valid(_baked_glow):
				_baked_glow.modulate = Color(1.0, 0.62, 0.15, 0.44)
				_baked_glow.scale = Vector2(1.55, 1.55)
			_play_trap_sfx("play_trap_tick")
		TrapState.ACTIVE:
			if is_instance_valid(sprite):
				sprite.modulate = Color(0.95, 0.28, 0.28, 1.0)
			if is_instance_valid(_baked_glow):
				_baked_glow.modulate = Color(1.0, 0.22, 0.18, 0.62)
				_baked_glow.scale = Vector2(1.75, 1.75)
			if is_instance_valid(spike_overlay):
				spike_overlay.visible = true
			_play_trap_sfx("play_trap_snap")
			_damage_overlapping_bodies()


func _play_trap_sfx(method_name: String) -> void:
	if not is_inside_tree():
		return
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if is_instance_valid(p) and global_position.distance_to(p.global_position) > 460.0:
		return
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method(method_name):
		am.call(method_name)


func _on_body_entered(body: Node2D) -> void:
	if state == TrapState.ACTIVE:
		_try_damage_body(body)
	elif is_instance_valid(body) and body.is_in_group("enemy") and body.get("is_dead") != true:
		var mm := get_node_or_null("/root/ModMenu")
		if mm != null and bool(mm.get("disable_traps")):
			return
		# Shoving or staggering an enemy onto an idle/warning trap springs it immediately!
		var in_kb := float(body.get("knockback_timer")) > 0.0 if body.get("knockback_timer") != null else false
		var staggered := bool(body.get("is_staggered")) if body.get("is_staggered") != null else false
		if in_kb or staggered:
			_timer = 0.0
			_set_state(TrapState.ACTIVE)
			_try_damage_body(body)
			var scene := get_tree().current_scene if is_inside_tree() else null
			if scene != null:
				FLOATING_DAMAGE.spawn(scene, global_position + Vector2(0.0, -22.0), "TRAP SNAP!", Color(1.0, 0.55, 0.25, 1.0), 15)


func _damage_overlapping_bodies() -> void:
	for body in get_overlapping_bodies():
		if body is Node2D:
			_try_damage_body(body as Node2D)


func _try_damage_body(body: Node2D) -> void:
	if not is_instance_valid(body) or _hit_bodies.has(body):
		return
	var mm := get_node_or_null("/root/ModMenu")
	if mm != null and bool(mm.get("disable_traps")):
		return
	if not (body.is_in_group("player") or body.is_in_group("enemy")):
		return
	if body.get("is_dead") == true:
		return
	if not body.has_method("take_damage"):
		return

	_hit_bodies.append(body)
	var dealt := damage
	if body.is_in_group("enemy"):
		dealt = maxi(roundi(float(damage) * 1.4), damage + 6)
		body.set_meta("last_hazard_source", "SPIKES")
		body.set_meta("last_hazard_msec", Time.get_ticks_msec())
		var scene := get_tree().current_scene if is_inside_tree() else null
		if scene != null:
			COMBAT_VFX.spawn_hit_sparks(scene, global_position, Vector2.UP, Color(1.0, 0.35, 0.22, 1.0), 6, 0.3)
	var p := get_tree().get_first_node_in_group("player") as Node2D if (body.is_in_group("enemy") and is_inside_tree()) else null
	body.call("take_damage", dealt, p if is_instance_valid(p) else self)
