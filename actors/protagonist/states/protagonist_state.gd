class_name ProtagonistState
extends State
## Base for protagonist states: typed access to the hero, its data and its intent.

## Analog deflection below which the stick counts as released.
const INPUT_EPSILON: float = 0.05
## On the ground, brushing past a steep slope slower than this (m/s) doesn't start a slide.
const MIN_SLIDE_APPROACH_SPEED: float = 1.0

var actor: Protagonist
var data: CharacterData


func setup(owner_actor: Node) -> void:
	actor = owner_actor as Protagonist
	assert(actor != null, "ProtagonistState '%s' needs a Protagonist owner" % name)
	data = actor.data


func intent() -> CharacterIntent:
	return actor.intent


## Analog stick magnitude 0..1.
func input_magnitude() -> float:
	return minf(actor.intent.move_world.length(), 1.0)


func has_move_input() -> bool:
	return input_magnitude() > INPUT_EPSILON


## Planar input direction, or the hero's forward when there is no input.
func input_direction_or_forward() -> Vector3:
	if has_move_input():
		return actor.intent.move_world.normalized()
	return actor.forward()


## Picks Idle or Move after an action finishes on the ground.
func grounded_state() -> StringName:
	return &"Move" if has_move_input() else &"Idle"


## Enters Slide if the last move ran into (or landed on) a slope too steep to stand on.
## [param approach] is the velocity from just before that move, since the impact removes it.
func try_slide(approach: Vector3) -> bool:
	var normal: Vector3 = actor.steep_slope_normal()
	if normal == Vector3.ZERO:
		return false
	var uphill: Vector3 = (Vector3.UP - normal * normal.y).normalized()
	var uphill_speed: float = approach.dot(uphill)
	if actor.is_on_floor():
		# Walking in: a run-up carries you further than pushing from a standstill.
		var into_slope: Vector3 = -Vector3(normal.x, 0.0, normal.z).normalized()
		var push: float = actor.intent.move_world.dot(into_slope)
		uphill_speed = approach.dot(into_slope)
		if push < 0.3 and uphill_speed < MIN_SLIDE_APPROACH_SPEED:
			return false
		uphill_speed = clampf(uphill_speed, maxf(push, 0.0) * data.scramble_speed, data.run_speed)
	else:
		# Landing: capped low so a jump can't be chained into a climb.
		uphill_speed = clampf(uphill_speed, -data.slide_max_speed, data.scramble_speed)
	transition_to(&"Slide", {
		&"normal": normal,
		&"uphill_speed": uphill_speed,
		&"side_speed": approach.dot(uphill.cross(normal)),
	})
	return true
