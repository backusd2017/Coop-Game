extends ProtagonistState
## On a slope too steep to stand on: momentum carries the hero a little way up, then gravity
## slides them back down. There is no jump or roll here, so the slope can't be climbed.

## Gentle push into the slope so the body keeps touching it.
const CONTACT_SPEED: float = 0.5
## Time without touching the slope before it counts as falling.
const LOST_CONTACT_S: float = 0.1
## Wedged between slopes (hardly moving for this long) → jumping is allowed, to get free.
const WEDGED_SPEED: float = 0.2
const WEDGED_S: float = 0.25

var _normal: Vector3 = Vector3.UP
## Speed along the slope: positive = up, negative = down.
var _uphill_speed: float = 0.0
var _side_speed: float = 0.0
var _lost_contact_time: float = 0.0
var _wedged_time: float = 0.0


func enter(msg: Dictionary) -> void:
	_normal = msg.get(&"normal", Vector3.UP)
	_uphill_speed = msg.get(&"uphill_speed", 0.0)
	_side_speed = msg.get(&"side_speed", 0.0)
	_lost_contact_time = 0.0
	_wedged_time = 0.0
	actor.visual.play_hook(&"slide")


func physics_update(delta: float) -> void:
	var uphill: Vector3 = (Vector3.UP - _normal * _normal.y).normalized()
	var side: Vector3 = uphill.cross(_normal)
	_uphill_speed = maxf(_uphill_speed - data.slide_acceleration * delta, -data.slide_max_speed)
	_side_speed = move_toward(
			_side_speed, actor.intent.move_world.dot(side) * data.walk_speed, data.air_acceleration * delta)
	actor.velocity = uphill * _uphill_speed + side * _side_speed - _normal * CONTACT_SPEED
	actor.move_body()

	var normal: Vector3 = actor.steep_slope_normal()
	var touching: bool = normal != Vector3.ZERO
	if touching:
		_normal = normal
	_lost_contact_time = 0.0 if touching else _lost_contact_time + delta
	_wedged_time = _wedged_time + delta if actor.get_real_velocity().length() < WEDGED_SPEED else 0.0

	if actor.is_on_floor() and (_uphill_speed <= 0.0 or not touching):
		transition_to(grounded_state())
	elif _lost_contact_time > LOST_CONTACT_S:
		transition_to(&"Fall")
	elif _wedged_time > WEDGED_S and intent().consume(&"jump"):
		transition_to(&"Jump")
