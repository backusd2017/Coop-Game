extends EnemyState
## Knocked off balance by a heavy hit or a parry.

var _duration: float = 0.7


func enter(msg: Dictionary) -> void:
	_duration = msg.get(&"duration", data.stagger_s)
	actor.visual.play_hook(&"stagger", -1.0, _duration)


func physics_update(delta: float) -> void:
	actor.move_body(Vector3.ZERO, delta)
	if time_in_state >= _duration:
		transition_to(&"Chase")
