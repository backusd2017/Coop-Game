extends EnemyState
## Closes in and attacks when in reach. Stationary enemies wait for heroes to come to them.

## Gives up on heroes further away than its sight range times this.
const LEASH_MULT: float = 1.5
const FACING_ARC_DEG: float = 40.0


func enter(_msg: Dictionary) -> void:
	actor.visual.play_locomotion()


func physics_update(delta: float) -> void:
	if actor.target == null or to_target().length() > data.sight_range_m * LEASH_MULT:
		actor.move_body(Vector3.ZERO, delta)
		transition_to(&"Idle")
		return
	var walk: Vector3 = Vector3.ZERO
	var in_reach: bool = actor.distance_to(actor.target.global_position) <= data.attack_range_m
	if not in_reach and not data.stationary:
		walk = NavSteering.offset_to(
				actor.nav_agent, actor.global_position, actor.target.global_position).normalized()
	actor.face_towards(walk if walk != Vector3.ZERO else to_target(), delta)
	actor.move_body(walk * data.move_speed, delta)
	if in_reach and CombatRules.is_in_front(actor.forward(), to_target(), FACING_ARC_DEG):
		transition_to(&"Telegraph")
