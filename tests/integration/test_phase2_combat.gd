extends "res://tests/integration/phase2_test_base.gd"
## Swings, spins, shield, parry and dodges against a real training dummy.


func before_each() -> void:
	await super()
	_bench_sable()
	_put(wren, Vector3(0, 0.05, -5.4), dummy.global_position)
	await wait_physics_frames(3)


func test_three_hit_combo() -> void:
	var before: int = dummy.health.current
	for i: int in 3:
		await _tap(&"attack")
		await wait_physics_frames(16)
	await wait_physics_frames(30)
	assert_eq(before - dummy.health.current, 8, "2 + 2 + 4 damage")
	assert_eq(_state(wren), &"Idle")


func test_one_tap_is_one_swing() -> void:
	var before: int = dummy.health.current
	await _tap(&"attack")
	await wait_physics_frames(45)
	assert_eq(before - dummy.health.current, 2)


func test_charge_spin_and_full_spin() -> void:
	_put(wren, Vector3(0, 0.05, 6), Vector3(0, 0, 0))
	for full: bool in [false, true]:
		_hold(&"attack")
		await wait_seconds(1.6 if full else 0.9)
		assert_eq(_state(wren), &"Charge")
		# Turn up next to the dummy, back turned: a spin hits all around.
		var before: int = dummy.health.current
		wren.teleport(Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.05, -5.3)))
		_release(&"attack")
		await wait_seconds(0.7)
		assert_eq(before - dummy.health.current, 6 if full else 4)
		wren.teleport(Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 6)))
		await wait_seconds(0.4)


func test_dummy_swing_hurts_and_knocks_back() -> void:
	var start_z: float = wren.global_position.z
	assert_true(await _until(_hero_state(wren, &"Hurt"), 240), "the dummy attacks")
	assert_eq(wren.health.current, 10, "half a heart")
	await wait_physics_frames(25)
	assert_gt(wren.global_position.z, start_z + 0.3, "pushed away")


func test_shield_blocks_the_front_only() -> void:
	_put(wren, Vector3(0, 0.05, 5), Vector3(0, 0, 0))
	_hold(&"shield")
	await wait_seconds(0.4)
	assert_eq(_state(wren), &"Shield")
	assert_eq(_strike(wren, dummy, 2), DamageInfo.Result.BLOCKED)
	assert_eq(wren.health.current, 12)
	assert_eq(_strike(wren, sable, 2), DamageInfo.Result.HIT, "from behind")
	assert_eq(wren.health.current, 10)


func test_parry_staggers_the_dummy() -> void:
	assert_true(await _until(_enemy_state(dummy, &"Attack"), 240))
	_hold(&"shield")
	assert_true(await _until(_enemy_state(dummy, &"Stagger"), 20), "parried")
	assert_eq(wren.health.current, 12)


func test_dodges_avoid_a_swing_with_iframes() -> void:
	for dodge: StringName in [&"SideHop", &"Backflip"]:
		_put(wren, Vector3(0, 0.05, -5.4), dummy.global_position)
		_hold(&"lock_on")
		await wait_physics_frames(3)
		assert_eq(wren.lock_on.target, dummy.lock_on_target)
		# React to the glow, just before the swing: i-frames only start 0.05 s into a dodge.
		assert_true(await _until(func() -> bool:
			return (dummy.state_machine.current_name() == &"Telegraph"
					and dummy.state_machine.current.time_in_state > dummy.data.telegraph_s - 0.05), 300))
		var direction: StringName = &"move_left" if dodge == &"SideHop" else &"move_back"
		_hold(direction)
		_hold(&"context_action")
		assert_true(await _until(_hero_state(wren, dodge), 4), "%s starts" % dodge)
		await wait_physics_frames(30)
		_release(direction)
		_release(&"context_action")
		_release(&"lock_on")
		assert_eq(wren.health.current, 12, "%s takes no damage" % dodge)


func test_defeated_dummy_comes_back() -> void:
	dummy.kill()
	await wait_physics_frames(2)
	assert_false(dummy.lock_on_target.enabled)
	assert_true(await _until(_enemy_state(dummy, &"Idle"), 420))
	assert_eq(dummy.health.current, dummy.health.max_health)
	assert_true(dummy.lock_on_target.enabled)
