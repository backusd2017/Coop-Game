extends "res://tests/integration/phase1_test_base.gd"
## Phase 1 session tests: solo boot, swap, drop-in/out, layouts and the AI companion.


func test_boots_into_solo() -> void:
	assert_eq(Session.mode, Session.Mode.SOLO)
	assert_eq(viewport_manager.layout, SplitLayout.Layout.SOLO)
	assert_false(viewport_manager.pane_b.visible, "pane B hidden in solo")
	assert_eq(Session.get_controlled(0), wren)
	assert_eq(wren.controller_slot, 0)
	assert_true(sable.companion_brain.active, "Sable is the AI companion")
	assert_true(wren.is_on_floor(), "Wren spawned on the ground")


func test_swap_hands_control_and_respects_cooldown() -> void:
	assert_true(Session.request_swap(0))
	assert_eq(Session.get_controlled(0), sable)
	assert_eq(sable.controller_slot, 0)
	assert_true(wren.companion_brain.active, "Wren becomes the companion")
	assert_eq(wren.companion_brain.leader, sable)
	assert_false(Session.request_swap(0), "cooldown blocks an instant re-swap")
	await wait_seconds(0.5)
	assert_true(Session.request_swap(0))
	assert_eq(Session.get_controlled(0), wren)


func test_swap_button_through_input() -> void:
	await _tap(&"swap_character")
	assert_eq(Session.get_controlled(0), sable)


func test_drop_in_via_start_on_untouched_pad_does_not_pause() -> void:
	# Solo slot 0 owns every pad, so pad 1's Start also fires p0_pause; the join must suppress it.
	var pads: Array[int] = [1]
	InputManager.assign(0, DeviceBinding.new(true, pads))
	var start: InputEventJoypadButton = InputEventJoypadButton.new()
	start.device = 1
	start.button_index = JOY_BUTTON_START
	start.pressed = true
	Input.parse_input_event(start)
	await wait_physics_frames(3)
	assert_eq(Session.mode, Session.Mode.CO_OP, "Start on an untouched pad joins Player 2")
	assert_eq(Session.get_controlled(1), sable)
	assert_false(get_tree().paused, "the joining press must not pause the game")
	assert_false((main.get_node(^"%PauseMenu") as Control).visible)
	assert_true(InputManager.get_binding(1).owns_joypad(1))
	assert_false(InputManager.get_binding(0).owns_joypad(1), "pad 1 removed from Player 1")
	var release: InputEventJoypadButton = start.duplicate() as InputEventJoypadButton
	release.pressed = false
	Input.parse_input_event(release)


func test_start_on_player_ones_own_pad_pauses_instead_of_joining() -> void:
	var pads: Array[int] = [1]
	InputManager.assign(0, DeviceBinding.new(true, pads))
	var press: InputEventJoypadButton = InputEventJoypadButton.new()
	press.device = 1
	press.button_index = JOY_BUTTON_A
	press.pressed = true
	Input.parse_input_event(press)
	var release: InputEventJoypadButton = press.duplicate() as InputEventJoypadButton
	release.pressed = false
	Input.parse_input_event(release)
	await wait_physics_frames(2)
	assert_eq(InputManager.last_used_pad(0), 1, "Player 1 is playing on pad 1")
	var start: InputEventJoypadButton = press.duplicate() as InputEventJoypadButton
	start.button_index = JOY_BUTTON_START
	Input.parse_input_event(start)
	await wait_process_frames(3)
	assert_eq(Session.mode, Session.Mode.SOLO, "Player 1's own Start never joins")
	assert_true(get_tree().paused, "it opens the pause menu")
	var start_up: InputEventJoypadButton = start.duplicate() as InputEventJoypadButton
	start_up.pressed = false
	Input.parse_input_event(start_up)
	(main.get_node(^"%PauseMenu") as PauseMenu).close()
	assert_false(get_tree().paused)


func test_join_splits_screen_and_leave_restores_solo() -> void:
	assert_true(Session.join(3))
	assert_eq(viewport_manager.layout, SplitLayout.Layout.SIDE_BY_SIDE)
	assert_true(viewport_manager.pane_b.visible)
	assert_true(viewport_manager.pane_b.sub_viewport.audio_listener_enable_3d)
	assert_false(sable.companion_brain.active, "a human now drives Sable")
	await wait_seconds(0.45)
	var a: Rect2 = Rect2(viewport_manager.pane_a.position, viewport_manager.pane_a.size)
	var b: Rect2 = Rect2(viewport_manager.pane_b.position, viewport_manager.pane_b.size)
	assert_almost_eq(a.size.x, b.size.x, 1.0, "panes split evenly")
	assert_true(b.position.x > a.position.x, "pane B on the right")
	assert_false(Session.request_swap(0), "no swapping in co-op")

	Session.leave(1)
	assert_eq(Session.mode, Session.Mode.SOLO)
	assert_true(sable.companion_brain.active, "Sable returns to AI")
	assert_null(InputManager.get_binding(1))
	await wait_seconds(0.45)
	assert_false(viewport_manager.pane_b.visible, "pane B hidden after the transition")
	assert_false(viewport_manager.pane_b.sub_viewport.audio_listener_enable_3d)


func test_split_orientation_setting_switches_layout() -> void:
	Session.join(3)
	Settings.set_value(&"split_orientation", Settings.SplitOrientation.STACKED)
	assert_eq(viewport_manager.layout, SplitLayout.Layout.STACKED)
	await wait_seconds(0.45)
	assert_true(viewport_manager.pane_b.position.y > viewport_manager.pane_a.position.y, "pane B below")
	Session.leave(1)


func test_co_op_players_move_independently() -> void:
	Session.join(3)
	var wren_start: Vector3 = wren.global_position
	var sable_start: Vector3 = sable.global_position
	_hold(&"move_forward", 1)
	await wait_seconds(0.5)
	_release(&"move_forward", 1)
	assert_gt(sable.global_position.distance_to(sable_start), 1.0, "P2 input moves Sable")
	assert_lt(wren.global_position.distance_to(wren_start), 0.2, "P2 input never moves Wren")
	Session.leave(1)


func test_companion_jumps_a_gap_to_follow() -> void:
	_place_facing_east(wren, Vector3(17.5, 2.05, -12.0))
	sable.teleport(Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(5.5, 2.05, -12.0)))
	var jumped: bool = false
	for i: int in 150:
		await wait_physics_frames(1)
		jumped = jumped or sable.state_machine.current_name() == &"Jump"
	assert_true(jumped, "Sable pressed jump at the edge")
	assert_gt(sable.global_position.x, 13.0, "and reached platform B")
	assert_gt(sable.global_position.y, 1.9)


func test_companion_regroups_when_leader_is_up_a_steep_slope() -> void:
	wren.teleport(Transform3D(Basis.IDENTITY, Vector3(-34.0, 4.65, -8.0)))
	sable.teleport(Transform3D(Basis.IDENTITY, Vector3(-34.0, 0.05, -1.0)))
	await wait_seconds(5.0)
	assert_gt(sable.global_position.y, 4.0, "gave up scrambling and teleported up to Wren")


func test_companion_regroups_when_far_behind() -> void:
	wren.teleport(Transform3D(Basis.IDENTITY, Vector3(30.0, 0.05, 30.0)))
	await wait_seconds(0.4)
	assert_lt(sable.global_position.distance_to(wren.global_position), 5.0, "Sable teleported to Wren")


func test_companion_hold_and_follow_orders() -> void:
	sable.companion_brain.hold()
	assert_eq(sable.companion_brain.mode, CompanionBrain.Mode.HOLD)
	var held_at: Vector3 = sable.global_position
	_hold(&"move_forward")
	await wait_seconds(0.6)
	_release(&"move_forward")
	assert_lt(sable.global_position.distance_to(held_at), 0.3, "holding companion stays put")
	Session.companion_order(&"follow")
	assert_eq(sable.companion_brain.mode, CompanionBrain.Mode.FOLLOW)
