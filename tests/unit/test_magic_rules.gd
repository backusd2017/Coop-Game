extends GutTest
## Pure magic logic: synergy lookup, Dread tiers and fading, Lumen, Veil shapes, enemy effects.


func _tags(tag: StringName) -> Array[StringName]:
	return [tag]


func _dread() -> DreadComponent:
	var dread: DreadComponent = DreadComponent.new()
	dread.config = load("res://data/config/dread_config.tres") as DreadConfig
	return autofree(dread) as DreadComponent


func test_synergies_work_in_either_order() -> void:
	var pairs: Dictionary[StringName, Array] = {
		&"reality_bridge": [&"anchor", &"rift"], &"banishing_nova": [&"ward", &"flame"],
		&"comet_sling": [&"tether", &"gravity"]}
	for id: StringName in pairs:
		var a: Array[StringName] = _tags(pairs[id][0])
		var b: Array[StringName] = _tags(pairs[id][1])
		assert_eq(SynergyResolver.find(a, b).id, id)
		assert_eq(SynergyResolver.find(b, a).id, id)
	assert_null(SynergyResolver.find(_tags(&"anchor"), _tags(&"flame")))
	assert_null(SynergyResolver.find(_tags(&"ward"), _tags(&"ward")))


func test_every_spell_has_exactly_one_partner() -> void:
	var wren: CharacterData = load("res://data/characters/wren.tres") as CharacterData
	var sable: CharacterData = load("res://data/characters/sable.tres") as CharacterData
	assert_eq(wren.spells.size(), 3)
	for spell: SpellData in wren.spells:
		var partners: int = 0
		for other: SpellData in sable.spells:
			partners += 1 if SynergyResolver.find(spell.tags, other.tags) != null else 0
		assert_eq(partners, 1, spell.display_name)


func test_dread_tiers_and_power() -> void:
	var dread: DreadComponent = _dread()
	var expected: Dictionary[float, int] = {24.0: 0, 25.0: 1, 49.9: 1, 50.0: 2, 75.0: 3, 100.0: 3}
	for value: float in expected:
		assert_eq(dread.config.tier_for(value), expected[value], str(value))
	assert_eq(dread.power(), 1.0)
	dread.add(80.0)
	assert_eq(dread.power(), 1.5)


func test_dread_fades_only_to_the_floor_of_its_tier() -> void:
	var dread: DreadComponent = _dread()
	dread.add(53.0)
	dread.tick(4.9)
	assert_eq(dread.value, 53.0, "waits before fading")
	for i: int in 10:
		dread.tick(1.0)
	assert_eq(dread.value, 50.0, "stays Haunted")
	dread.reduce(15.0)
	assert_eq(dread.tier, 1, "cleansing crosses tiers")


func test_cleansing_and_unmoored_damage() -> void:
	var dread: DreadComponent = _dread()
	dread.add(500.0)
	assert_eq(dread.value, 100.0)
	assert_eq(dread.tick(3.9), 0)
	assert_eq(dread.tick(0.2), 1, "a quarter heart every 4 s")
	watch_signals(dread)
	dread.cleanse_over(1.5)
	dread.tick(1.0)
	assert_gt(dread.value, 0.0)
	dread.tick(0.6)
	assert_eq(dread.value, 0.0)
	assert_signal_emitted(dread, "cleansed")


func test_lumen_refills_after_a_pause_and_faster_by_a_light() -> void:
	var lumen: LumenComponent = autofree(LumenComponent.new()) as LumenComponent
	lumen.setup(100.0, 8.0)
	assert_true(lumen.spend(60.0))
	assert_false(lumen.spend(41.0))
	lumen.tick(0.5, false)
	assert_eq(lumen.value, 40.0)
	lumen.tick(1.0, false)
	assert_eq(lumen.value, 48.0)
	lumen.tick(1.0, true)
	assert_eq(lumen.value, 68.0)


func test_cull_masks() -> void:
	var plain: int = Layers.camera_cull_mask(&"wren", false, 1, false)
	assert_eq(plain, Layers.RENDER_STORYBOOK | Layers.RENDER_STORYBOOK_VEILABLE | Layers.RENDER_PRIVATE_A)
	var deep: int = Layers.camera_cull_mask(&"sable", true, 2, false)
	assert_eq(deep, (Layers.RENDER_STORYBOOK | Layers.RENDER_UNSEEN | Layers.RENDER_PRIVATE_B
			| Layers.RENDER_DREAD_REVEAL))


func test_sight_lasts_until_the_last_source_ends() -> void:
	var vision: VeilVision = autofree(VeilVision.new()) as VeilVision
	vision.set_source(&"lantern", true)
	vision.set_source(&"rift", true)
	vision.set_source(&"lantern", false)
	assert_true(vision.has_sight)
	vision.set_source(&"rift", false)
	assert_false(vision.has_sight)


func test_stabilizer_shapes() -> void:
	var beam: VeilStabilizer = add_child_autofree(VeilStabilizer.new()) as VeilStabilizer
	beam.shape = VeilStabilizer.Shape.CONE
	assert_true(beam.covers(Vector3(0, 0, -8), 1.0), "straight ahead")
	assert_false(beam.covers(Vector3(6, 0, -6), 1.0), "off to the side")
	assert_false(beam.covers(Vector3(0, 0, -14), 1.0), "too far")
	assert_false(beam.covers(Vector3(0, 0, 5), 1.0), "behind")
	beam.shape = VeilStabilizer.Shape.BOX
	beam.half_extents = Vector3(1, 0.1, 5)
	assert_true(beam.covers(Vector3(1.5, 0, 5.5), 1.0))
	assert_false(beam.covers(Vector3(3, 0, 0), 1.0))
	beam.active = false
	assert_false(beam.covers(Vector3.ZERO, 1.0))


func test_enemy_slow_and_burn_run_out() -> void:
	var status: EnemyStatus = EnemyStatus.new()
	status.slow(0.4, 0.5)
	status.burn(2)
	assert_eq(status.tick(0.4), 0)
	assert_eq(status.speed_mult, 0.4)
	assert_eq(status.tick(0.7), 1)
	assert_eq(status.speed_mult, 1.0)
	assert_eq(status.tick(1.1), 1)
	assert_eq(status.tick(5.0), 0)


func test_ordered_synergy_comes_after_reviving_only() -> void:
	var prime: CompanionPlanner.Activity = CompanionPlanner.Activity.PRIME_SYNERGY
	assert_eq(CompanionPlanner.choose(true, false, 5.0, false, true, prime), prime)
	assert_eq(CompanionPlanner.choose(true, true, 5.0, false, true, prime),
			CompanionPlanner.Activity.REVIVE_PARTNER)
