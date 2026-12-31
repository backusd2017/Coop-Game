class_name CometSling
extends SynergyResult
## Tether Beam + Gravity Pull: whatever the tether holds is hurled to where its caster is aiming
## and lands with a blast.

const FLIGHT_S: float = 0.55
const ARC_HEIGHT_M: float = 1.6
## Aiming at the thing itself throws it straight away from the caster, this far.
const DEFAULT_THROW_M: float = 8.0
const MIN_THROW_M: float = 2.5
const MAX_THROW_M: float = 14.0
const BLAST_RADIUS_M: float = 3.5
const DAMAGE: int = 6
const KNOCKBACK: float = 6.0
const COLOR: Color = Color(1.0, 0.8, 0.4)

var _thrower: Protagonist
var _body: PhysicsBody3D
var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.ZERO
var _t: float = 0.0


func configure(primer: SpellEntity, complement: SpellEntity) -> void:
	_thrower = primer.caster
	global_position = complement.global_position
	_body = (primer as TetherBeam).target if primer is TetherBeam else null
	# Heroes are never thrown, and rooted enemies just take the blast where they stand.
	if _body == null or _body is Protagonist or (_body is EnemyBase and (_body as EnemyBase).data.stationary):
		if _body != null:
			global_position = _body.global_position
		_land()
		return
	_from = _body.global_position
	var throw: Vector3 = _thrower.intent.aim_point - _from
	if throw.length() < MIN_THROW_M:
		throw = _from - _thrower.global_position
		throw = Vector3(throw.x, 0.0, throw.z).normalized() * DEFAULT_THROW_M
	_to = _from + throw.limit_length(MAX_THROW_M)
	_set_flying(true)


func _physics_process(delta: float) -> void:
	if _body == null:
		return
	if not is_instance_valid(_body):
		queue_free()
		return
	_t += delta / FLIGHT_S
	var arc: Vector3 = Vector3.UP * sin(minf(_t, 1.0) * PI) * ARC_HEIGHT_M
	var step: Vector3 = _from.lerp(_to, minf(_t, 1.0)) + arc - _body.global_position
	var collision: KinematicCollision3D = _body.move_and_collide(step)
	global_position = _body.global_position
	var hit_something: bool = collision != null and _t > 0.15
	if _t >= 1.0 or hit_something:
		_set_flying(false)
		_land()


func _set_flying(flying: bool) -> void:
	if _body is EnemyBase:
		var enemy: EnemyBase = _body as EnemyBase
		enemy.is_flung = flying
		enemy.velocity = Vector3.ZERO
	elif _body is RigidBody3D:
		var object: RigidBody3D = _body as RigidBody3D
		object.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		object.freeze = flying


func _land() -> void:
	_body = null
	AreaDamage.hit_enemies(get_tree(), _thrower, global_position, BLAST_RADIUS_M, DAMAGE,
			DamageInfo.DamageType.ASTRAL, KNOCKBACK)
	BurstFx.spawn(get_parent(), global_position, BLAST_RADIUS_M, COLOR, 0.45)
	queue_free()
