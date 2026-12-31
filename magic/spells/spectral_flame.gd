class_name SpectralFlame
extends SpellEntity
## Fast ghostly bolt that burns what it hits.

const SPEED: float = 16.0
const RADIUS_M: float = 0.35
const DAMAGE: int = 3
const BURN_TICKS: int = 3
const COLOR: Color = Color(0.65, 0.35, 1.0)

var _direction: Vector3 = Vector3.FORWARD
var _hit_id: int = 0
var _query: PhysicsShapeQueryParameters3D


func _on_begin() -> void:
	_hit_id = DamageInfo.new_hit_id()
	var aim: Vector3 = caster.intent.aim_point - global_position
	_direction = aim.normalized() if aim.length() > 0.3 else caster.forward()
	($Visual as Node3D).scale = Vector3.ONE * power
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = RADIUS_M * power
	_query = PhysicsShapeQueryParameters3D.new()
	_query.shape = sphere
	_query.collision_mask = Layers.PHYS_HURTBOX
	_query.collide_with_areas = true
	_query.collide_with_bodies = false


func _tick(delta: float) -> void:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var next: Vector3 = global_position + _direction * SPEED * delta
	var wall: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(
			global_position, next, Layers.PHYS_TERRAIN | Layers.PHYS_PROPS_DYNAMIC))
	global_position = next
	_query.transform = global_transform
	for hit: Dictionary in space.intersect_shape(_query, 8):
		var hurtbox: Hurtbox = hit[&"collider"] as Hurtbox
		if hurtbox != null and hurtbox.take_hit(_make_damage()) != DamageInfo.Result.IGNORED:
			var enemy: EnemyBase = hurtbox.owner as EnemyBase
			if enemy != null and not enemy.is_dead():
				enemy.status.burn(BURN_TICKS)
			_burst()
			return
	if not wall.is_empty():
		_burst()


func _make_damage() -> DamageInfo:
	var info: DamageInfo = DamageInfo.new()
	info.amount = roundi(DAMAGE * power)
	info.type = DamageInfo.DamageType.FIRE
	info.source = caster
	info.faction = DamageInfo.Faction.PLAYER
	info.knockback = Vector3(_direction.x, 0.0, _direction.z) * 2.0
	info.hit_id = _hit_id
	return info


func _burst() -> void:
	BurstFx.spawn(get_parent(), global_position, 0.8 * power, COLOR)
	expire()
