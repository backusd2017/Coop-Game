extends ProtagonistState
## Dodge roll with i-frames and light steering. Rolling off a ledge carries momentum into Fall.

## Fraction of roll speed lost by the end of the roll.
const SPEED_FALLOFF: float = 0.35
## Grace period before leaving the ground counts as falling (rolling over small bumps).
const AIRBORNE_GRACE_S: float = 0.08

var _direction: Vector3 = Vector3.FORWARD
var _airborne_time: float = 0.0


func enter(msg: Dictionary) -> void:
	var requested: Vector3 = msg.get(&"direction", actor.forward())
	requested.y = 0.0
	_direction = requested.normalized() if requested.length_squared() > 0.0001 else actor.forward()
	_airborne_time = 0.0
	actor.face_instantly(_direction)
	actor.visual.play_hook(&"roll", -1.0, data.roll_duration_s)


func exit() -> void:
	actor.invulnerable = false


func physics_update(delta: float) -> void:
	if has_move_input():
		var steer: Vector3 = actor.intent.move_world.normalized()
		var max_angle: float = deg_to_rad(data.roll_steer_rate_deg) * delta
		var angle: float = _direction.signed_angle_to(steer, Vector3.UP)
		_direction = _direction.rotated(Vector3.UP, clampf(angle, -max_angle, max_angle))
		actor.face_instantly(_direction)

	var t: float = clampf(time_in_state / data.roll_duration_s, 0.0, 1.0)
	var speed: float = data.roll_speed * (1.0 - SPEED_FALLOFF * t)
	actor.velocity.x = _direction.x * speed
	actor.velocity.z = _direction.z * speed
	actor.invulnerable = (time_in_state >= data.roll_iframes_start_s
			and time_in_state <= data.roll_iframes_end_s)
	actor.apply_gravity(delta)
	var approach: Vector3 = actor.velocity
	actor.move_body()
	if try_slide(approach):
		return

	_airborne_time = 0.0 if actor.is_on_floor() else _airborne_time + delta
	if _airborne_time > AIRBORNE_GRACE_S:
		transition_to(&"Fall")
	elif time_in_state >= data.roll_duration_s:
		transition_to(grounded_state())
