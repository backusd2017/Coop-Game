extends EnemyState
## Just noticed someone: a short beat so the player can react.

const DURATION_S: float = 0.4


func enter(_msg: Dictionary) -> void:
	actor.visual.play_hook(&"alert", -1.0, DURATION_S)


func physics_update(delta: float) -> void:
	if actor.target != null:
		actor.face_towards(to_target(), delta)
	actor.move_body(Vector3.ZERO, delta)
	if time_in_state >= DURATION_S:
		transition_to(&"Chase")
