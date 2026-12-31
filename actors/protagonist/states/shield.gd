extends ProtagonistState
## Shield raised: blocks hits from the front, parries in the first moments (ARCHITECTURE §9.3).

const TURN_RATE_DEG: float = 360.0


func enter(_msg: Dictionary) -> void:
	actor.combat.raise_guard()
	actor.visual.play_hook(&"shield_hold")


func exit() -> void:
	actor.combat.lower_guard()


func physics_update(delta: float) -> void:
	walk_slowly(data.run_speed * data.shield_speed_mult, TURN_RATE_DEG, delta)
	if not actor.is_on_floor():
		transition_to(&"Fall", {&"can_jump": true})
	elif try_button_action():
		return
	elif not intent().is_held(&"shield"):
		transition_to(grounded_state())
	elif actor.visual.current_hook() != &"shield_hold" and not actor.visual.is_hook_playing():
		actor.visual.play_hook(&"shield_hold")  # back to guarding after an impact
