class_name LockOnComponent
extends Node3D
## Chooses, holds, cycles and drops a hero's lock-on target (ARCHITECTURE §8).
##
## Humans use the lock_on button (hold or toggle, per Settings). The AI names its target through
## [member CharacterIntent.desired_target] instead.

signal target_changed(target: LockOnTarget)

const BREAK_DISTANCE_MULT: float = 1.2
const LOS_GRACE_S: float = 0.5
## Hold mode: letting go and pressing again this quickly moves on to the next target.
const RETAP_CYCLE_S: float = 0.6

var target: LockOnTarget
## Locked with nothing to lock onto: camera behind, facing fixed, strafing.
var parallel: bool = false

var _hero: Protagonist
var _clock: float = 0.0
var _released_at: float = -INF
var _blocked_time: float = 0.0
## Instance ids already visited while cycling; the last one is the most recent target.
var _visited: Array[int] = []


func setup(hero: Protagonist) -> void:
	_hero = hero


func is_engaged() -> bool:
	return target != null or parallel


## Called by the hero every physics tick, before its state machine.
func update(delta: float) -> void:
	_clock += delta
	if _hero.is_downed():
		release()
		return
	if not _hero.is_human_controlled():
		parallel = false
		_set_target(_hero.intent.desired_target)
		return
	var toggle: bool = Settings.get_value(&"lock_on_mode") == Settings.LockOnMode.TOGGLE
	if _hero.intent.consume(&"lock_on"):
		_on_pressed(toggle)
	elif not toggle and is_engaged() and not _hero.intent.is_held(&"lock_on"):
		release()
	if target != null and _should_break(delta):
		var next: LockOnTarget = _best_target([target.get_instance_id()], true)
		_set_target(next)
		parallel = next == null and not toggle


func release() -> void:
	if target != null:
		_released_at = _clock
	parallel = false
	_set_target(null)


func _on_pressed(toggle: bool) -> void:
	if toggle and parallel:
		release()
		return
	var cycling: bool = target != null or _clock - _released_at < RETAP_CYCLE_S
	if not cycling:
		_visited.clear()
	var next: LockOnTarget = _best_target(_visited, false)
	if next == null and not _visited.is_empty():
		if toggle and target != null:
			release()  # been through everyone: the next press lets go
			_released_at = -INF
			return
		var last: int = _visited.back()
		_visited.clear()
		next = _best_target([last], false)
		if next == null:
			next = _best_target([], false)
	_set_target(next)
	parallel = next == null


func _best_target(excluded_ids: Array[int], hostile_only: bool) -> LockOnTarget:
	var best: LockOnTarget = null
	var best_score: float = INF
	for node: Node in get_tree().get_nodes_in_group(&"lock_on_targets"):
		var candidate: LockOnTarget = node as LockOnTarget
		if candidate == null or not candidate.enabled or (hostile_only and not candidate.hostile):
			continue
		if excluded_ids.has(candidate.get_instance_id()):
			continue
		var score: float = LockOnScoring.score(candidate.global_position - global_position,
				_hero.intent.view_forward, candidate.max_distance, candidate.priority, candidate.hostile)
		if score < best_score and _can_see(candidate):
			best = candidate
			best_score = score
	return best


func _should_break(delta: float) -> bool:
	if not target.enabled:
		return true
	if global_position.distance_to(target.global_position) > target.max_distance * BREAK_DISTANCE_MULT:
		return true
	_blocked_time = 0.0 if _can_see(target) else _blocked_time + delta
	return _blocked_time > LOS_GRACE_S


func _can_see(candidate: LockOnTarget) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			global_position, candidate.global_position, Layers.PHYS_TERRAIN)).is_empty()


func _set_target(new_target: LockOnTarget) -> void:
	if new_target == target:
		return
	if target != null:
		target.tree_exiting.disconnect(_on_target_exiting)
	target = new_target
	_blocked_time = 0.0
	if target != null:
		target.tree_exiting.connect(_on_target_exiting)
		_visited.erase(target.get_instance_id())
		_visited.append(target.get_instance_id())
	target_changed.emit(target)


## Zone unloads free targets, so never keep a reference past that.
func _on_target_exiting() -> void:
	_set_target(null)
