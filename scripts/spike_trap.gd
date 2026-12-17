extends Area2D

enum TrapState {
	IDLE,
	WARNING,
	ACTIVE
}

@export var damage: int = 18
@export var idle_duration: float = 1.6
@export var warning_duration: float = 0.65
@export var active_duration: float = 0.75
@export var cycle_offset: float = 0.0

var state: TrapState = TrapState.IDLE
var _timer: float = 0.0
var _hit_bodies: Array[Node2D] = []

@onready var sprite: Sprite2D = $Sprite2D
@onready var spike_overlay: Node2D = $SpikeOverlay


func _ready() -> void:
	add_to_group("traps")
	_timer = maxf(cycle_offset, 0.0)
	_set_state(TrapState.IDLE)
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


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
			if is_instance_valid(spike_overlay):
				spike_overlay.visible = false
		TrapState.WARNING:
			if is_instance_valid(spike_overlay):
				spike_overlay.visible = false
		TrapState.ACTIVE:
			if is_instance_valid(sprite):
				sprite.modulate = Color(0.95, 0.28, 0.28, 1.0)
			if is_instance_valid(spike_overlay):
				spike_overlay.visible = true
			_damage_overlapping_bodies()


func _on_body_entered(body: Node2D) -> void:
	if state == TrapState.ACTIVE:
		_try_damage_body(body)


func _damage_overlapping_bodies() -> void:
	for body in get_overlapping_bodies():
		if body is Node2D:
			_try_damage_body(body as Node2D)


func _try_damage_body(body: Node2D) -> void:
	if not is_instance_valid(body) or _hit_bodies.has(body):
		return
	if not (body.is_in_group("player") or body.is_in_group("enemy")):
		return
	if body.get("is_dead") == true:
		return
	if not body.has_method("take_damage"):
		return

	_hit_bodies.append(body)
	body.call("take_damage", damage, self)
