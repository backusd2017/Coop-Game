extends ProtagonistState
## Analog walk → run on the ground; strafes while locked on. Walking off an edge falls; only the
## jump button jumps.


func enter(_msg: Dictionary) -> void:
	actor.visual.play_locomotion()


func physics_update(delta: float) -> void:
	var moving: bool = has_move_input()
	var strafing: bool = face_lock(delta)
	if moving:
		var direction: Vector3 = actor.intent.move_world.normalized()
		var speed: float = actor.speed_for_input(input_magnitude())
		if strafing:
			speed = minf(speed, data.strafe_speed)
		else:
			actor.face_towards(direction, data.turn_rate_deg, delta)
		actor.accelerate_planar(direction * speed, data.acceleration, delta)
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
	elif try_action():
		return
	elif not moving and actor.planar_speed() < 0.2:
		transition_to(&"Idle")
