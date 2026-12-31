extends ProtagonistState
## Attack held down: walk slowly while charging, release to spin (longer charge = bigger spin).

const TURN_RATE_DEG: float = 360.0
const LEVEL_COLORS: Array[Color] = [Color.WHITE, Color(1.0, 0.85, 0.4), Color(0.5, 0.9, 1.0)]

var _held_s: float = 0.0
var _level: int = 0


func enter(_msg: Dictionary) -> void:
	_held_s = 0.0
	_level = 0
	actor.visual.play_hook(&"charge_loop")


func physics_update(delta: float) -> void:
	walk_slowly(data.charge_speed, TURN_RATE_DEG, delta)
	if not actor.is_on_floor():
		transition_to(&"Fall")
		return
	if intent().is_held(&"attack"):
		_held_s = intent().held_time(&"attack")
		var level: int = data.combo.charge_level(_held_s)
		if level > _level:
			_level = level
			actor.visual.flash(LEVEL_COLORS[level], 0.3)
		if intent().consume(&"context_action"):
			start_dodge()
		return
	match data.combo.charge_level(_held_s):
		0:
			transition_to(grounded_state())
		1:
			transition_to(&"Attack", {&"step": data.combo.spin})
		_:
			transition_to(&"Attack", {&"step": data.combo.full_spin})
