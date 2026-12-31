extends ProtagonistState
## Holding the context button on something that takes time (reviving a partner).

var _interactable: Interactable


func enter(msg: Dictionary) -> void:
	_interactable = msg.get(&"interactable") as Interactable
	actor.visual.play_hook(&"interact")


func exit() -> void:
	if is_instance_valid(_interactable):
		_interactable.progress = 0.0
	_interactable = null


func physics_update(delta: float) -> void:
	actor.accelerate_planar(Vector3.ZERO, data.deceleration, delta)
	actor.apply_gravity(delta)
	actor.move_body()
	if (not is_instance_valid(_interactable) or not _interactable.can_interact(actor)
			or not intent().is_held(&"context_action") or not actor.is_on_floor()):
		transition_to(grounded_state())
		return
	actor.face_towards(_interactable.global_position - actor.global_position, data.turn_rate_deg, delta)
	_interactable.progress = clampf(time_in_state / _interactable.hold_s, 0.0, 1.0)
	if time_in_state >= _interactable.hold_s:
		_interactable.interact(actor)
		transition_to(grounded_state())
