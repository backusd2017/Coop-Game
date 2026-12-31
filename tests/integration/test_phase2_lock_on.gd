extends "res://tests/integration/phase2_test_base.gd"
## Lock-on, strafing, camera framing, per-pane reticles, and using things.


func before_each() -> void:
	await super()
	_bench_sable()
	_put(wren, Vector3(0, 0.05, 2), dummy.global_position)
	await wait_physics_frames(3)


func test_hold_to_lock_strafe_and_release() -> void:
	_hold(&"lock_on")
	await wait_physics_frames(3)
	assert_eq(wren.lock_on.target, dummy.lock_on_target)
	_hold(&"move_right")
	await wait_seconds(0.8)
	_release(&"move_right")
	var to_dummy: Vector3 = dummy.global_position - wren.global_position
	assert_gt(wren.global_position.x, 1.5, "strafed right")
	assert_lt(wren.forward().angle_to(to_dummy), 0.2, "still facing the dummy")
	await wait_seconds(0.5)
	var view: Vector3 = -Session.controllers[0].camera.get_planar_basis().z
	assert_lt(view.angle_to(to_dummy), 0.2, "camera looks at the dummy")
	_release(&"lock_on")
	await wait_physics_frames(3)
	assert_null(wren.lock_on.target)
	assert_false(wren.lock_on.is_engaged())


func test_retap_cycles_targets() -> void:
	_hold(&"lock_on")
	await wait_physics_frames(3)
	var first: LockOnTarget = wren.lock_on.target
	_release(&"lock_on")
	await wait_physics_frames(3)
	_hold(&"lock_on")
	await wait_physics_frames(3)
	assert_not_null(wren.lock_on.target)
	assert_ne(wren.lock_on.target, first)


func test_toggle_mode_stays_locked() -> void:
	Settings.set_value(&"lock_on_mode", Settings.LockOnMode.TOGGLE)
	await _tap(&"lock_on")
	await wait_physics_frames(10)
	assert_eq(wren.lock_on.target, dummy.lock_on_target)


func test_lock_with_no_target_is_parallel_strafe() -> void:
	_put(wren, Vector3(0, 0.05, 14), Vector3(0, 0, 30))
	_hold(&"lock_on")
	await wait_physics_frames(3)
	assert_null(wren.lock_on.target)
	assert_true(wren.lock_on.parallel)
	var facing: Vector3 = wren.forward()
	_hold(&"move_left")
	await wait_seconds(0.4)
	assert_lt(wren.forward().angle_to(facing), 0.05, "facing doesn't change")


func test_lock_breaks_behind_a_wall() -> void:
	_hold(&"lock_on")
	await wait_physics_frames(3)
	assert_not_null(wren.lock_on.target)
	for enemy: EnemyBase in [other_dummy, sparring]:
		enemy.kill()
	wren.teleport(Transform3D(Basis.IDENTITY, Vector3(-9, 0.05, 6)))
	dummy.global_position = Vector3(-9, 0, -4)
	await wait_seconds(0.8)
	assert_null(wren.lock_on.target, "a pillar is in the way")


func test_letterbox_and_reticles_stay_in_their_own_pane() -> void:
	Session.join(0)
	await wait_physics_frames(5)
	_hold(&"lock_on")
	await wait_seconds(0.5)
	var hud_a: PlayerHUD = viewport_manager.pane_a.hud
	var hud_b: PlayerHUD = viewport_manager.pane_b.hud
	assert_gt((hud_a.get_child(0) as Control).size.y, 20.0, "letterbox on pane A")
	assert_lt((hud_b.get_child(0) as Control).size.y, 1.0, "none on pane B")
	var reticle: LockOnReticle = wren.get_node(^"%Reticle") as LockOnReticle
	assert_true(reticle.visible)
	assert_ne(viewport_manager.pane_a.camera.camera.cull_mask & reticle.layers, 0, "Wren's pane")
	assert_eq(viewport_manager.pane_b.camera.camera.cull_mask & reticle.layers, 0, "not Sable's")


func test_sign_prompt_and_chest() -> void:
	watch_signals(Events)
	_put(wren, Vector3(3.5, 0.05, 12.2), Vector3(3.5, 0, 11))
	await wait_physics_frames(3)
	assert_eq(wren.sensor.focus.prompt, "Read")
	await _tap(&"context_action")
	assert_signal_emitted(Events, "toast_requested")
	assert_ne(_state(wren), &"Roll", "using something doesn't roll")
	_strike(wren, dummy, 6)
	await wait_seconds(0.6)
	_put(wren, Vector3(-13, 0.05, 10.2), Vector3(-13, 0, 9))
	await wait_physics_frames(3)
	assert_eq(wren.sensor.focus.prompt, "Open")
	await _tap(&"context_action")
	await wait_physics_frames(3)
	assert_eq(wren.health.current, 12, "the chest heals")
	assert_null(wren.sensor.focus, "opens only once")
