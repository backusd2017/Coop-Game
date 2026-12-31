class_name TetherBeam
extends SpellEntity
## Channelled thread from the caster to a target: slows enemies, reels in loose objects and
## draws the partner closer.

const PICK_RADIUS_M: float = 2.5
const REACH_M: float = 14.0
const PULL_SPEED: float = 6.0
const STOP_DISTANCE_M: float = 2.2
const SLOW_MULT: float = 0.35

## What the thread is attached to: an enemy, a loose object, the partner, or null.
var target: PhysicsBody3D

@onready var _shape: CollisionShape3D = $CollisionShape3D
@onready var _beam: MeshInstance3D = $Beam


func focus_point() -> Vector3:
	return target.global_position if is_instance_valid(target) else global_position


func _on_begin() -> void:
	_shape.shape = _shape.shape.duplicate()
	target = _pick_target(caster.intent.aim_point)
	_stretch()


func _tick(delta: float) -> void:
	if target != null and not is_instance_valid(target):
		expire()
		return
	if not caster.lumen.spend(spell.lumen_per_s * delta):
		expire()
		return
	if target != null:
		if _is_out_of_reach():
			expire()
			return
		_pull()
	_stretch()


func _is_out_of_reach() -> bool:
	var enemy: EnemyBase = target as EnemyBase
	return ((enemy != null and enemy.is_dead())
			or target.global_position.distance_to(caster.global_position) > REACH_M)


func _pick_target(aim: Vector3) -> PhysicsBody3D:
	var candidates: Array[PhysicsBody3D] = []
	candidates.append_array(EnemyBase.within(get_tree(), aim, PICK_RADIUS_M))
	for node: Node in get_tree().get_nodes_in_group(&"tetherable"):
		candidates.append(node as PhysicsBody3D)
	var partner: Protagonist = Session.get_partner(caster)
	if partner != null:
		candidates.append(partner)
	var best: PhysicsBody3D = null
	var best_distance: float = PICK_RADIUS_M
	for candidate: PhysicsBody3D in candidates:
		var distance: float = candidate.global_position.distance_to(aim)
		if distance <= best_distance and candidate.global_position.distance_to(caster.global_position) <= REACH_M:
			best = candidate
			best_distance = distance
	return best


func _pull() -> void:
	var to_caster: Vector3 = caster.global_position - target.global_position
	to_caster.y = 0.0
	var pull: Vector3 = Vector3.ZERO
	if to_caster.length() > STOP_DISTANCE_M:
		pull = to_caster.normalized() * PULL_SPEED
	if target is EnemyBase:
		(target as EnemyBase).status.slow(SLOW_MULT, 0.2)
	elif target is Protagonist:
		(target as Protagonist).external_velocity = pull
	elif target is RigidBody3D:
		var body: RigidBody3D = target as RigidBody3D
		body.linear_velocity = Vector3(pull.x, body.linear_velocity.y, pull.z)


## Lays the beam (and the shape other spells touch) between the caster's hand and the target.
func _stretch() -> void:
	var from: Vector3 = caster.cast_origin.global_position
	var to: Vector3 = target.global_position + Vector3.UP * 0.8 if target != null else caster.intent.aim_point
	var length: float = clampf(from.distance_to(to), 0.7, REACH_M)
	var direction: Vector3 = (to - from).normalized()
	if direction == Vector3.ZERO or absf(direction.y) > 0.99:
		return
	global_transform = Transform3D(Basis.looking_at(direction), from + direction * length * 0.5)
	(_shape.shape as CapsuleShape3D).height = length
	_beam.scale.y = length
