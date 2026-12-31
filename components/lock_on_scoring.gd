class_name LockOnScoring
extends RefCounted
## Pure target ranking for lock-on (ARCHITECTURE §8). Lower scores are better.

## Targets further than this from the view direction are ignored.
const CONE_HALF_ANGLE_DEG: float = 70.0
const HOSTILE_BONUS: float = 1.0


## Score for a target at [param offset] from the hero, or INF if it is out of range or view.
static func score(offset: Vector3, view_forward: Vector3, max_distance: float,
		priority: float, hostile: bool) -> float:
	var distance: float = offset.length()
	if distance > max_distance:
		return INF
	var flat: Vector3 = Vector3(offset.x, 0.0, offset.z)
	var angle: float = 0.0
	if flat.length_squared() > 0.0001:
		angle = flat.angle_to(Vector3(view_forward.x, 0.0, view_forward.z))
	var cone: float = deg_to_rad(CONE_HALF_ANGLE_DEG)
	if angle > cone:
		return INF
	return (angle / cone * 0.6 + distance / max_distance * 0.3 - priority
			- (HOSTILE_BONUS if hostile else 0.0))
