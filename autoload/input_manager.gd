extends Node
## Device registry and per-slot input routing (ARCHITECTURE §5).
##
## The ONLY place that touches raw [InputEvent]s and device ids. Everything else asks for
## slot-scoped input through this API (or reads a [CharacterIntent]).

signal join_requested(device: int)
signal binding_changed(slot: int)
## A slot that was using a joypad lost its last one.
signal slot_disconnected(slot: int)
## A slot that was waiting for a controller got one back.
signal slot_reconnected(slot: int)
signal joypad_connected(device: int)
signal joypad_disconnected(device: int)

enum DeviceKind { KEYBOARD_MOUSE, JOYPAD }

const MAX_SLOTS: int = 2
## Stick deflection that counts as "this pad is being used".
const USE_AXIS_THRESHOLD: float = 0.5

var _bindings: Array[DeviceBinding] = []
var _names: Array[Dictionary] = []  # per slot: Dictionary[StringName, StringName]
var _last_device_kind: Array[DeviceKind] = []
var _last_pad: Array[int] = []
var _awaiting_reconnect: Array[int] = []
var _mouse_delta: Vector2 = Vector2.ZERO
var _rebind_process_frame: int = -1
var _rebind_physics_frame: int = -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -100
	for slot: int in MAX_SLOTS:
		var names: Dictionary[StringName, StringName] = {}
		for action: StringName in PlayerActionMap.SLOT_ACTIONS:
			names[action] = PlayerActionMap.slot_action(slot, action)
		_names.append(names)
		_bindings.append(null)
		_last_device_kind.append(DeviceKind.KEYBOARD_MOUSE)
		_last_pad.append(-1)
	for action: StringName in PlayerActionMap.SLOT_ACTIONS:
		if not InputMap.has_action(action):
			push_error("InputManager: canonical action '%s' missing from project.godot" % action)
	assign(0, DeviceBinding.new(true, Input.get_connected_joypads()))
	_rebuild_slot(1)  # creates empty p1_* actions so queries never error
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


# --- Bindings ------------------------------------------------------------------------------------

## Gives [param slot] a new device binding and regenerates its pN_* actions.
func assign(slot: int, binding: DeviceBinding) -> void:
	_bindings[slot] = binding
	_awaiting_reconnect.erase(slot)
	_rebuild_slot(slot)
	binding_changed.emit(slot)


## Removes all devices from [param slot].
func unassign(slot: int) -> void:
	_bindings[slot] = null
	_awaiting_reconnect.erase(slot)
	_last_pad[slot] = -1
	_rebuild_slot(slot)
	binding_changed.emit(slot)


## Restores solo routing: slot 0 owns the keyboard and every connected pad.
func reset_to_solo() -> void:
	unassign(1)
	assign(0, DeviceBinding.new(true, Input.get_connected_joypads()))


func get_binding(slot: int) -> DeviceBinding:
	return _bindings[slot]


func is_slot_active(slot: int) -> bool:
	return _bindings[slot] != null


func action_name(slot: int, action: StringName) -> StringName:
	return _names[slot].get(action, &"")


func last_device_kind(slot: int) -> DeviceKind:
	return _last_device_kind[slot]


## Last joypad id [param slot] used, or -1.
func last_used_pad(slot: int) -> int:
	return _last_pad[slot]


## Best pad for a debug force-join: a connected pad Player 1 isn't using, else any pad.
func suggest_join_pad() -> int:
	var pads: Array[int] = Input.get_connected_joypads()
	for pad: int in pads:
		if pad != _last_pad[0]:
			return pad
	return pads[0] if not pads.is_empty() else -1


# --- Queries (slot-scoped) -----------------------------------------------------------------------

func is_pressed(slot: int, action: StringName) -> bool:
	if _bindings[slot] == null:
		return false
	return Input.is_action_pressed(action_name(slot, action))


func is_just_pressed(slot: int, action: StringName) -> bool:
	if _bindings[slot] == null or _is_rebind_frame():
		return false
	return Input.is_action_just_pressed(action_name(slot, action))


func is_just_released(slot: int, action: StringName) -> bool:
	if _bindings[slot] == null:
		return false
	return Input.is_action_just_released(action_name(slot, action))


## True if any active slot just pressed [param action].
func any_slot_just_pressed(action: StringName) -> bool:
	for slot: int in MAX_SLOTS:
		if is_just_pressed(slot, action):
			return true
	return false


## Left stick / WASD, x = right, y = back (Input.get_vector convention).
func get_move_vector(slot: int) -> Vector2:
	if _bindings[slot] == null:
		return Vector2.ZERO
	var n: Dictionary = _names[slot]
	return Input.get_vector(n[&"move_left"], n[&"move_right"], n[&"move_forward"], n[&"move_back"])


## Right stick / arrow keys, x = right, y = down.
func get_camera_vector(slot: int) -> Vector2:
	if _bindings[slot] == null:
		return Vector2.ZERO
	var n: Dictionary = _names[slot]
	return Input.get_vector(n[&"camera_left"], n[&"camera_right"], n[&"camera_up"], n[&"camera_down"])


## Mouse motion accumulated since the last call, in screen pixels. Only the slot that owns the
## keyboard/mouse receives it.
func consume_mouse_delta(slot: int) -> Vector2:
	var binding: DeviceBinding = _bindings[slot]
	if binding == null or not binding.uses_keyboard_mouse:
		return Vector2.ZERO
	var delta: Vector2 = _mouse_delta
	_mouse_delta = Vector2.ZERO
	return delta


## Global debug actions (debug builds only).
func is_debug_just_pressed(action: StringName) -> bool:
	return OS.is_debug_build() and InputMap.has_action(action) and Input.is_action_just_pressed(action)


# --- Output --------------------------------------------------------------------------------------

## Rumbles every pad [param slot] owns.
func rumble(slot: int, weak: float, strong: float, duration_s: float) -> void:
	if not Settings.get_value(&"rumble") or _bindings[slot] == null:
		return
	for pad: int in _bindings[slot].joypads:
		Input.start_joy_vibration(pad, weak, strong, duration_s)


func set_mouse_captured(captured: bool) -> void:
	var wants_capture: bool = captured and _bindings[0] != null and _bindings[0].uses_keyboard_mouse
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if wants_capture else Input.MOUSE_MODE_VISIBLE


# --- Raw events ----------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_mouse_delta += (event as InputEventMouseMotion).screen_relative
		return
	if event is InputEventKey or event is InputEventMouseButton:
		if event.is_pressed():
			_mark_keyboard_used()
			if event is InputEventMouseButton and not get_tree().paused:
				set_mouse_captured(true)
		return
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		_on_joypad_event(event)


func _on_joypad_event(event: InputEvent) -> void:
	var device: int = event.device
	var is_button_press: bool = event is InputEventJoypadButton and event.is_pressed()
	var is_significant: bool = is_button_press or (
			event is InputEventJoypadMotion
			and absf((event as InputEventJoypadMotion).axis_value) >= USE_AXIS_THRESHOLD)
	if not is_significant:
		return
	var solo: bool = _bindings[1] == null
	if solo and is_button_press and (event as InputEventJoypadButton).button_index == JOY_BUTTON_START:
		if device != _last_pad[0] and not get_tree().paused:
			# Drop-in: Start on any pad other than the one Player 1 is playing on. Suppress
			# Player 1's pause (solo slot 0 owns every pad) for this frame.
			_mark_rebind_frame()
			join_requested.emit(device)
			return
	for slot: int in MAX_SLOTS:
		if _bindings[slot] != null and _bindings[slot].owns_joypad(device):
			_last_pad[slot] = device
			_last_device_kind[slot] = DeviceKind.JOYPAD


func _mark_keyboard_used() -> void:
	for slot: int in MAX_SLOTS:
		if _bindings[slot] != null and _bindings[slot].uses_keyboard_mouse:
			_last_device_kind[slot] = DeviceKind.KEYBOARD_MOUSE


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected:
		joypad_connected.emit(device)
		if not _awaiting_reconnect.is_empty():
			var slot: int = _awaiting_reconnect.pop_front()
			var binding: DeviceBinding = _bindings[slot] if _bindings[slot] != null else DeviceBinding.new()
			binding.joypads.append(device)
			_rebuild_slot(slot)
			binding_changed.emit(slot)
			slot_reconnected.emit(slot)
		elif _bindings[1] == null and _bindings[0] != null and not _bindings[0].owns_joypad(device):
			_bindings[0].joypads.append(device)
			_rebuild_slot(0)
			binding_changed.emit(0)
		return
	joypad_disconnected.emit(device)
	for slot: int in MAX_SLOTS:
		var binding: DeviceBinding = _bindings[slot]
		if binding == null or not binding.owns_joypad(device):
			continue
		binding.joypads.erase(device)
		_rebuild_slot(slot)
		binding_changed.emit(slot)
		var was_on_this_pad: bool = _last_pad[slot] == device
		if was_on_this_pad:
			_last_pad[slot] = -1
		var lost_only_controller: bool = binding.joypads.is_empty() and (
				not binding.uses_keyboard_mouse or _last_device_kind[slot] == DeviceKind.JOYPAD)
		if was_on_this_pad and lost_only_controller and not _awaiting_reconnect.has(slot):
			_awaiting_reconnect.append(slot)
			slot_disconnected.emit(slot)


func _rebuild_slot(slot: int) -> void:
	var binding: DeviceBinding = _bindings[slot] if _bindings[slot] != null else DeviceBinding.new()
	for action: StringName in PlayerActionMap.SLOT_ACTIONS:
		if not InputMap.has_action(action):
			continue
		var slot_name: StringName = action_name(slot, action)
		var deadzone: float = InputMap.action_get_deadzone(action)
		if InputMap.has_action(slot_name):
			# action_erase_events also releases the action if it was held.
			InputMap.action_erase_events(slot_name)
			InputMap.action_set_deadzone(slot_name, deadzone)
		else:
			InputMap.add_action(slot_name, deadzone)
		var template: Array[InputEvent] = InputMap.action_get_events(action)
		for event: InputEvent in PlayerActionMap.events_for_binding(template, binding):
			InputMap.action_add_event(slot_name, event)
	_mark_rebind_frame()


## Godot keeps "just pressed" true for the rest of the frame even after a release, so presses
## that caused a rebind (e.g. the drop-in Start press) are ignored until the next frame.
func _mark_rebind_frame() -> void:
	_rebind_process_frame = Engine.get_process_frames()
	_rebind_physics_frame = Engine.get_physics_frames() + 1


func _is_rebind_frame() -> bool:
	if Engine.is_in_physics_frame():
		return Engine.get_physics_frames() <= _rebind_physics_frame
	return Engine.get_process_frames() <= _rebind_process_frame
