class_name EnemyState
extends State
## Base for enemy states: typed access to the enemy and its data.

var actor: EnemyBase
var data: EnemyData


func setup(owner_actor: Node) -> void:
	actor = owner_actor as EnemyBase
	assert(actor != null, "EnemyState '%s' needs an EnemyBase owner" % name)
	data = actor.data


func to_target() -> Vector3:
	return actor.target.global_position - actor.global_position
