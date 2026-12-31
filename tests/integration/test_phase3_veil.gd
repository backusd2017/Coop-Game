extends "res://tests/integration/phase3_test_base.gd"
## The Veil: sight, hidden platforms, plates, and nothing leaking to the wrong pane.


func _platform(index: int) -> VeilObject:
	return SceneManager.current_zone.get_node("Unseen/Platform%d/VeilObject" % index) as VeilObject


func _camera(slot: int) -> Camera3D:
	return Session.controllers[slot].camera.camera


func test_lantern_shows_the_unseen_to_its_own_pane_only() -> void:
	Session.join(3)
	_put(wren, Vector3(-7, 0.05, 1.5), Vector3(-7, 0, -10))
	await wait_physics_frames(5)
	await _tap(&"use_item")
	await wait_process_frames(3)
	assert_eq(_state(wren), &"Lantern")
	assert_ne(_camera(0).cull_mask & Layers.RENDER_UNSEEN, 0)
	assert_eq(_camera(0).cull_mask & Layers.RENDER_STORYBOOK_VEILABLE, 0, "painted walls vanish")
	assert_eq(_camera(1).cull_mask & Layers.RENDER_UNSEEN, 0, "Player 2 sees nothing new")
	var lumen: float = wren.lumen.value
	await wait_seconds(1.0)
	assert_between(lumen - wren.lumen.value, 3.0, 5.0)
	await _tap(&"use_item")
	await wait_physics_frames(2)
	assert_false(wren.veil_vision.has_sight)


func test_beam_steadies_a_platform_until_it_looks_away() -> void:
	_puppets()
	_put(wren, Vector3(-7, 0.05, 0.5), Vector3(-7, 0, -10))
	assert_false(_floor_at(Vector3(-7, 0, -3.2)))
	wren.intent.aim_point = Vector3(-7, 0, -5.5)
	wren.intent.press(&"use_item")
	await wait_physics_frames(6)
	assert_true(_platform(1).is_solid())
	assert_true(_floor_at(Vector3(-7, 0, -3.2)))
	assert_true(_platform(1).shimmer.is_visible_in_tree(), "a hint for everyone else")
	wren.intent.aim_point = Vector3(3, 0, 0.5)
	await wait_seconds(0.5)
	assert_eq(_platform(1).state, VeilObject.Realm.FADING, "a moment's warning")
	await wait_seconds(1.0)
	assert_eq(_platform(1).state, VeilObject.Realm.HIDDEN)
	assert_false(_floor_at(Vector3(-7, 0, -3.2)))


func test_light_anchor_steadies_platforms_near_it() -> void:
	_puppets()
	_put(wren, Vector3(-7, 0.05, 3), Vector3(-7, 0, -10))
	await _cast(wren, &"light_anchor", Vector3(-7, 0, -1.5))
	await wait_physics_frames(3)
	assert_true(_platform(1).is_solid())
	assert_false(_platform(3).is_solid(), "too far away")


func test_partner_on_the_plate_lets_you_cross() -> void:
	_put(sable, Vector3(-11, 0.05, 0.5), Vector3(-11, 0, -10))
	sable.companion_brain.hold()
	_put(wren, Vector3(-7, 0.05, 0.5), Vector3(-7, 0, -10))
	await wait_physics_frames(5)
	assert_true(_platform(2).is_solid())
	_hold(&"move_forward")
	await _until(func() -> bool: return wren.global_position.z < -10.5, 240)
	_release(&"move_forward")
	assert_lt(wren.global_position.z, -10.0)
	assert_gt(wren.global_position.y, -0.2)
	assert_lt(sable.global_position.distance_to(Vector3(-11, 0, 0.5)), 1.0, "Sable stayed put")


func test_lantern_stays_up_when_you_swap_away() -> void:
	_put(wren, Vector3(-7, 0.05, 0.5), Vector3(-7, 0, -10))
	await wait_physics_frames(5)
	await _tap(&"use_item")
	await wait_physics_frames(10)
	Session.request_swap(0)
	await wait_seconds(1.0)
	assert_eq(_state(wren), &"Lantern")
	assert_eq(wren.companion_brain.mode, CompanionBrain.Mode.HOLD)
	assert_eq(_camera(0).cull_mask & Layers.RENDER_UNSEEN, 0, "Sable must trust the shimmer")


func test_falling_in_brings_you_back() -> void:
	_puppets()
	_put(wren, Vector3(0, 0.5, -5.5), Vector3(0, 0, -10))
	await wait_seconds(1.6)
	assert_gt(wren.global_position.y, -0.5)


## Hidden things must not cast shadows or bounce light, or they would show up in every pane.
func test_no_room_leaks_hidden_geometry() -> void:
	for file: String in DirAccess.get_files_at("res://tests/scenes/"):
		if not file.ends_with(".tscn"):
			continue
		var zone: Zone = SceneManager.load_zone_immediate("res://tests/scenes/" + file, &"start")
		await wait_physics_frames(2)
		for node: Node in zone.find_children("*", "GeometryInstance3D", true, false):
			var mesh: GeometryInstance3D = node as GeometryInstance3D
			if (mesh.layers & ~Layers.RENDER_STORYBOOK) != 0:
				assert_eq(mesh.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, str(mesh.get_path()))
				assert_eq(mesh.gi_mode, GeometryInstance3D.GI_MODE_DISABLED, str(mesh.get_path()))
