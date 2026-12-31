class_name CompanionCommandInput
extends Node
## The companion command button for one slot (ARCHITECTURE §10). Solo: tap = "Synergy!",
## hold = command wheel in slow motion. Co-op: ping.

const HOLD_S: float = 0.25
const WHEEL_TIME_SCALE: float = 0.3
## Mouse travel (pixels) that counts as pushing the stick all the way.
const MOUSE_RANGE_PX: float = 90.0

## Wheel entries, clockwise from the top.
const COMMANDS: Array[StringName] = [&"follow", &"assist", &"hold", &"prime"]
const LABELS: Array[String] = ["Follow me", "Attack!", "Hold here", "Cast first"]

var slot: int = 0
var is_open: bool = false
## Highlighted wheel entry, or -1.
var selection: int = -1

var _armed: bool = false
var _held_s: float = 0.0
var _aim: Vector2 = Vector2.ZERO


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_EXIT_TREE:
		_cancel()


func _process(delta: float) -> void:
	if InputManager.is_just_pressed(slot, &"companion_command"):
		if Session.is_coop():
			Session.ping(slot)
			return
		_armed = true
		_held_s = 0.0
	if not _armed:
		return
	if Session.get_companion() == null:
		_cancel()
	elif InputManager.is_pressed(slot, &"companion_command"):
		_held_s += delta
		if not is_open and _held_s >= HOLD_S:
			_open()
		if is_open:
			_aim_wheel()
	else:
		var chosen: int = selection
		var was_open: bool = is_open
		_cancel()
		if not was_open:
			Session.companion_command(slot)
		elif chosen >= 0:
			Session.companion_order(COMMANDS[chosen])


func _open() -> void:
	is_open = true
	selection = -1
	_aim = Vector2.ZERO
	InputManager.consume_mouse_delta(slot)
	Engine.time_scale = WHEEL_TIME_SCALE


func _aim_wheel() -> void:
	var stick: Vector2 = InputManager.get_camera_vector(slot)
	var mouse: Vector2 = InputManager.consume_mouse_delta(slot) / MOUSE_RANGE_PX
	if stick.length() >= CommandWheel.DEADZONE:
		_aim = stick
	elif mouse != Vector2.ZERO:
		_aim = (_aim + mouse).limit_length(1.0)
	var picked: int = CommandWheel.pick(_aim, COMMANDS.size())
	if picked >= 0:
		selection = picked


func _cancel() -> void:
	if is_open:
		Engine.time_scale = 1.0
	is_open = false
	_armed = false
	selection = -1
