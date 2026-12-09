extends "res://actors/protagonist/states/fall.gd"
## Automatic hop when running off a ledge toward a landing (keeps run speed, then falls).


func enter(_msg: Dictionary) -> void:
	actor.velocity.y = data.ledge_jump_velocity
	var planar: Vector3 = actor.planar_velocity()
	var keep_speed: float = maxf(planar.length(), data.run_speed * 0.9)
	var direction: Vector3 = planar.normalized() if planar.length_squared() > 0.01 else actor.forward()
	actor.velocity.x = direction.x * keep_speed
	actor.velocity.z = direction.z * keep_speed
	actor.visual.play_hook(&"ledge_jump")
