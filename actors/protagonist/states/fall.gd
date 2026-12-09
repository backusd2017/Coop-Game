extends ProtagonistState
## Airborne with limited air control. Also the base of LedgeJump.

## Fraction of ground acceleration available in the air.
@export var air_control: float = 1.0


func enter(_msg: Dictionary) -> void:
	actor.visual.play_hook(&"fall")


func physics_update(delta: float) -> void:
	if has_move_input():
		var direction: Vector3 = actor.intent.move_world.normalized()
		var target_speed: float = maxf(actor.speed_for_input(input_magnitude()), actor.planar_speed())
		actor.accelerate_planar(direction * target_speed, data.air_acceleration * air_control, delta)
		actor.face_towards(direction, data.turn_rate_deg * 0.5, delta)
	actor.apply_gravity(delta)
	actor.move_body()
	if actor.is_on_floor():
		actor.visual.play_hook(&"land")
		actor.visual.play_locomotion()
		transition_to(grounded_state())
