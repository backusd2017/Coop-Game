extends "res://tests/integration/phase1_test_base.gd"
## Phase 1 movement tests: running, rolling, the jump button, ramps, stairs and steep slopes.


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


func test_jump_button_jumps_and_lands() -> void:
	var start: Vector3 = wren.global_position
	var peak: float = start.y
	await _tap(&"jump")
	assert_eq(wren.state_machine.current_name(), &"Jump")
	for i: int in 45:
		await wait_physics_frames(1)
		peak = maxf(peak, wren.global_position.y)
	assert_between(peak - start.y, 0.6, 1.0, "hop height")
	assert_true(wren.is_on_floor(), "landed again")
	assert_lt(Vector2(wren.global_position.x - start.x, wren.global_position.z - start.z).length(), 0.3,
			"a standing jump goes straight up")


func test_running_off_a_ledge_never_jumps_by_itself() -> void:
	var jumped: bool = await _run_east(6.0, INF, 15.0)
	assert_false(jumped, "no jump without the button")
	assert_lt(wren.global_position.y, 0.5, "dropped into the 2 m gap")


func test_jump_clears_two_metre_gap() -> void:
	var jumped: bool = await _run_east(6.0, 10.6, 14.5)
	assert_true(jumped, "the jump button jumped")
	assert_gt(wren.global_position.x, 13.0, "landed on platform B")
	assert_gt(wren.global_position.y, 1.9, "still at platform height")


func test_slightly_late_jump_still_counts() -> void:
	_place_facing_east(wren, Vector3(9.0, 2.05, -12.0))
	await wait_physics_frames(3)
	_hold(&"move_forward")
	var ticks: int = 0
	while ticks < 90 and wren.state_machine.current_name() != &"Fall":
		await wait_physics_frames(1)
		ticks += 1
	assert_eq(wren.state_machine.current_name(), &"Fall", "walked off the edge")
	await _tap(&"jump")
	assert_eq(wren.state_machine.current_name(), &"Jump")


func test_no_second_jump_in_mid_air() -> void:
	await _tap(&"jump")
	await wait_physics_frames(6)
	var rising_speed: float = wren.velocity.y
	await _tap(&"jump")
	assert_lt(wren.velocity.y, rising_speed, "a mid-air press gives no extra lift")


func test_wide_gap_is_too_far_even_with_a_jump() -> void:
	var jumped: bool = await _run_east(16.5, 18.6, 30.0)
	assert_true(jumped)
	assert_lt(wren.global_position.y, 0.5, "fell short in the 4.5 m gap")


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


func test_fifty_degree_slope_lets_you_up_a_little_then_slides_you_back() -> void:
	wren.teleport(Transform3D(Basis.IDENTITY, Vector3(-34.0, 0.05, 1.0)))
	Session.controllers[0].camera.snap_behind()
	await wait_physics_frames(3)
	_hold(&"move_forward")
	var peak: float = 0.0
	var ticks: int = 0
	while ticks < 90 and wren.state_machine.current_name() != &"Slide":
		await wait_physics_frames(1)
		ticks += 1
	assert_eq(wren.state_machine.current_name(), &"Slide", "running into the slope starts a slide")
	_release(&"move_forward")
	ticks = 0
	while ticks < 120 and wren.state_machine.current_name() == &"Slide":
		await wait_physics_frames(1)
		ticks += 1
		peak = maxf(peak, wren.global_position.y)
	assert_between(peak, 0.3, 1.0, "momentum carries Wren a little way up")
	await wait_physics_frames(20)
	assert_true(wren.is_on_floor())
	assert_lt(wren.global_position.y, 0.1, "and gravity slides Wren back to the bottom")


func test_fifty_degree_slope_cannot_be_climbed_by_mashing_buttons() -> void:
	wren.teleport(Transform3D(Basis.IDENTITY, Vector3(-34.0, 0.05, -1.0)))
	Session.controllers[0].camera.snap_behind()
	_hold(&"move_forward")
	var peak: float = 0.0
	for i: int in 20:
		await _tap(&"jump" if i % 2 == 0 else &"context_action")
		for j: int in 4:
			await wait_physics_frames(1)
			peak = maxf(peak, wren.global_position.y)
	_release(&"move_forward")
	assert_lt(peak, 1.5, "jumping and rolling never gets up the 4.6 m slope")


func test_sliding_down_from_high_on_the_slope() -> void:
	wren.teleport(Transform3D(Basis.IDENTITY, Vector3(-34.0, 3.2, -4.0)))
	await wait_seconds(1.5)
	assert_lt(wren.global_position.y, 0.1, "slid all the way down without any input")
	assert_true(wren.is_on_floor())
