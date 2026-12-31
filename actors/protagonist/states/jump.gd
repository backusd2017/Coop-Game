extends "res://actors/protagonist/states/fall.gd"
## Jump button: hop up, keeping whatever ground speed the hero already had.


func enter(_msg: Dictionary) -> void:
	_can_jump = false
	actor.velocity.y = data.jump_velocity
	actor.visual.play_hook(&"jump")
