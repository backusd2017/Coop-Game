extends GutTest
## Phase 1 integration: boots the real main.tscn (with the Phase 1 test room) and drives it
## through simulated input. Covers solo boot, movement, roll, swap, drop-in/out, layouts,
## the ledge auto-jump and companion regroup.

const MAIN_SCENE: PackedScene = preload("res://main/main.tscn")

var main: Node
var wren: Protagonist
var sable: Protagonist
var viewport_manager: ViewportManager


func before_each() -> void:
	main = MAIN_SCENE.instantiate()
	add_child_autofree(main)
	viewport_manager = main.get_node(^"%ViewportManager") as ViewportManager
	wren = Session.party[0]
	sable = Session.party[1]
	await wait_physics_frames(10)


func after_each() -> void:
	for action: StringName in PlayerActionMap.SLOT_ACTIONS:
		for slot: int in InputManager.MAX_SLOTS:
			var slot_action: StringName = InputManager.action_name(slot, action)
			if InputMap.has_action(slot_action):
				Input.action_release(slot_action)
	Settings.set_value(&"split_orientation", Settings.SplitOrientation.SIDE_BY_SIDE)


func _hold(action: StringName, slot: int = 0) -> void:
	Input.action_press(InputManager.action_name(slot, action))


func _release(action: StringName, slot: int = 0) -> void:
	Input.action_release(InputManager.action_name(slot, action))


func _tap(action: StringName, slot: int = 0) -> void:
	_hold(action, slot)
	await wait_physics_frames(2)
	_release(action, slot)


## Places [param hero] facing +X with slot 0's camera directly behind it.
func _place_facing_east(hero: Protagonist, position: Vector3) -> void:
	hero.teleport(Transform3D(Basis(Vector3.UP, -PI / 2.0), position))
	Session.controllers[0].camera.snap_behind()


func test_boots_into_solo() -> void:
	assert_eq(Session.mode, Session.Mode.SOLO)
	assert_eq(viewport_manager.layout, SplitLayout.Layout.SOLO)
	assert_false(viewport_manager.pane_b.visible, "pane B hidden in solo")
	assert_eq(Session.get_controlled(0), wren)
	assert_eq(wren.controller_slot, 0)
	assert_true(sable.companion_brain.active, "Sable is the AI companion")
	assert_true(wren.is_on_floor(), "Wren spawned on the ground")


func test_move_forward_is_camera_relative() -> void:
	var start: Vector3 = wren.global_position
	_hold(&"move_forward")
	await wait_seconds(0.6)
	_release(&"move_forward")
	var moved: Vector3 = wren.global_position - start
	assert_lt(moved.z, -1.5, "forward (camera faces -Z at spawn) moves toward -Z")
	assert_lt(absf(moved.x), 0.3)
	assert_almost_eq(wren.planar_speed(), wren.data.run_speed, 0.6, "keyboard = full run")


func test_roll_has_iframes_and_returns_to_ground_state() -> void:
	_hold(&"context_action")
	await wait_physics_frames(2)
	_release(&"context_action")
	assert_eq(wren.state_machine.current_name(), &"Roll")
	await wait_seconds(0.15)
	assert_true(wren.invulnerable, "i-frames mid-roll")
	await wait_seconds(0.5)
	assert_ne(wren.state_machine.current_name(), &"Roll")
	assert_false(wren.invulnerable)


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


func test_auto_jump_clears_two_metre_gap() -> void:
	_place_facing_east(wren, Vector3(6.0, 2.05, -12.0))
	await wait_physics_frames(3)
	_hold(&"move_forward")
	var jumped: bool = false
	var elapsed: float = 0.0
	while elapsed < 2.0 and wren.global_position.x < 15.0:
		await wait_physics_frames(1)
		elapsed += 1.0 / 60.0
		jumped = jumped or wren.state_machine.current_name() == &"LedgeJump"
	_release(&"move_forward")
	await wait_physics_frames(5)
	assert_true(jumped, "running off the ledge triggered the auto-jump")
	assert_gt(wren.global_position.x, 13.0, "landed on platform B")
	assert_gt(wren.global_position.y, 1.9, "still at platform height")


func test_wide_gap_is_too_far() -> void:
	_place_facing_east(wren, Vector3(16.5, 2.05, -12.0))
	await wait_physics_frames(3)
	_hold(&"move_forward")
	await wait_seconds(1.6)
	_release(&"move_forward")
	await wait_seconds(0.5)
	assert_lt(wren.global_position.y, 0.5, "no auto-jump: dropped into the 4.5 m gap")


func test_companion_regroups_when_far_behind() -> void:
	wren.teleport(Transform3D(Basis.IDENTITY, Vector3(30.0, 0.05, 30.0)))
	await wait_seconds(0.4)
	assert_lt(sable.global_position.distance_to(wren.global_position), 5.0, "Sable teleported to Wren")


func test_companion_hold_toggle() -> void:
	Session.companion_command(0)
	assert_eq(sable.companion_brain.mode, CompanionBrain.Mode.HOLD)
	var held_at: Vector3 = sable.global_position
	_hold(&"move_forward")
	await wait_seconds(0.6)
	_release(&"move_forward")
	assert_lt(sable.global_position.distance_to(held_at), 0.3, "holding companion stays put")
	Session.companion_command(0)
	assert_eq(sable.companion_brain.mode, CompanionBrain.Mode.FOLLOW)


## Runs [param hero] (slot 0) toward −Z from [param start] for [param seconds]; returns its end position.
func _run_north(start: Vector3, seconds: float) -> Vector3:
	wren.teleport(Transform3D(Basis.IDENTITY, start))
	Session.controllers[0].camera.snap_behind()
	await wait_physics_frames(3)
	_hold(&"move_forward")
	await wait_seconds(seconds)
	_release(&"move_forward")
	await wait_physics_frames(10)
	return wren.global_position


func test_plateau_ramp_leads_up_to_plateau() -> void:
	var end: Vector3 = await _run_north(Vector3(-14.0, 0.05, 3.0), 2.0)
	assert_gt(end.y, 0.9, "walked up the ramp onto the 1 m plateau (end %s)" % end)


func test_jump_ramp_leads_up_to_platform_a() -> void:
	var end: Vector3 = await _run_north(Vector3(8.0, 0.05, 4.0), 2.5)
	assert_gt(end.y, 1.9, "walked up the ramp onto the 2 m platform (end %s)" % end)


func test_stairs_are_climbable() -> void:
	var end: Vector3 = await _run_north(Vector3(0.0, 0.05, -7.0), 1.2)
	assert_gt(end.y, 1.4, "climbed the stairs onto the landing (end %s)" % end)


func test_thirty_degree_slope_is_walkable() -> void:
	var end: Vector3 = await _run_north(Vector3(-28.0, 0.05, 2.0), 2.0)
	assert_gt(end.y, 2.9, "reached the top of the 30° slope (end %s)" % end)


func test_fifty_degree_slope_is_too_steep() -> void:
	var end: Vector3 = await _run_north(Vector3(-34.0, 0.05, 2.0), 2.0)
	assert_lt(end.y, 2.0, "the 50° slope can't be climbed (end %s)" % end)
