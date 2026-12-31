class_name ProtagonistState
extends State
## Base for protagonist states: typed access to the hero, its data and its intent.

## Analog deflection below which the stick counts as released.
const INPUT_EPSILON: float = 0.05
## On the ground, brushing past a steep slope slower than this (m/s) doesn't start a slide.
const MIN_SLIDE_APPROACH_SPEED: float = 1.0

var actor: Protagonist
var data: CharacterData


func setup(owner_actor: Node) -> void:
	actor = owner_actor as Protagonist
	assert(actor != null, "ProtagonistState '%s' needs a Protagonist owner" % name)
	data = actor.data


func intent() -> CharacterIntent:
	return actor.intent


## Analog stick magnitude 0..1.
func input_magnitude() -> float:
	return minf(actor.intent.move_world.length(), 1.0)


func has_move_input() -> bool:
	return input_magnitude() > INPUT_EPSILON


## Planar input direction, or the hero's forward when there is no input.
func input_direction_or_forward() -> Vector3:
	if has_move_input():
		return actor.intent.move_world.normalized()
	return actor.forward()


## Picks Idle or Move after an action finishes on the ground.
func grounded_state() -> StringName:
	return &"Move" if has_move_input() else &"Idle"


## Turns toward the lock-on target (or holds facing without one). False if not locked on.
func face_lock(delta: float) -> bool:
	if actor.lock_on.target != null:
		actor.face_towards(
				actor.lock_on.target.global_position - actor.global_position, data.turn_rate_deg, delta)
	return actor.lock_on.is_engaged()


## Shared movement for guarding and charging.
func walk_slowly(speed: float, turn_rate_deg: float, delta: float) -> void:
	actor.accelerate_planar(actor.intent.move_world.limit_length(1.0) * speed, data.acceleration, delta)
	if not face_lock(delta) and has_move_input():
		actor.face_towards(actor.intent.move_world, turn_rate_deg, delta)
	actor.apply_gravity(delta)
	actor.move_body()


## Starts whichever grounded action the player asked for. True if it handled the input.
func try_action() -> bool:
	if try_button_action():
		return true
	if intent().is_held(&"shield"):
		transition_to(&"Shield")
		return true
	return false


## The actions started by a press: jump, context (use or dodge), attack, spell and item.
func try_button_action() -> bool:
	if intent().consume(&"jump"):
		transition_to(&"Jump")
	elif intent().consume(&"context_action"):
		_use_or_dodge()
	elif intent().consume(&"attack"):
		transition_to(&"Attack")
	elif intent().consume(&"cast_spell"):
		return _try_cast()
	elif intent().consume(&"use_item") and actor.veil_lantern.can_raise():
		transition_to(&"Lantern")
	else:
		return false
	return true


## Roll, or a side-hop / backflip while locked on, depending on the stick.
func start_dodge() -> void:
	var dodge: StringName = &"Roll"
	if actor.lock_on.is_engaged():
		dodge = CombatRules.dodge_for(actor.intent.move_world, actor.forward())
	transition_to(dodge, {&"direction": input_direction_or_forward()})


func _try_cast() -> bool:
	var spell: SpellData = actor.spells.try_begin()
	if spell == null:
		return false
	transition_to(&"Cast", {&"spell": spell})
	return true


## Things in reach win over dodging, except when steering a dodge while locked on.
func _use_or_dodge() -> void:
	var focus: Interactable = actor.sensor.focus
	if focus == null or (actor.lock_on.is_engaged() and has_move_input()):
		start_dodge()
	elif focus.hold_s > 0.0:
		transition_to(&"Interact", {&"interactable": focus})
	else:
		focus.interact(actor)


## Enters Slide if the last move ran into (or landed on) a slope too steep to stand on.
## [param approach] is the velocity from just before that move, since the impact removes it.
func try_slide(approach: Vector3) -> bool:
	var normal: Vector3 = actor.steep_slope_normal()
	if normal == Vector3.ZERO:
		return false
	var uphill: Vector3 = (Vector3.UP - normal * normal.y).normalized()
	var uphill_speed: float = approach.dot(uphill)
	if actor.is_on_floor():
		# Walking in: a run-up carries you further than pushing from a standstill.
		var into_slope: Vector3 = -Vector3(normal.x, 0.0, normal.z).normalized()
		var push: float = actor.intent.move_world.dot(into_slope)
		uphill_speed = approach.dot(into_slope)
		if push < 0.3 and uphill_speed < MIN_SLIDE_APPROACH_SPEED:
			return false
		uphill_speed = clampf(uphill_speed, maxf(push, 0.0) * data.scramble_speed, data.run_speed)
	else:
		# Landing: capped low so a jump can't be chained into a climb.
		uphill_speed = clampf(uphill_speed, -data.slide_max_speed, data.scramble_speed)
	transition_to(&"Slide", {
		&"normal": normal,
		&"uphill_speed": uphill_speed,
		&"side_speed": approach.dot(uphill.cross(normal)),
	})
	return true
