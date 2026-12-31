extends EnemyState
## Unaware: stands at (or walks back to) its post and looks for heroes.

const SENSE_INTERVAL_S: float = 0.2
const HOME_RADIUS_M: float = 0.6

var _sense_timer: float = 0.0


func enter(_msg: Dictionary) -> void:
	actor.target = null
	_sense_timer = 0.0
	actor.visual.play_locomotion()


func physics_update(delta: float) -> void:
	var walk: Vector3 = Vector3.ZERO
	if not data.stationary and actor.distance_to(actor.home.origin) > HOME_RADIUS_M:
		walk = NavSteering.offset_to(
				actor.nav_agent, actor.global_position, actor.home.origin).normalized()
		actor.face_towards(walk, delta)
	else:
		actor.face_towards(-actor.home.basis.z, delta)
	actor.move_body(walk * data.move_speed, delta)
	_sense_timer -= delta
	if _sense_timer <= 0.0:
		_sense_timer = SENSE_INTERVAL_S
		actor.target = actor.perception.find_target(actor.forward())
		if actor.target != null:
			transition_to(&"Alert")
