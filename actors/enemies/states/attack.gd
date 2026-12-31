extends EnemyState
## The swing itself. Being parried ends it in Stagger (see [EnemyBase]).


func enter(_msg: Dictionary) -> void:
	actor.visual.play_hook(data.attack.hook, -1.0, data.attack.total_s())


func exit() -> void:
	actor.hitbox.deactivate()


func physics_update(delta: float) -> void:
	var phase: AttackStep.Phase = data.attack.phase_at(time_in_state)
	var swinging: bool = phase == AttackStep.Phase.WINDUP or phase == AttackStep.Phase.ACTIVE
	var lunge: float = data.attack.lunge_speed() if swinging else 0.0
	actor.move_body(actor.forward() * lunge, delta, 60.0)
	if phase == AttackStep.Phase.ACTIVE:
		if not actor.hitbox.is_active():
			actor.hitbox.activate(data.attack, actor, DamageInfo.Faction.ENEMY)
		actor.hitbox.scan()
	else:
		actor.hitbox.deactivate()
	if phase == AttackStep.Phase.DONE:
		transition_to(&"Recover")
