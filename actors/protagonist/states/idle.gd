extends ProtagonistState
## Standing still. Jump hops on the spot; context action rolls forward (Phase 2: interactables
## take priority).


func enter(_msg: Dictionary) -> void:
	actor.visual.play_locomotion()


func physics_update(delta: float) -> void:
	actor.accelerate_planar(Vector3.ZERO, data.deceleration, delta)
	actor.apply_gravity(delta)
	actor.move_body()
	if not actor.is_on_floor():
		transition_to(&"Fall", {&"can_jump": true})
	elif intent().consume(&"jump"):
		transition_to(&"Jump")
	elif intent().consume(&"context_action"):
		transition_to(&"Roll", {&"direction": input_direction_or_forward()})
	elif has_move_input():
		transition_to(&"Move")
