class_name GravityPull
extends SpellEntity
## Brief singularity that drags enemies and loose objects to its centre.

const RADIUS_M: float = 5.0
const PULL_SPEED: float = 7.0
const CENTER_M: float = 0.6


func _on_begin() -> void:
	($Visual as Node3D).scale = Vector3.ONE * power


func _tick(_delta: float) -> void:
	var reach: float = RADIUS_M * power
	for enemy: EnemyBase in enemies_within(reach):
		enemy.external_velocity = _pull_on(enemy.global_position)
	for body: RigidBody3D in objects_within(reach):
		var pull: Vector3 = _pull_on(body.global_position)
		body.linear_velocity = Vector3(pull.x, body.linear_velocity.y, pull.z)


func _pull_on(point: Vector3) -> Vector3:
	var inward: Vector3 = global_position - point
	inward.y = 0.0
	return inward.normalized() * PULL_SPEED if inward.length() > CENTER_M else Vector3.ZERO
