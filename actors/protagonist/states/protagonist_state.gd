class_name ProtagonistState
extends State
## Base for protagonist states: typed access to the hero, its data and its intent.

## Analog deflection below which the stick counts as released.
const INPUT_EPSILON: float = 0.05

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
