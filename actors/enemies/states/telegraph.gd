extends EnemyState
## Winds up with a growing glow so the attack can be read, dodged or parried.

const COLOR_GLOW: Color = Color(1.0, 0.45, 0.1)
## Stops tracking for the last part of the wind-up, so side-stepping works.
const TRACKING_FRACTION: float = 0.7


func enter(_msg: Dictionary) -> void:
	actor.visual.play_hook(&"telegraph")


func exit() -> void:
	actor.visual.set_flash(COLOR_GLOW, 0.0)


func physics_update(delta: float) -> void:
	var t: float = time_in_state / data.telegraph_s
	if actor.target != null and t < TRACKING_FRACTION:
		actor.face_towards(to_target(), delta)
	actor.move_body(Vector3.ZERO, delta)
	actor.visual.set_flash(COLOR_GLOW, clampf(t, 0.0, 1.0) * 0.6)
	if t >= 1.0:
		transition_to(&"Attack")
