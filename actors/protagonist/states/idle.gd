extends ProtagonistState
## Standing still, ready for any action.


func enter(_msg: Dictionary) -> void:
	actor.visual.play_locomotion()


func physics_update(delta: float) -> void:
	face_lock(delta)
	actor.accelerate_planar(Vector3.ZERO, data.deceleration, delta)
	actor.apply_gravity(delta)
	actor.move_body()
	if not actor.is_on_floor():
		transition_to(&"Fall", {&"can_jump": true})
	elif try_action():
		return
	elif has_move_input():
		transition_to(&"Move")
