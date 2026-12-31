class_name NavSteering
extends RefCounted
## Shared "which way do I walk to get there" helper for AI actors.

## Re-path only when the goal has moved this far.
const REPATH_DISTANCE_M: float = 0.5


## Planar vector toward the next corner of the path to [param goal]. Falls back to a straight line
## in zones without a navmesh, or once the path has run out.
static func offset_to(agent: NavigationAgent3D, from: Vector3, goal: Vector3) -> Vector3:
	var straight: Vector3 = goal - from
	straight.y = 0.0
	var map: RID = agent.get_navigation_map()
	if (not map.is_valid() or NavigationServer3D.map_get_iteration_id(map) == 0
			or NavigationServer3D.map_get_regions(map).is_empty()):
		return straight
	if agent.target_position.distance_to(goal) > REPATH_DISTANCE_M:
		agent.target_position = goal
	var corner: Vector3 = agent.get_next_path_position() - from
	corner.y = 0.0
	if agent.is_navigation_finished() or corner.length() < 0.05:
		return straight
	return corner
