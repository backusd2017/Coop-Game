extends "res://tests/integration/phase3_test_base.gd"
## The three synergies, cast by hand and with the AI partner.


func _before_the_gap() -> void:
	_put(wren, Vector3(8, 0.05, 1.5), Vector3(8, 0, -10))
	_put(sable, Vector3(9.5, 0.05, 2.0), Vector3(8, 0, -10))
	Session.controllers[0].camera.snap_behind()


func test_anchor_and_rift_make_a_bridge_you_can_walk_on() -> void:
	_puppets()
	_before_the_gap()
	watch_signals(Events)
	assert_false(_floor_at(Vector3(8, 0, -5.5)), "a gap to begin with")
	await _cast(wren, &"light_anchor", Vector3(8, 0, -1))
	await _cast(sable, &"rift_well", Vector3(8, 0, -10))
	await wait_physics_frames(3)
	assert_not_null(_bridge())
	assert_signal_emitted(Events, "synergy_triggered")
	assert_true(_floor_at(Vector3(8, 0, -5.5)))
	assert_false(sable.veil_vision.has_sight, "the rift was used up")
	Session.controllers[0].set_physics_process(true)
	_hold(&"move_forward")
	await _until(func() -> bool: return wren.global_position.z < -10.5, 240)
	_release(&"move_forward")
	assert_lt(wren.global_position.z, -10.0, "walked across")
	assert_gt(wren.global_position.y, -0.2)


func test_ward_and_flame_break_the_barrier_and_calm_heroes() -> void:
	_puppets()
	var barrier: Node = _find(&"void_barriers")
	_put(wren, Vector3(12, 0.05, 6), Vector3(16, 0, 6))
	_put(sable, Vector3(6, 0.05, 6), Vector3(12, 0, 6))
	wren.dread.add(20.0)
	await _cast(wren, &"kinetic_ward", Vector3.ZERO)
	await _cast(sable, &"spectral_flame", Vector3(12, 1, 6))
	await _until(_gone(barrier), 90)
	assert_false(is_instance_valid(barrier), "the nova shattered it")
	assert_almost_eq(wren.dread.value, 5.0, 0.5, "15 Dread washed away")


func test_tether_and_gravity_hurl_the_target() -> void:
	_puppets()
	var start: Vector3 = sparring.global_position
	var health: int = sparring.health.current
	_put(wren, start + Vector3(-7, 0.05, 0), start)
	_put(sable, start + Vector3(-7, 0.05, 3), start)
	var beam: TetherBeam = await _cast(wren, &"tether_beam", start) as TetherBeam
	assert_eq(beam.target, sparring)
	wren.intent.aim_point = start + Vector3(-2, 0, -9)
	await _cast(sable, &"gravity_pull", start)
	await wait_seconds(1.0)
	assert_gt(sparring.global_position.distance_to(start), 4.0, "thrown toward Wren's aim")
	assert_lte(sparring.health.current, health - 6)
	assert_false(sparring.is_flung)


func test_partner_finishes_a_spell_you_have_out() -> void:
	_before_the_gap()
	await wait_physics_frames(5)
	Session.controllers[0].set_physics_process(false)
	await _cast(wren, &"light_anchor", Vector3(8, 0, -1))
	wren.intent.aim_point = Vector3(8, 0, -10.5)
	Session.companion_command(0)
	assert_true(await _until(func() -> bool: return _bridge() != null, 240), "Sable added the rift")


func test_partner_goes_first_when_nothing_is_out() -> void:
	_before_the_gap()
	await wait_physics_frames(5)
	Session.controllers[0].set_physics_process(false)
	_select(wren, &"light_anchor")
	wren.intent.aim_point = Vector3(8, 0, -10.5)
	Session.companion_command(0)
	assert_true(await _until(
			func() -> bool: return _last_cast != null and _last_cast.caster == sable, 240))
	assert_eq(_last_cast.spell.id, &"rift_well")
	await _cast(wren, &"light_anchor", Vector3(8, 0, -1))
	await wait_physics_frames(3)
	assert_not_null(_bridge())


func test_partner_waits_for_your_ward_then_fires() -> void:
	_put(wren, Vector3(12, 0.05, 6), Vector3(16, 0, 6))
	_put(sable, Vector3(8, 0.05, 6), Vector3(16, 0, 6))
	await wait_physics_frames(5)
	Session.controllers[0].set_physics_process(false)
	var barrier: Node = _find(&"void_barriers")
	_select(wren, &"kinetic_ward")
	Session.companion_command(0)
	assert_eq(sable.companion_brain.mode_label(), "Ready to combine spells")
	await wait_seconds(0.5)
	assert_null(_last_cast, "a flame on its own would be wasted")
	await _cast(wren, &"kinetic_ward", Vector3.ZERO)
	assert_true(await _until(_gone(barrier), 240))


func test_ai_wren_wards_where_you_look() -> void:
	Session.request_swap(0)
	_put(sable, Vector3(6, 0.05, 6), Vector3(16, 0, 6))
	_put(wren, Vector3(4.5, 0.05, 7), Vector3(16, 0, 6))
	await wait_physics_frames(5)
	Session.controllers[0].set_physics_process(false)
	var barrier: Node = _find(&"void_barriers")
	_select(sable, &"spectral_flame")
	sable.intent.aim_point = Vector3(15.8, 1, 6)
	Session.companion_command(0)
	assert_true(await _until(
			func() -> bool: return _last_cast != null and _last_cast.caster == wren, 300))
	var ward: SpellEntity = _last_cast
	assert_eq(ward.spell.id, &"kinetic_ward")
	await _cast(sable, &"spectral_flame", ward.focus_point())
	assert_true(await _until(_gone(barrier), 120))


func test_partner_goes_back_to_following_after_giving_up() -> void:
	await wait_physics_frames(5)
	_select(wren, &"kinetic_ward")
	Session.companion_command(0)
	await wait_seconds(6.3)
	assert_eq(sable.companion_brain.mode_label(), "Following")
