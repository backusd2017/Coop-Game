extends ProtagonistState
## Out of hearts: lies still until the partner revives them ([HeroCombat.revive]).


func enter(_msg: Dictionary) -> void:
	actor.visual.play_hook(&"downed")


func physics_update(delta: float) -> void:
	actor.accelerate_planar(Vector3.ZERO, data.deceleration * 0.4, delta)
	actor.apply_gravity(delta)
	actor.move_body()
