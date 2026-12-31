class_name CharacterIntent
extends RefCounted
## The only input a character reads (CLAUDE.md §5.3 rule 2).
##
## Written each physics tick by exactly one driver — a human [PlayerController] or an AI
## [CompanionBrain] — and consumed by the character's states. Has its own clock so input
## buffering is deterministic and testable.

## Desired planar movement in world space. Length 0..1 (analog).
var move_world: Vector3 = Vector3.ZERO
## World-space point the driver is aiming at (spells, tether). Phase 3.
var aim_point: Vector3 = Vector3.ZERO

## Direction the driver is looking, for choosing lock-on targets.
var view_forward: Vector3 = Vector3.FORWARD
## AI only: what to lock onto (humans use the lock_on button).
var desired_target: LockOnTarget

var _time: float = 0.0
var _held: Dictionary[StringName, bool] = {}
var _held_since: Dictionary[StringName, float] = {}
var _pressed_at: Dictionary[StringName, float] = {}


## Advances the intent clock. Drivers call this once per tick before writing.
func advance(delta: float) -> void:
	_time += delta


## Current intent clock (seconds).
func now() -> float:
	return _time


## Mirrors a held button. A rising edge records a buffered press.
func set_held(action: StringName, held: bool) -> void:
	var was_held: bool = _held.get(action, false)
	if held and not was_held:
		_pressed_at[action] = _time
		_held_since[action] = _time
	_held[action] = held


## Mirrors a held button without recording a press, for buttons that were already down (e.g. the
## one that just closed a menu).
func sync_held(action: StringName, held: bool) -> void:
	if held and not is_held(action):
		_held_since[action] = _time
	_held[action] = held


## Records a one-shot press without holding (AI convenience).
func press(action: StringName) -> void:
	_pressed_at[action] = _time


func is_held(action: StringName) -> bool:
	return _held.get(action, false)


## Seconds the action has been held, or 0 if not held.
func held_time(action: StringName) -> float:
	if not is_held(action):
		return 0.0
	return _time - _held_since.get(action, _time)


## True (once) if [param action] was pressed within the last [param buffer_s] seconds.
## Consuming removes the press so it can't trigger twice.
func consume(action: StringName, buffer_s: float = 0.15) -> bool:
	if not _pressed_at.has(action):
		return false
	var age: float = _time - _pressed_at[action]
	_pressed_at.erase(action)
	return age <= buffer_s


## Like [method consume] but leaves the press in the buffer.
func peek(action: StringName, buffer_s: float = 0.15) -> bool:
	if not _pressed_at.has(action):
		return false
	return _time - _pressed_at[action] <= buffer_s


## Drops all input. Called when control of the character changes hands.
func clear() -> void:
	move_world = Vector3.ZERO
	desired_target = null
	_held.clear()
	_held_since.clear()
	_pressed_at.clear()
