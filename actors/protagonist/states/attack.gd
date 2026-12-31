extends ProtagonistState
## One swing of the combo, or a charged spin when the message carries a [code]step[/code]
## (ARCHITECTURE §9.2). Timing comes from [AttackStep], never from the animation.

const BUFFER_S: float = 0.2
const AIRBORNE_GRACE_S: float = 0.08
## Locked on and closer than this, the lunge stops so the hero doesn't shove the target.
const LUNGE_STOP_M: float = 1.1

var _step: AttackStep
## Position in the combo, or -1 for spins (which don't chain).
var _index: int = 0
var _airborne_time: float = 0.0


func enter(msg: Dictionary) -> void:
	_step = msg.get(&"step") as AttackStep
	_index = msg.get(&"index", 0) if _step == null else -1
	if _step == null:
		_step = data.combo.steps[_index]
	_airborne_time = 0.0
	var target: LockOnTarget = actor.lock_on.target
	if target != null:
		actor.face_instantly(target.global_position - actor.global_position)
	elif not actor.lock_on.parallel:
		actor.face_instantly(input_direction_or_forward())
	actor.visual.play_hook(_step.hook, -1.0, _step.total_s())


func exit() -> void:
	actor.hitbox.deactivate()


func physics_update(delta: float) -> void:
	var phase: AttackStep.Phase = _step.phase_at(time_in_state)
	if phase == AttackStep.Phase.WINDUP or phase == AttackStep.Phase.ACTIVE:
		var lunge: Vector3 = actor.forward() * (0.0 if _is_touching_target() else _step.lunge_speed())
		actor.velocity.x = lunge.x
		actor.velocity.z = lunge.z
	else:
		actor.accelerate_planar(Vector3.ZERO, data.deceleration, delta)
	actor.apply_gravity(delta)
	actor.move_body()

	if phase == AttackStep.Phase.ACTIVE:
		if not actor.hitbox.is_active():
			actor.hitbox.activate(_step, actor, DamageInfo.Faction.PLAYER)
		actor.hitbox.scan()
	else:
		actor.hitbox.deactivate()

	_airborne_time = 0.0 if actor.is_on_floor() else _airborne_time + delta
	if _airborne_time > AIRBORNE_GRACE_S:
		transition_to(&"Fall")
	elif _can_continue_combo():
		intent().consume(&"attack", BUFFER_S)
		transition_to(&"Attack", {&"index": _index + 1})
	elif phase == AttackStep.Phase.RECOVERY and intent().consume(&"context_action"):
		start_dodge()
	elif phase == AttackStep.Phase.DONE:
		transition_to(&"Charge" if intent().is_held(&"attack") else grounded_state())


func _can_continue_combo() -> bool:
	return (_index >= 0 and _index + 1 < data.combo.steps.size()
			and _step.can_chain(time_in_state) and intent().peek(&"attack", BUFFER_S))


func _is_touching_target() -> bool:
	var target: LockOnTarget = actor.lock_on.target
	if target == null:
		return false
	var offset: Vector3 = target.global_position - actor.global_position
	return Vector2(offset.x, offset.z).length() < LUNGE_STOP_M
