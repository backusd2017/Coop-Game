class_name RiftWell
extends SpellEntity
## Tear into the Unseen: slows enemies inside, and its caster sees through the Veil while it is open.

const RADIUS_M: float = 2.5
const SLOW_MULT: float = 0.4


func _on_begin() -> void:
	caster.veil_vision.set_source(&"rift", true)
	($Visual as Node3D).scale = Vector3(power, 1.0, power)


func _tick(_delta: float) -> void:
	for enemy: EnemyBase in enemies_within(RADIUS_M * power):
		enemy.status.slow(SLOW_MULT, 0.2)


func _on_end() -> void:
	caster.veil_vision.set_source(&"rift", false)
