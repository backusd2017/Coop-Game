extends "res://tests/integration/phase2_test_base.gd"
## The AI partner, command wheel, going down and room resets.


func test_navmesh_is_baked() -> void:
	assert_gt(SceneManager.current_zone.navigation.navigation_mesh.get_polygon_count(), 0)


func test_partner_walks_around_a_pillar() -> void:
	sparring.kill()  # or Sable stops to fight it
	_put(wren, Vector3(9, 0.05, 7), Vector3(9, 0, 20))
	sable.teleport(Transform3D(Basis.IDENTITY, Vector3(9, 0.05, -1.5)))
	assert_true(await _until(func() -> bool:
		return sable.global_position.distance_to(wren.global_position) < 4.5, 300))


func test_partner_joins_a_fight() -> void:
	_put(wren, Vector3(0, 0.05, 1), dummy.global_position)
	sable.teleport(Transform3D(Basis.IDENTITY, Vector3(2, 0.05, 2)))
	_hold(&"lock_on")
	var before: int = dummy.health.current
	assert_true(await _until(func() -> bool: return dummy.health.current < before, 480),
			"Sable attacks what Wren locks onto")
	_release(&"lock_on")


func test_partner_holds_its_own_against_a_moving_enemy() -> void:
	_put(wren, Vector3(9, 0.05, 0), sparring.global_position)
	sable.teleport(Transform3D(Basis.IDENTITY, Vector3(7, 0.05, -4)))
	var before: int = sparring.health.current
	await wait_seconds(5.0)
	assert_lt(sparring.health.current, before - 5, "Sable lands hits")
	assert_false(sable.is_downed())


func test_partner_ignores_enemies_that_are_not_fighting() -> void:
	_put(wren, Vector3(0, 0.05, 2), dummy.global_position)
	await wait_seconds(1.0)
	assert_eq(sable.companion_brain.activity, CompanionPlanner.Activity.FOLLOW)


func test_command_wheel_orders_hold_here() -> void:
	_put(wren, Vector3(13, 0.05, 9), Vector3(13, 0, 0))
	_hold(&"companion_command")
	await wait_seconds(0.4)
	var commands: CompanionCommandInput = Session.controllers[0].commands
	assert_true(commands.is_open)
	assert_almost_eq(Engine.time_scale, 0.3, 0.001, "slow motion")
	_hold(&"camera_left")
	_hold(&"camera_down")
	await wait_physics_frames(4)
	assert_eq(CompanionCommandInput.COMMANDS[commands.selection], &"hold")
	_release(&"companion_command")
	await wait_physics_frames(3)
	assert_eq(Engine.time_scale, 1.0)
	assert_eq(sable.companion_brain.mode, CompanionBrain.Mode.HOLD)
	_put(wren, Vector3(0, 0.05, 14), Vector3(0, 0, 0))
	assert_true(await _until(func() -> bool:
		return Vector2(sable.global_position.x - 13.0, sable.global_position.z - 9.0).length() < 0.6, 420),
			"Sable walks to the plate and stays")


func test_pausing_closes_the_wheel() -> void:
	_hold(&"companion_command")
	await wait_seconds(0.4)
	get_tree().paused = true
	assert_false(Session.controllers[0].commands.is_open)
	assert_eq(Engine.time_scale, 1.0)
	get_tree().paused = false


func test_swapping_off_a_plate_leaves_that_hero_holding() -> void:
	_put(wren, Vector3(13, 0.05, 9), Vector3(13, 0, 0))
	await wait_physics_frames(3)
	assert_true(Session.request_swap(0))
	assert_eq(wren.companion_brain.mode, CompanionBrain.Mode.HOLD)


func test_partner_revives_you() -> void:
	_put(wren, Vector3(0, 0.05, 12), Vector3(0, 0, 0))
	sable.teleport(Transform3D(Basis.IDENTITY, Vector3(3, 0.05, 14)))
	_strike(wren, dummy, 99)
	assert_true(wren.is_downed())
	assert_true(await _until(func() -> bool: return not wren.is_downed(), 360), "Sable helps")
	assert_eq(wren.health.current, 4, "back with one heart")
	assert_eq(Session.get_controlled(0), wren, "you keep your hero")


func test_reviving_wins_over_a_sign_next_to_you() -> void:
	_put(wren, Vector3(3.5, 0.05, 12.2), Vector3(3.5, 0, 0))
	sable.teleport(Transform3D(Basis.IDENTITY, Vector3(3.2, 0.05, 14)))
	_strike(wren, dummy, 99)
	assert_true(await _until(func() -> bool: return not wren.is_downed(), 230))
	assert_eq(Session.get_controlled(0), wren)


func test_control_swaps_if_the_partner_cannot_reach_you() -> void:
	sable.companion_brain.set_leader(null)  # Sable can't help
	_strike(wren, dummy, 99)
	assert_true(await _until(func() -> bool: return Session.get_controlled(0) == sable, 300))
	assert_false(Session.request_swap(0), "can't swap onto a downed hero")
	# Now the player revives Wren by holding the context button.
	sable.teleport(Transform3D(Basis.IDENTITY, wren.global_position + Vector3(0, 0.05, 1)))
	await wait_physics_frames(3)
	_hold(&"context_action")
	assert_true(await _until(func() -> bool: return not wren.is_downed(), 130))


func test_both_down_resets_the_room() -> void:
	dummy.health.current = 3
	var old_zone: Zone = SceneManager.current_zone
	_put(wren, Vector3(5, 0.05, 0), Vector3(0, 0, 0))
	_strike(wren, dummy, 99)
	_strike(sable, dummy, 99)
	assert_true(await _until(func() -> bool: return not wren.is_downed(), 180))
	await wait_physics_frames(5)
	assert_ne(SceneManager.current_zone, old_zone)
	assert_eq(wren.health.current, 12)
	assert_eq(sable.health.current, 12)
	assert_lt(wren.global_position.distance_to(Vector3(0, 0, 14)), 2.0, "back at the start")
	assert_false(Session.transition_locked)


func test_coop_ping_is_visible_to_both() -> void:
	Session.join(0)
	await wait_physics_frames(3)
	Session.ping(0)
	var pings: Array[Node] = wren.get_parent().find_children("*", "PingMarker", false, false)
	assert_eq(pings.size(), 1)
	for pane: PlayerPane in [viewport_manager.pane_a, viewport_manager.pane_b]:
		assert_ne(pane.camera.camera.cull_mask & (pings[0] as PingMarker).layers, 0)
