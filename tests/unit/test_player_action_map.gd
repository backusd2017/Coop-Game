extends GutTest
## PlayerActionMap: cloning canonical actions into per-slot, per-device actions.


func _template() -> Array[InputEvent]:
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.device = -1
	var button: InputEventJoypadButton = InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_A
	button.device = -1
	var axis: InputEventJoypadMotion = InputEventJoypadMotion.new()
	axis.axis = JOY_AXIS_LEFT_X
	axis.axis_value = -1.0
	axis.device = -1
	var mouse: InputEventMouseButton = InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	var events: Array[InputEvent] = [key, button, axis, mouse]
	return events


func test_slot_action_name() -> void:
	assert_eq(PlayerActionMap.slot_action(0, &"attack"), &"p0_attack")
	assert_eq(PlayerActionMap.slot_action(1, &"move_left"), &"p1_move_left")


func test_keyboard_only_binding_gets_only_keyboard_and_mouse_events() -> void:
	var events: Array[InputEvent] = PlayerActionMap.events_for_binding(
			_template(), DeviceBinding.new(true, []))
	assert_eq(events.size(), 2)
	for event: InputEvent in events:
		assert_true(PlayerActionMap.is_keyboard_mouse_event(event))
		assert_eq(event.device, -1, "keyboard/mouse events stay device-agnostic")


func test_pad_only_binding_clones_pad_events_per_device() -> void:
	var pads: Array[int] = [0, 2]
	var events: Array[InputEvent] = PlayerActionMap.events_for_binding(
			_template(), DeviceBinding.new(false, pads))
	assert_eq(events.size(), 4, "2 pad events x 2 pads")
	var devices: Array[int] = []
	for event: InputEvent in events:
		assert_true(PlayerActionMap.is_joypad_event(event))
		devices.append(event.device)
	devices.sort()
	var expected: Array[int] = [0, 0, 2, 2]
	assert_eq(devices, expected)


func test_combined_binding_and_template_untouched() -> void:
	var template: Array[InputEvent] = _template()
	var original_devices: Array[int] = []
	for event: InputEvent in template:
		original_devices.append(event.device)
	var pads: Array[int] = [1]
	var events: Array[InputEvent] = PlayerActionMap.events_for_binding(
			template, DeviceBinding.new(true, pads))
	assert_eq(events.size(), 4)
	for i: int in template.size():
		assert_eq(template[i].device, original_devices[i], "template events must not be mutated")


func test_empty_binding_produces_no_events() -> void:
	assert_eq(PlayerActionMap.events_for_binding(_template(), DeviceBinding.new()).size(), 0)


## Uses the real InputMap so device filtering (done by InputMap, not InputEvent.is_match) is
## exercised exactly as in game.
func test_two_slots_never_share_a_device() -> void:
	var p0_pads: Array[int] = [0]
	var p1_pads: Array[int] = [1]
	_register_test_action(&"test_p0_action", DeviceBinding.new(true, p0_pads))
	_register_test_action(&"test_p1_action", DeviceBinding.new(false, p1_pads))

	var pad1_press: InputEventJoypadButton = InputEventJoypadButton.new()
	pad1_press.button_index = JOY_BUTTON_A
	pad1_press.device = 1
	pad1_press.pressed = true
	assert_false(InputMap.event_is_action(pad1_press, &"test_p0_action"), "P1 must ignore pad 1")
	assert_true(InputMap.event_is_action(pad1_press, &"test_p1_action"), "P2 reacts to pad 1")

	var pad0_press: InputEventJoypadButton = pad1_press.duplicate() as InputEventJoypadButton
	pad0_press.device = 0
	assert_true(InputMap.event_is_action(pad0_press, &"test_p0_action"), "P1 reacts to pad 0")
	assert_false(InputMap.event_is_action(pad0_press, &"test_p1_action"), "P2 must ignore pad 0")

	var space: InputEventKey = InputEventKey.new()
	space.physical_keycode = KEY_SPACE
	space.device = InputEvent.DEVICE_ID_KEYBOARD
	space.pressed = true
	assert_true(InputMap.event_is_action(space, &"test_p0_action"), "P1 owns the keyboard")
	assert_false(InputMap.event_is_action(space, &"test_p1_action"), "P2 has no keyboard")


func after_each() -> void:
	for action: StringName in [&"test_p0_action", &"test_p1_action"]:
		if InputMap.has_action(action):
			InputMap.erase_action(action)


func _register_test_action(action: StringName, binding: DeviceBinding) -> void:
	InputMap.add_action(action)
	for event: InputEvent in PlayerActionMap.events_for_binding(_template(), binding):
		InputMap.action_add_event(action, event)


func test_jump_and_roll_are_on_separate_buttons() -> void:
	var key: InputEventKey = InputEventKey.new()
	key.device = InputEvent.DEVICE_ID_KEYBOARD
	key.pressed = true
	key.physical_keycode = KEY_SPACE
	assert_true(InputMap.event_is_action(key, &"jump"), "Space jumps")
	assert_false(InputMap.event_is_action(key, &"context_action"), "Space no longer rolls")
	key.physical_keycode = KEY_CTRL
	assert_true(InputMap.event_is_action(key, &"context_action"), "Ctrl rolls")

	var expected: Dictionary[StringName, JoyButton] = {
		&"jump": JOY_BUTTON_A, &"context_action": JOY_BUTTON_B, &"use_item": JOY_BUTTON_LEFT_STICK}
	for action: StringName in expected:
		var pad: InputEventJoypadButton = InputEventJoypadButton.new()
		pad.button_index = expected[action]
		pad.pressed = true
		for other: StringName in PlayerActionMap.SLOT_ACTIONS:
			assert_eq(InputMap.event_is_action(pad, other), other == action,
					"pad button %d vs %s" % [expected[action], other])


func test_project_defines_every_slot_action() -> void:
	for action: StringName in PlayerActionMap.SLOT_ACTIONS:
		assert_true(InputMap.has_action(action), "missing canonical action %s" % action)
