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


## Keeps the AI partner out of a test, far away and idle.
func _bench_sable() -> void:
	sable.teleport(Transform3D(Basis.IDENTITY, Vector3(18, 0.05, 18)))
	sable.companion_brain.hold()


func _enemy_state(enemy: EnemyBase, state: StringName) -> Callable:
	return func() -> bool: return enemy.state_machine.current_name() == state
