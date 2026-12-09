class_name LedgeProbe
extends Node3D
## Looks ahead for somewhere to land when a hero runs off a ledge (ARCHITECTURE §6.1).

## Sample distances ahead of the hero (m). The last sample is clamped to the character's max.
const SAMPLE_DISTANCES_M: Array[float] = [1.25, 2.0, 2.75, 3.5]
## Highest landing above the take-off point that still counts.
const MAX_RISE_M: float = 0.5
## Deepest landing below the take-off point that still counts.
const MAX_DROP_M: float = 6.0
## Minimum surface normal Y for a landing (≈ 45°).
const MIN_FLOOR_NORMAL_Y: float = 0.7


## True if there is standable ground within [param max_distance] along [param planar_velocity].
func has_landing(planar_velocity: Vector3, max_distance: float, exclude: Array[RID]) -> bool:
	var direction: Vector3 = Vector3(planar_velocity.x, 0.0, planar_velocity.z)
	if direction.length_squared() < 0.0001:
		return false
	direction = direction.normalized()
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var origin: Vector3 = global_position
	for distance: float in SAMPLE_DISTANCES_M:
		var d: float = minf(distance, max_distance)
		var from: Vector3 = origin + direction * d + Vector3.UP * MAX_RISE_M
		var to: Vector3 = from + Vector3.DOWN * (MAX_RISE_M + MAX_DROP_M)
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				from, to, Layers.MASK_GROUND, exclude)
		var hit: Dictionary = space.intersect_ray(query)
		if not hit.is_empty() and (hit[&"normal"] as Vector3).y >= MIN_FLOOR_NORMAL_Y:
			return true
	return false


## Finds ground under [param point] (for AI regroup teleports). Returns [param point] if none.
func ground_below(point: Vector3, exclude: Array[RID]) -> Vector3:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			point + Vector3.UP * 2.0, point + Vector3.DOWN * 8.0, Layers.MASK_GROUND, exclude)
	var hit: Dictionary = space.intersect_ray(query)
	return hit[&"position"] if not hit.is_empty() else point
