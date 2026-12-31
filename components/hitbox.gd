class_name Hitbox
extends Node3D
## Deals damage while a swing is active. The attacking state calls [method scan] every tick, so
## hits land on exact ticks and freeze with hit-stop (an Area3D would report a tick late).

## Emitted for blocked and parried hits too; see [member DamageInfo.result].
signal hit_landed(hurtbox: Hurtbox, info: DamageInfo)

const MAX_TARGETS: int = 16

static var _next_hit_id: int = 1

var _template: DamageInfo
var _knockback: float = 0.0
var _query: PhysicsShapeQueryParameters3D
var _offset: Vector3 = Vector3.ZERO


## Starts a swing described by [param step].
func activate(step: AttackStep, source: Node3D, faction: DamageInfo.Faction) -> void:
	_template = step.make_damage(source, faction)
	_template.hit_id = _next_hit_id
	_next_hit_id += 1
	_knockback = step.knockback
	_offset = Vector3(0.0, step.hitbox_offset.y, 0.0) if step.spin_radius_m > 0.0 else step.hitbox_offset
	_query = PhysicsShapeQueryParameters3D.new()
	_query.shape = step.make_shape()
	_query.collision_mask = Layers.PHYS_HURTBOX
	_query.collide_with_areas = true
	_query.collide_with_bodies = false


func deactivate() -> void:
	_template = null


func is_active() -> bool:
	return _template != null


## Hits everything inside the swing that this swing hasn't already hit.
func scan() -> void:
	if _template == null:
		return
	_query.transform = global_transform * Transform3D(Basis.IDENTITY, _offset)
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(_query, MAX_TARGETS):
		var hurtbox: Hurtbox = hit[&"collider"] as Hurtbox
		if hurtbox == null or _is_behind_wall(hurtbox):
			continue
		var info: DamageInfo = _template.copy()
		var away: Vector3 = hurtbox.global_position - _template.source.global_position
		away.y = 0.0
		info.knockback = away.normalized() * _knockback
		if hurtbox.take_hit(info) != DamageInfo.Result.IGNORED:
			hit_landed.emit(hurtbox, info)
		if _template == null:
			return  # the hit ended this swing (we got parried)


func _is_behind_wall(hurtbox: Hurtbox) -> bool:
	var from: Vector3 = _template.source.global_position + Vector3.UP
	var to: Vector3 = hurtbox.global_position + Vector3.UP
	return not get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(from, to, Layers.PHYS_TERRAIN)).is_empty()
