extends "res://tests/integration/phase1_test_base.gd"
## Shared setup for the Phase 2 tests: boots the combat arena.

var dummy: EnemyBase
var other_dummy: EnemyBase
var sparring: EnemyBase


func before_each() -> void:
	zone_path = "res://tests/scenes/test_room_phase2.tscn"
	await super()
	var actors: Node = SceneManager.current_zone.get_node(^"Actors")
	dummy = actors.get_node(^"DummyB") as EnemyBase
	other_dummy = actors.get_node(^"DummyA") as EnemyBase
	sparring = actors.get_node(^"Sparring") as EnemyBase


func after_each() -> void:
	super()
	Engine.time_scale = 1.0
	Settings.set_value(&"lock_on_mode", Settings.LockOnMode.HOLD)


## Stands [param hero] at [param at] facing [param toward], with slot 0's camera behind Wren.
func _put(hero: Protagonist, at: Vector3, toward: Vector3) -> void:
	hero.teleport(Transform3D(Basis.IDENTITY, at))
	hero.face_instantly(toward - at)
	hero.reset_physics_interpolation()
	Session.controllers[0].camera.snap_behind()


## Keeps the AI partner out of a test, far away and idle.
func _bench_sable() -> void:
	sable.teleport(Transform3D(Basis.IDENTITY, Vector3(18, 0.05, 18)))
	sable.companion_brain.hold()


func _state(hero: Protagonist) -> StringName:
	return hero.state_machine.current_name()


## Waits until [param condition] is true; returns false after [param ticks].
func _until(condition: Callable, ticks: int) -> bool:
	for i: int in ticks:
		if condition.call():
			return true
		await wait_physics_frames(1)
	return condition.call()


func _enemy_state(enemy: EnemyBase, state: StringName) -> Callable:
	return func() -> bool: return enemy.state_machine.current_name() == state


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
