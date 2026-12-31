class_name HallucinationDirector
extends Node3D
## Sends [Hallucination]s at heroes whose Dread has reached the last tier. One per zone.

const TIER: int = 3
const FIRST_DELAY_S: float = 1.5
const INTERVAL_S: float = 4.5
const DISTANCE_M: float = 6.0

@export var hallucination_scene: PackedScene

var _timers: Dictionary[StringName, float] = {}


func _physics_process(delta: float) -> void:
	for hero: Protagonist in Session.party:
		var id: StringName = hero.character_id()
		if hero.dread.tier < TIER or hero.is_downed():
			_timers[id] = FIRST_DELAY_S
			continue
		_timers[id] = _timers.get(id, FIRST_DELAY_S) - delta
		if _timers[id] <= 0.0:
			_timers[id] = INTERVAL_S
			_spawn(hero)


func _spawn(hero: Protagonist) -> void:
	var hallucination: Hallucination = hallucination_scene.instantiate() as Hallucination
	hallucination.victim = hero
	add_child(hallucination)
	# Somewhere in front, where they will see it coming.
	var direction: Vector3 = hero.forward().rotated(Vector3.UP, randf_range(-0.8, 0.8))
	hallucination.global_position = hero.global_position + direction * DISTANCE_M + Vector3.UP * 1.4
	hallucination.reset_physics_interpolation()
