extends EnemyState
## Tired after a swing: the opening to hit back.


func enter(_msg: Dictionary) -> void:
	actor.visual.play_hook(&"recover")


func physics_update(delta: float) -> void:
	actor.move_body(Vector3.ZERO, delta)
	if time_in_state >= data.recover_s:
		transition_to(&"Chase")
