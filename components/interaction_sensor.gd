class_name InteractionSensor
extends Node3D
## Finds the [Interactable] a hero would use right now: the nearest one roughly in front.

signal focus_changed(interactable: Interactable)

const FACING_ARC_DEG: float = 170.0
## Closer than this, facing doesn't matter.
const TOUCHING_M: float = 0.9
const MAX_HEIGHT_DIFFERENCE_M: float = 1.5

var focus: Interactable


## Called by the hero every physics tick.
func update(hero: Protagonist) -> void:
	var best: Interactable = null
	var best_distance: float = INF
	if not hero.is_downed():
		for node: Node in get_tree().get_nodes_in_group(&"interactables"):
			var candidate: Interactable = node as Interactable
			if candidate == null or not candidate.can_interact(hero):
				continue
			var offset: Vector3 = candidate.global_position - hero.global_position
			if absf(offset.y) > MAX_HEIGHT_DIFFERENCE_M:
				continue
			offset.y = 0.0
			var distance: float = offset.length()
			if distance > candidate.radius_m:
				continue
			if best != null and (candidate.priority < best.priority
					or (candidate.priority == best.priority and distance >= best_distance)):
				continue
			if distance > TOUCHING_M and not CombatRules.is_in_front(hero.forward(), offset, FACING_ARC_DEG):
				continue
			best = candidate
			best_distance = distance
	_set_focus(best)


func _set_focus(interactable: Interactable) -> void:
	if interactable == focus:
		return
	if focus != null:
		focus.tree_exiting.disconnect(_on_focus_exiting)
	focus = interactable
	if focus != null:
		focus.tree_exiting.connect(_on_focus_exiting)
	focus_changed.emit(focus)


func _on_focus_exiting() -> void:
	_set_focus(null)
