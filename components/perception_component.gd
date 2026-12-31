class_name PerceptionComponent
extends Node3D
## An enemy's senses: a sight cone with line of sight, plus hearing at close range.
## Place it at eye height.

@export var sight_range_m: float = 14.0
@export var sight_cone_deg: float = 110.0
@export var hearing_radius_m: float = 3.0


## Nearest hero this enemy notices, or null.
func find_target(facing: Vector3) -> Protagonist:
	var best: Protagonist = null
	var best_distance: float = INF
	for node: Node in get_tree().get_nodes_in_group(&"protagonists"):
		var hero: Protagonist = node as Protagonist
		if hero == null or hero.is_downed():
			continue
		var distance: float = global_position.distance_to(hero.global_position)
		if distance < best_distance and can_sense(hero, facing):
			best = hero
			best_distance = distance
	return best


func can_sense(hero: Protagonist, facing: Vector3) -> bool:
	var offset: Vector3 = hero.global_position - global_position
	if offset.length() <= hearing_radius_m:
		return true
	return (offset.length() <= sight_range_m
			and CombatRules.is_in_front(facing, offset, sight_cone_deg)
			and has_line_of_sight(hero.global_position + Vector3.UP * 1.2))


func has_line_of_sight(point: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			global_position, point, Layers.PHYS_TERRAIN)).is_empty()
