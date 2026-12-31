extends ProtagonistState
## Knocked back and briefly out of control.

const DURATION_S: float = 0.35
const FRICTION: float = 16.0


func enter(msg: Dictionary) -> void:
	var knockback: Vector3 = msg.get(&"knockback", Vector3.ZERO)
	actor.velocity.x = knockback.x
	actor.velocity.z = knockback.z
	actor.visual.play_hook(&"hurt", -1.0, DURATION_S)


func physics_update(delta: float) -> void:
	actor.accelerate_planar(Vector3.ZERO, FRICTION, delta)
	actor.apply_gravity(delta)
	actor.move_body()
	if time_in_state >= DURATION_S:
		transition_to(grounded_state() if actor.is_on_floor() else &"Fall")
