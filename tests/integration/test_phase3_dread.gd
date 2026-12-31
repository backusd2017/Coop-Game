extends "res://tests/integration/phase3_test_base.gd"
## Dread: sources, screen effects, hallucinations and the lantern.


func test_corruption_raises_dread_and_reveals_things() -> void:
	_puppets()
	_put(wren, Vector3(-13, 0.05, 14), Vector3(-13, 0, 0))
	var camera: Camera3D = Session.controllers[0].camera.camera
	assert_eq(camera.cull_mask & Layers.RENDER_DREAD_REVEAL, 0)
	await wait_seconds(1.0)
	assert_between(wren.dread.value, 6.0, 9.5)
	assert_eq(sable.dread.value, 0.0)
	wren.dread.add(50.0)
	await wait_process_frames(3)
	assert_ne(camera.cull_mask & Layers.RENDER_DREAD_REVEAL, 0, "Haunted eyes see more")


func test_screen_effects_follow_the_hero_in_the_pane() -> void:
	var container: SubViewportContainer = viewport_manager.pane_a.container
	await wait_process_frames(3)
	assert_null(container.material, "nothing to draw while calm")
	wren.dread.add(60.0)
	await wait_seconds(0.6)
	var material: ShaderMaterial = container.material as ShaderMaterial
	assert_almost_eq(material.get_shader_parameter(&"dread") as float, 0.6, 0.02)
	Session.request_swap(0)
	await wait_seconds(0.7)
	assert_null(container.material, "Sable is calm")


func test_hallucinations_come_only_for_the_unraveling() -> void:
	_puppets()
	wren.dread.add(80.0)
	assert_true(await _until(func() -> bool: return _find(&"hostile_projectiles") != null, 150))
	var hallucination: Hallucination = _find(&"hostile_projectiles") as Hallucination
	assert_eq(hallucination.victim, wren)
	for node: Node in hallucination.find_children("*", "MeshInstance3D", true, false):
		assert_eq((node as MeshInstance3D).layers, Layers.RENDER_PRIVATE_A, "invisible to Sable's player")
	var health: int = wren.health.current
	assert_true(await _until(func() -> bool: return wren.health.current < health, 240), "it bites")
	assert_gt(wren.dread.value, 83.0)


func test_hallucinations_vanish_once_you_calm_down() -> void:
	_puppets()
	wren.dread.add(80.0)
	await _until(func() -> bool: return _find(&"hostile_projectiles") != null, 150)
	wren.dread.clear()
	await wait_physics_frames(3)
	assert_null(_find(&"hostile_projectiles"))


func test_kinetic_ward_stops_hallucinations() -> void:
	_puppets()
	wren.dread.add(80.0)
	await _until(func() -> bool: return _find(&"hostile_projectiles") != null, 150)
	var hallucination: Node = _find(&"hostile_projectiles")
	var health: int = wren.health.current
	await _cast(wren, &"kinetic_ward", Vector3.ZERO)
	await _until(_gone(hallucination), 200)
	assert_false(is_instance_valid(hallucination))
	assert_eq(wren.health.current, health)


func test_full_dread_hurts_until_reduced() -> void:
	_puppets()
	sable.dread.add(100.0)
	sable.invulnerable = true  # leave hallucinations out of it
	var health: int = sable.health.current
	await wait_seconds(4.3)
	assert_eq(sable.health.current, health - 1)


func test_lantern_cleanses_refills_and_is_where_you_return() -> void:
	_put(wren, Vector3(-4, 0.05, 14.3), Vector3(-4, 0, 13))
	wren.dread.add(70.0)
	sable.dread.add(30.0)
	wren.lumen.spend(60.0)
	await wait_physics_frames(5)
	await _tap(&"context_action")
	await wait_seconds(1.8)
	assert_eq(wren.dread.value, 0.0)
	assert_eq(sable.dread.value, 0.0)
	assert_eq(wren.lumen.value, wren.lumen.maximum)
	_put(wren, Vector3(15, 0.05, 12), Vector3.ZERO)
	_put(sable, Vector3(16, 0.05, 12), Vector3.ZERO)
	sable.dread.add(40.0)
	_strike(sable, dummy, 99)
	_strike(wren, dummy, 99)
	assert_true(await _until(func() -> bool: return not wren.is_downed(), 180))
	assert_lt(wren.global_position.distance_to(Vector3(-4, 0, 14.6)), 1.0, "back at the lantern")
	assert_eq(sable.dread.value, 0.0)
