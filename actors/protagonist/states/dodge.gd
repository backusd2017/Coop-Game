extends ProtagonistState
## Locked-on hop with i-frames: SideHop and Backflip are two instances of this state. The hero
## keeps facing the target throughout.

@export var hook: StringName = &"sidehop_r"
@export var duration_s: float = 0.35
@export var speed: float = 6.5
## Upward take-off speed (m/s).
@export var hop_velocity: float = 3.6
@export var iframes_start_s: float = 0.05
@export var iframes_end_s: float = 0.25
@export var backward: bool = false

var _direction: Vector3 = Vector3.RIGHT


func enter(msg: Dictionary) -> void:
	var right: Vector3 = actor.forward().cross(Vector3.UP)
	var requested: Vector3 = msg.get(&"direction", right)
	var played_hook: StringName = hook
	if backward:
		_direction = -actor.forward()
	elif requested.dot(right) >= 0.0:
		_direction = right
	else:
		_direction = -right
		played_hook = &"sidehop_l"
	actor.velocity.y = hop_velocity
	actor.visual.play_hook(played_hook, -1.0, duration_s)


func exit() -> void:
	actor.invulnerable = false


func physics_update(delta: float) -> void:
	face_lock(delta)
	actor.velocity.x = _direction.x * speed
	actor.velocity.z = _direction.z * speed
	actor.invulnerable = time_in_state >= iframes_start_s and time_in_state <= iframes_end_s
	actor.velocity.y -= data.gravity * delta
	var approach: Vector3 = actor.velocity
	actor.move_body()
	if not actor.is_on_floor() and try_slide(approach):
		return
	if time_in_state >= duration_s:
		transition_to(grounded_state() if actor.is_on_floor() else &"Fall")
