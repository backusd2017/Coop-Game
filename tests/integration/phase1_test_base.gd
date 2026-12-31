extends GutTest
## Shared setup for the Phase 1 integration tests: boots the real main.tscn (with the Phase 1
## test room) and drives it through simulated input.

const MAIN_SCENE: PackedScene = preload("res://main/main.tscn")

var main: Node
## Zone to boot; Phase 2 tests override it.
var zone_path: String = "res://tests/scenes/test_room_phase1.tscn"
var wren: Protagonist
var sable: Protagonist
var viewport_manager: ViewportManager


func before_each() -> void:
	main = MAIN_SCENE.instantiate()
	main.set(&"default_zone", zone_path)
	add_child_autofree(main)
	viewport_manager = main.get_node(^"%ViewportManager") as ViewportManager
	wren = Session.party[0]
	sable = Session.party[1]
	await wait_physics_frames(10)


func after_each() -> void:
	for action: StringName in PlayerActionMap.SLOT_ACTIONS:
		for slot: int in InputManager.MAX_SLOTS:
			var slot_action: StringName = InputManager.action_name(slot, action)
			if InputMap.has_action(slot_action):
				Input.action_release(slot_action)
	Settings.set_value(&"split_orientation", Settings.SplitOrientation.SIDE_BY_SIDE)


func _hold(action: StringName, slot: int = 0) -> void:
	Input.action_press(InputManager.action_name(slot, action))


func _release(action: StringName, slot: int = 0) -> void:
	Input.action_release(InputManager.action_name(slot, action))


func _tap(action: StringName, slot: int = 0) -> void:
	_hold(action, slot)
	await wait_physics_frames(2)
	_release(action, slot)


## Places [param hero] facing +X with slot 0's camera directly behind it.
func _place_facing_east(hero: Protagonist, position: Vector3) -> void:
	hero.teleport(Transform3D(Basis(Vector3.UP, -PI / 2.0), position))
	Session.controllers[0].camera.snap_behind()


## Runs Wren east from [param start_x] on the 2 m platforms for up to 2 s, tapping jump on passing
## [param jump_x] (never if INF) and stopping at [param stop_x]. Returns whether Wren ever jumped.
func _run_east(start_x: float, jump_x: float, stop_x: float) -> bool:
	_place_facing_east(wren, Vector3(start_x, 2.05, -12.0))
	await wait_physics_frames(3)
	_hold(&"move_forward")
	var jumped: bool = false
	var ticks: int = 0
	while ticks < 120 and wren.global_position.x < stop_x:
		if wren.global_position.x >= jump_x:
			_hold(&"jump")
		await wait_physics_frames(1)
		ticks += 1
		jumped = jumped or wren.state_machine.current_name() == &"Jump"
	_release(&"jump")
	_release(&"move_forward")
	await wait_seconds(0.5)
	return jumped


## Runs [param hero] (slot 0) toward −Z from [param start] for [param seconds]; returns its end position.
func _run_north(start: Vector3, seconds: float) -> Vector3:
	wren.teleport(Transform3D(Basis.IDENTITY, start))
	Session.controllers[0].camera.snap_behind()
	await wait_physics_frames(3)
	_hold(&"move_forward")
	await wait_seconds(seconds)
	_release(&"move_forward")
	await wait_physics_frames(10)
	return wren.global_position


## Stands [param hero] at [param at] facing [param toward], with slot 0's camera behind Wren.
func _put(hero: Protagonist, at: Vector3, toward: Vector3) -> void:
	hero.teleport(Transform3D(Basis.IDENTITY, at))
	hero.face_instantly(toward - at)
	hero.reset_physics_interpolation()
	Session.controllers[0].camera.snap_behind()


func _state(hero: Protagonist) -> StringName:
	return hero.state_machine.current_name()


## Waits until [param condition] is true; returns false after [param ticks].
func _until(condition: Callable, ticks: int) -> bool:
	for i: int in ticks:
		if condition.call():
			return true
		await wait_physics_frames(1)
	return condition.call()


func _hero_state(hero: Protagonist, state: StringName) -> Callable:
	return func() -> bool: return hero.state_machine.current_name() == state


## Hits [param hero] from [param attacker]'s position, bypassing the attacker's own swing.
func _strike(hero: Protagonist, attacker: Node3D, amount: int) -> DamageInfo.Result:
	var info: DamageInfo = DamageInfo.new()
	info.amount = amount
	info.source = attacker
	info.faction = DamageInfo.Faction.ENEMY
	info.hit_id = -randi_range(1, 1 << 30)
	return hero.hurtbox.take_hit(info)
