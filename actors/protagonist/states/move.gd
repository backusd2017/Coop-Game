extends ProtagonistState
## Analog walk → run on the ground. Walking off an edge falls; only the jump button jumps.


func enter(_msg: Dictionary) -> void:
	actor.visual.play_locomotion()


func physics_update(delta: float) -> void:
	var moving: bool = has_move_input()
	if moving:
		var direction: Vector3 = actor.intent.move_world.normalized()
		actor.face_towards(direction, data.turn_rate_deg, delta)
		actor.accelerate_planar(
				direction * actor.speed_for_input(input_magnitude()), data.acceleration, delta)
	else:
		actor.accelerate_planar(Vector3.ZERO, data.deceleration, delta)
	actor.apply_gravity(delta)

	var approach: Vector3 = actor.velocity
	actor.move_body()

	if actor.is_on_floor() and intent().consume(&"jump"):
		transition_to(&"Jump")
	elif try_slide(approach):
		return
	elif not actor.is_on_floor():
		transition_to(&"Fall", {&"can_jump": true})
	elif intent().consume(&"context_action"):
		transition_to(&"Roll", {&"direction": input_direction_or_forward()})
	elif not moving and actor.planar_speed() < 0.2:
		transition_to(&"Idle")
