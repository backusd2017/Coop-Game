class_name LedgeProbe
extends Node3D
## Tells the AI companion when a gap ahead can be jumped (ARCHITECTURE §6.1), and finds ground.

## How far ahead a missing floor counts as "at the edge". Leaves room for a short run-up.
const EDGE_LOOKAHEAD_M: float = 0.6
## A floor at most this far below still counts as continuing (ramps, small steps).
const EDGE_MIN_DROP_M: float = 0.5
## Landing samples ahead of the hero (m). The last is the reach of a running jump.
const SAMPLE_DISTANCES_M: Array[float] = [1.25, 2.0, 2.5, 3.0]
## Highest landing above the take-off point that still counts.
const MAX_RISE_M: float = 0.5
## Deepest landing below the take-off point that still counts.
const MAX_DROP_M: float = 0.6
## Minimum surface normal Y for a landing (≈ 45°).
const MIN_FLOOR_NORMAL_Y: float = 0.7


## True if the floor ends just ahead along [param heading] but continues within jumping range.
func has_jumpable_gap(heading: Vector3, exclude: Array[RID]) -> bool:
	var direction: Vector3 = Vector3(heading.x, 0.0, heading.z)
	if direction.length_squared() < 0.0001:
		return false
	direction = direction.normalized()
	if not _ray_down(direction * EDGE_LOOKAHEAD_M, EDGE_MIN_DROP_M, exclude).is_empty():
		return false
	for distance: float in SAMPLE_DISTANCES_M:
		var hit: Dictionary = _ray_down(direction * distance, MAX_DROP_M, exclude)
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


## Casts down at [param offset] from the hero, from just above to [param max_drop] below its feet.
func _ray_down(offset: Vector3, max_drop: float, exclude: Array[RID]) -> Dictionary:
	var from: Vector3 = global_position + offset + Vector3.UP * MAX_RISE_M
	var to: Vector3 = from + Vector3.DOWN * (MAX_RISE_M + max_drop)
	return get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(from, to, Layers.MASK_GROUND, exclude))
