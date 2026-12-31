extends ProtagonistState
## Airborne with limited air control. Also the base of Jump.

## Fraction of [member CharacterData.air_acceleration] available in this state.
@export var air_control: float = 1.0

## True after walking off an edge: a slightly late jump press still counts.
var _can_jump: bool = false


func enter(msg: Dictionary) -> void:
	_can_jump = msg.get(&"can_jump", false)
	actor.visual.play_hook(&"fall")


func physics_update(delta: float) -> void:
	if _can_jump and time_in_state <= data.jump_coyote_s and intent().consume(&"jump"):
		transition_to(&"Jump")
		return
	if has_move_input():
		var direction: Vector3 = actor.intent.move_world.normalized()
		var target_speed: float = maxf(actor.speed_for_input(input_magnitude()), actor.planar_speed())
		actor.accelerate_planar(direction * target_speed, data.air_acceleration * air_control, delta)
		if not actor.lock_on.is_engaged():
			actor.face_towards(direction, data.turn_rate_deg * 0.5, delta)
	face_lock(delta)
	actor.apply_gravity(delta)
	var approach: Vector3 = actor.velocity
	actor.move_body()
	if actor.is_on_floor():
		actor.visual.play_hook(&"land")
		actor.visual.play_locomotion()
		transition_to(grounded_state())
	else:
		try_slide(approach)
