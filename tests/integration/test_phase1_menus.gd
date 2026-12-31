extends "res://tests/integration/phase1_test_base.gd"
## Phase 1 menu tests: the pause menu and reconnect prompt driven by gamepad and keyboard events.

const PAD: int = 1

var menu: PauseMenu


func before_each() -> void:
	await super()
	menu = main.get_node(^"%PauseMenu") as PauseMenu
	var pads: Array[int] = [PAD]
	InputManager.assign(0, DeviceBinding.new(true, pads))


func after_each() -> void:
	menu.close()
	get_tree().paused = false
	super()


func _pad(button: JoyButton, pressed: bool, device: int = PAD) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
	await wait_process_frames(3)


func _tap_pad(button: JoyButton, device: int = PAD) -> void:
	await _pad(button, true, device)
	await _pad(button, false, device)


func _tap_escape() -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = KEY_ESCAPE
		event.physical_keycode = KEY_ESCAPE
		event.pressed = pressed
		Input.parse_input_event(event)
		await wait_process_frames(3)


func _open_menu() -> void:
	menu.open(0)
	await wait_process_frames(3)


func test_a_button_presses_resume() -> void:
	await _open_menu()
	await _tap_pad(JOY_BUTTON_A)
	assert_false(menu.visible, "A on Resume closes the menu")
	assert_false(get_tree().paused)
	await wait_physics_frames(5)
	assert_ne(wren.state_machine.current_name(), &"Jump", "and doesn't also jump")


func test_dpad_and_a_change_split_orientation() -> void:
	await _open_menu()
	await _tap_pad(JOY_BUTTON_DPAD_DOWN)
	await _tap_pad(JOY_BUTTON_A)
	assert_eq(Settings.get_value(&"split_orientation"), Settings.SplitOrientation.STACKED)
	assert_true(menu.visible, "the menu stays open")


func test_lock_on_mode_can_be_changed() -> void:
	await _open_menu()
	await _tap_pad(JOY_BUTTON_DPAD_DOWN)
	await _tap_pad(JOY_BUTTON_DPAD_DOWN)
	await _tap_pad(JOY_BUTTON_A)
	assert_eq(Settings.get_value(&"lock_on_mode"), Settings.LockOnMode.TOGGLE)
	await _tap_pad(JOY_BUTTON_A)
	assert_eq(Settings.get_value(&"lock_on_mode"), Settings.LockOnMode.HOLD)


func test_dread_effects_can_be_turned_down() -> void:
	await _open_menu()
	for i: int in 3:
		await _tap_pad(JOY_BUTTON_DPAD_DOWN)
	await _tap_pad(JOY_BUTTON_A)
	assert_eq(Settings.get_value(&"dread_fx_intensity"), 0.5)
	await _tap_pad(JOY_BUTTON_DPAD_DOWN)
	await _tap_pad(JOY_BUTTON_A)
	assert_true(Settings.get_value(&"reduce_distortion"))
	Settings.set_value(&"dread_fx_intensity", 1.0)
	Settings.set_value(&"reduce_distortion", false)


func test_player_two_can_use_the_menu_to_leave() -> void:
	Session.join(3)
	menu.open(1)
	await wait_process_frames(3)
	for i: int in 5:  # past the settings
		await _tap_pad(JOY_BUTTON_DPAD_DOWN, 3)
	await _tap_pad(JOY_BUTTON_A, 3)
	assert_eq(Session.mode, Session.Mode.SOLO, "Leave game (Player 2) works from Player 2's pad")
	assert_false(menu.visible)


func test_b_button_closes_the_menu_without_rolling() -> void:
	await _open_menu()
	await _pad(JOY_BUTTON_B, true)
	assert_false(menu.visible, "B closes the menu")
	var rolled: bool = false
	for i: int in 15:
		await wait_physics_frames(1)
		rolled = rolled or wren.state_machine.current_name() == &"Roll"
	assert_false(rolled, "the B press that closed the menu must not roll")
	await _pad(JOY_BUTTON_B, false)
	await _pad(JOY_BUTTON_B, true)
	await wait_physics_frames(2)
	assert_eq(wren.state_machine.current_name(), &"Roll", "the next B press rolls as usual")
	await _pad(JOY_BUTTON_B, false)


func test_start_and_escape_open_and_close_the_menu() -> void:
	await _tap_pad(JOY_BUTTON_A)  # Player 1 is using this pad, so Start pauses instead of joining.
	await _tap_pad(JOY_BUTTON_START)
	assert_true(menu.visible, "Start opens")
	await _tap_pad(JOY_BUTTON_START)
	assert_false(menu.visible, "Start closes")
	await _tap_escape()
	assert_true(menu.visible, "Esc opens")
	await _tap_escape()
	assert_false(menu.visible, "Esc closes")


func test_a_button_dismisses_the_reconnect_prompt() -> void:
	Session.join(3)
	var prompt: ReconnectPrompt = main.get_node(^"%ReconnectPrompt") as ReconnectPrompt
	prompt.open(1)
	await wait_process_frames(3)
	await _tap_pad(JOY_BUTTON_A)
	assert_false(prompt.visible, "the prompt says 'press A', so A must work")
	assert_eq(Session.mode, Session.Mode.SOLO)
