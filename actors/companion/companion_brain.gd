class_name CompanionBrain
extends Node
## AI driver for a hero no human controls. Writes the same [CharacterIntent] a player would,
## so the AI can only do what a player can do (ARCHITECTURE §10).
##
## Phase 1 placeholder: Follow (with regroup teleport) and Hold. Phase 2 replaces this with the
## full state machine (AssistCombat, PrimeSynergy, RevivePartner…) and NavigationAgent3D paths.

enum Mode { FOLLOW, HOLD }

## Where to stand relative to the leader, in the leader's local space (+X right, +Z behind).
const FOLLOW_OFFSET: Vector3 = Vector3(1.2, 0.0, 2.6)
## Close enough to the follow point to stop.
const ARRIVE_RADIUS_M: float = 0.8
## Beyond this the companion runs flat out.
const SPRINT_DISTANCE_M: float = 6.0
## Beyond this (or after being stuck) the companion teleports behind the leader.
const REGROUP_DISTANCE_M: float = 25.0
const STUCK_REGROUP_S: float = 3.0
## Moving less than this within [constant STUCK_REGROUP_S] counts as stuck. Wider than a scramble
## up a steep slope, so sliding back down over and over is recognised as going nowhere.
const STUCK_RADIUS_M: float = 1.0
## Slower than this a jump could fall short of the far side.
const JUMP_MIN_SPEED: float = 5.0
const REGROUP_OFFSET: Vector3 = Vector3(0.0, 0.0, 1.2)

var mode: Mode = Mode.FOLLOW
var leader: Protagonist
var active: bool = false

var _body: Protagonist
var _stuck_time: float = 0.0
var _stuck_anchor: Vector3 = Vector3.ZERO


func _ready() -> void:
	process_physics_priority = -50


## Called by the owning [Protagonist] once it is ready.
func setup(body: Protagonist) -> void:
	_body = body


func set_active(value: bool) -> void:
	active = value
	_stuck_time = 0.0
	if _body != null:
		_body.intent.clear()


func set_leader(new_leader: Protagonist) -> void:
	leader = new_leader if new_leader != _body else null


func follow() -> void:
	mode = Mode.FOLLOW


func hold() -> void:
	mode = Mode.HOLD


## Toggles Follow ↔ Hold and returns the new mode.
func toggle_hold() -> Mode:
	mode = Mode.FOLLOW if mode == Mode.HOLD else Mode.HOLD
	return mode


func mode_label() -> String:
	return "Holding position" if mode == Mode.HOLD else "Following"


func _physics_process(delta: float) -> void:
	if not active or _body == null:
		return
	var intent: CharacterIntent = _body.intent
	intent.advance(delta)
	intent.move_world = Vector3.ZERO
	if leader == null or mode == Mode.HOLD:
		return

	var follow_point: Vector3 = leader.global_position + leader.global_basis * FOLLOW_OFFSET
	var to_point: Vector3 = follow_point - _body.global_position
	to_point.y = 0.0
	var distance: float = to_point.length()
	var leader_distance: float = _body.global_position.distance_to(leader.global_position)

	if (distance <= ARRIVE_RADIUS_M
			or _body.global_position.distance_to(_stuck_anchor) > STUCK_RADIUS_M):
		_stuck_anchor = _body.global_position
		_stuck_time = 0.0
	else:
		_stuck_time += delta

	if leader_distance > REGROUP_DISTANCE_M or _stuck_time > STUCK_REGROUP_S:
		_regroup()
		return

	if distance > ARRIVE_RADIUS_M:
		var urgency: float = clampf(distance / SPRINT_DISTANCE_M, 0.3, 1.0)
		intent.move_world = to_point / distance * urgency
		if _body.is_on_floor() and _body.has_jumpable_gap(to_point):
			# Sprint for the run-up, however close the leader is, and jump once fast enough.
			intent.move_world = to_point / distance
			if _body.planar_speed() >= JUMP_MIN_SPEED:
				intent.press(&"jump")


## Teleports just behind the leader — space the leader just walked through is known to be free.
func _regroup() -> void:
	_stuck_time = 0.0
	var behind: Vector3 = leader.global_position + leader.global_basis * REGROUP_OFFSET
	var ground: Vector3 = _body.ground_below(behind)
	_body.teleport(Transform3D(leader.global_basis, ground + Vector3.UP * 0.05))
