extends ProtagonistState
## Casting: a short wind-up facing the aim point, then the spell. Channelled spells last while
## the button is held.

const RECOVER_S: float = 0.18

var _spell: SpellData
var _entity: SpellEntity
var _released: bool = false


func enter(msg: Dictionary) -> void:
	_spell = msg.get(&"spell") as SpellData
	_entity = null
	_released = false
	assert(_spell != null, "Cast needs a spell")
	actor.visual.play_hook(_spell.cast_hook, -1.0,
			-1.0 if _spell.channeled else _spell.cast_time_s + RECOVER_S)


func exit() -> void:
	if _spell.channeled and is_instance_valid(_entity) and not _entity.is_finished:
		_entity.expire()
	_entity = null


func physics_update(delta: float) -> void:
	actor.accelerate_planar(
			actor.intent.move_world.limit_length(1.0) * data.charge_speed, data.acceleration, delta)
	if actor.lock_on.target != null:
		face_lock(delta)
	else:
		actor.face_towards(actor.intent.aim_point - actor.global_position, data.turn_rate_deg, delta)
	actor.apply_gravity(delta)
	actor.move_body()
	if not actor.is_on_floor():
		transition_to(&"Fall")
	elif not _released:
		if intent().consume(&"context_action"):
			start_dodge()
		elif time_in_state >= _spell.cast_time_s:
			_released = true
			_entity = actor.spells.release(_spell)
	elif _spell.channeled:
		if not intent().is_held(&"cast_spell") or not is_instance_valid(_entity) or _entity.is_finished:
			transition_to(grounded_state())
	elif time_in_state >= _spell.cast_time_s + RECOVER_S:
		transition_to(grounded_state())
