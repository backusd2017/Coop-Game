extends "res://tests/integration/phase3_test_base.gd"
## The six spells: costs, effects and power.


func test_light_anchor_costs_lumen_and_has_a_cooldown() -> void:
	_puppets()
	_put(wren, Vector3(0, 0.05, 10), Vector3(0, 0, 0))
	var anchor: SpellEntity = await _cast(wren, &"light_anchor", Vector3(0, 0, 5))
	assert_not_null(anchor)
	assert_almost_eq(anchor.global_position, Vector3(0, 0, 5), Vector3.ONE * 0.1)
	assert_almost_eq(wren.lumen.value, 80.0, 0.5)
	assert_null(await _cast(wren, &"light_anchor", Vector3(0, 0, 5)), "still cooling down")
	assert_gte(wren.lumen.value, 79.9, "and not charged for it")


func test_ground_spells_stop_at_their_range_and_never_land_in_a_hole() -> void:
	_puppets()
	_put(wren, Vector3(8, 0.05, 8), Vector3(8, 0, 0))
	wren.intent.aim_point = Vector3(8, 0, -20)
	var landing: Vector3 = wren.spells.ground_point(_select(wren, &"light_anchor"))
	assert_true(_floor_at(landing), "pulled back from the gap")
	assert_lte(landing.distance_to(wren.global_position), 12.1)


func test_no_lumen_means_no_spell() -> void:
	_puppets()
	wren.lumen.spend(95.0)
	watch_signals(wren.spells)
	assert_null(await _cast(wren, &"light_anchor", Vector3(0, 0, 5)))
	assert_signal_emitted(wren.spells, "cast_failed")


func test_rift_well_raises_dread_and_grants_sight_while_open() -> void:
	_puppets()
	_put(sable, Vector3(0, 0.05, 10), Vector3(0, 0, 0))
	var rift: SpellEntity = await _cast(sable, &"rift_well", Vector3(0, 0, 5))
	assert_almost_eq(sable.dread.value, 12.0, 0.1)
	assert_true(sable.veil_vision.has_sight)
	assert_false(wren.veil_vision.has_sight, "only Sable's eyes change")
	rift.expire()
	assert_false(sable.veil_vision.has_sight)


func test_spectral_flame_burns_and_grows_with_dread() -> void:
	_puppets()
	_put(sable, Vector3(8, 0.05, 15), dummy.global_position)
	var full: int = dummy.health.current
	await _cast(sable, &"spectral_flame", dummy.global_position + Vector3.UP)
	await _until(func() -> bool: return dummy.health.current < full, 60)
	assert_eq(full - dummy.health.current, 3)
	assert_true(dummy.status.is_burning())
	await wait_seconds(3.5)
	assert_eq(full - dummy.health.current, 6, "three ticks of burning")
	sable.dread.add(80.0)
	var before: int = dummy.health.current
	await _cast(sable, &"spectral_flame", dummy.global_position + Vector3.UP)
	await _until(func() -> bool: return dummy.health.current < before, 60)
	assert_eq(before - dummy.health.current, 5, "x1.5 when unraveling")


func test_kinetic_ward_shoves_enemies() -> void:
	_puppets()
	_put(wren, sparring.global_position + Vector3(-1.5, 0.05, 0), sparring.global_position)
	var before: float = sparring.distance_to(wren.global_position)
	await _cast(wren, &"kinetic_ward", Vector3.ZERO)
	await wait_seconds(0.4)
	assert_gt(sparring.distance_to(wren.global_position), before + 1.0)


func test_tether_reels_in_a_crate_until_released() -> void:
	_puppets()
	_put(wren, Vector3(2, 0.05, 12), crate.global_position)
	var beam: TetherBeam = await _cast(wren, &"tether_beam", crate.global_position) as TetherBeam
	assert_eq(beam.target, crate)
	await wait_seconds(1.0)
	assert_lt(crate.global_position.distance_to(wren.global_position), 6.0, "the crate came closer")
	assert_lt(wren.lumen.value, 87.0, "holding it costs Lumen")
	wren.intent.set_held(&"cast_spell", false)
	await wait_physics_frames(3)
	assert_false(is_instance_valid(beam))
	assert_eq(_state(wren), &"Idle")


func test_gravity_pull_drags_enemies_in() -> void:
	_puppets()
	var center: Vector3 = sparring.global_position + Vector3(-3.5, 0, 0)
	_put(sable, center + Vector3(-7, 0.05, 0), center)
	await _cast(sable, &"gravity_pull", center)
	await wait_seconds(0.8)
	assert_lt(sparring.distance_to(center), 1.6)


func test_casting_and_choosing_spells_with_real_buttons() -> void:
	_put(wren, Vector3(0, 0.05, 10), Vector3(0, 0, 0))
	await wait_physics_frames(5)
	await _tap(&"cast_spell")
	assert_true(await _until(func() -> bool: return _last_cast != null, 40))
	assert_eq(_last_cast.spell.id, &"light_anchor")
	assert_lt(_last_cast.global_position.z, 9.0, "placed ahead, where the camera looks")
	await _tap(&"spell_next")
	assert_eq(wren.spells.current().id, &"kinetic_ward")
	await _tap(&"spell_prev")
	await wait_physics_frames(2)
	await _tap(&"spell_prev")
	assert_eq(wren.spells.current().id, &"tether_beam", "wraps around")
	await _tap(&"spell_1")
	assert_eq(wren.spells.current().id, &"light_anchor")
