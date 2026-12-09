extends GutTest
## Layers: camera cull-mask composition (ARCHITECTURE §15.3).


func test_default_view_sees_storybook_and_veilable_but_not_unseen() -> void:
	var mask: int = Layers.camera_cull_mask(&"wren", false, 0, false)
	assert_true(mask & Layers.RENDER_STORYBOOK != 0)
	assert_true(mask & Layers.RENDER_STORYBOOK_VEILABLE != 0)
	assert_eq(mask & Layers.RENDER_UNSEEN, 0)
	assert_eq(mask & Layers.RENDER_DREAD_REVEAL, 0)


func test_veil_sight_swaps_veilable_for_unseen() -> void:
	var mask: int = Layers.camera_cull_mask(&"sable", true, 0, false)
	assert_true(mask & Layers.RENDER_UNSEEN != 0)
	assert_eq(mask & Layers.RENDER_STORYBOOK_VEILABLE, 0)


func test_private_layers_are_per_character() -> void:
	var wren: int = Layers.camera_cull_mask(&"wren", false, 0, false)
	var sable: int = Layers.camera_cull_mask(&"sable", false, 0, false)
	assert_true(wren & Layers.RENDER_PRIVATE_A != 0)
	assert_eq(wren & Layers.RENDER_PRIVATE_B, 0)
	assert_true(sable & Layers.RENDER_PRIVATE_B != 0)
	assert_eq(sable & Layers.RENDER_PRIVATE_A, 0)


func test_dread_reveal_from_tier_two() -> void:
	assert_eq(Layers.camera_cull_mask(&"wren", false, 1, false) & Layers.RENDER_DREAD_REVEAL, 0)
	assert_true(Layers.camera_cull_mask(&"wren", false, 2, false) & Layers.RENDER_DREAD_REVEAL != 0)


func test_physics_layers_are_distinct_bits() -> void:
	var bits: Array[int] = [
		Layers.PHYS_TERRAIN, Layers.PHYS_PROPS_DYNAMIC, Layers.PHYS_PROTAGONIST, Layers.PHYS_ENEMY,
		Layers.PHYS_NPC, Layers.PHYS_HITBOX, Layers.PHYS_HURTBOX, Layers.PHYS_INTERACTABLE,
		Layers.PHYS_LOCK_ON, Layers.PHYS_VEIL_SOLID, Layers.PHYS_SPELL, Layers.PHYS_TRIGGER,
		Layers.PHYS_PROJECTILE, Layers.PHYS_CAMERA_BLOCKER, Layers.PHYS_AI_BARRIER,
	]
	var combined: int = 0
	for bit: int in bits:
		assert_eq(combined & bit, 0, "layer bit %d reused" % bit)
		combined |= bit


func test_protagonists_never_collide_with_each_other() -> void:
	assert_eq(Layers.MASK_PROTAGONIST_BODY & Layers.PHYS_PROTAGONIST, 0)
