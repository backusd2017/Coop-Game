class_name KineticWard
extends SpellEntity
## Dome around the caster: shoves enemies out when it appears and stops hostile projectiles.

const RADIUS_M: float = 3.0
const SHOVE_SPEED: float = 9.0


func focus_point() -> Vector3:
	return global_position + Vector3.UP


func _on_begin() -> void:
	for enemy: EnemyBase in enemies_within(RADIUS_M + 0.5):
		var away: Vector3 = enemy.global_position - global_position
		away.y = 0.0
		enemy.velocity += away.normalized() * SHOVE_SPEED


func _tick(_delta: float) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"hostile_projectiles"):
		if (node as Node3D).global_position.distance_to(global_position) <= RADIUS_M:
			node.queue_free()
