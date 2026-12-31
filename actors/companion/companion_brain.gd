class_name CompanionBrain
extends Node
## AI driver for a hero no human controls. Writes the same [CharacterIntent] a player would,
## so the AI can only do what a player can do (ARCHITECTURE §10).
##
## [CompanionPlanner] decides what to do, [CompanionFighter] how to fight and [CompanionMage] how to
## combine spells; this carries it out.

## Standing orders from the player.
enum Mode { FOLLOW, HOLD, ASSIST }

## Where to stand relative to the leader, in the leader's local space (+X right, +Z behind).
const FOLLOW_OFFSET: Vector3 = Vector3(1.2, 0.0, 2.6)
## Close enough to the follow point to stop.
const ARRIVE_RADIUS_M: float = 0.8
const HOLD_RADIUS_M: float = 0.35
const REVIVE_RADIUS_M: float = 1.2
## Beyond this the companion runs flat out.
const SPRINT_DISTANCE_M: float = 6.0
const STUCK_REGROUP_S: float = 3.0
## Moving less than this within [constant STUCK_REGROUP_S] counts as stuck. Wider than a scramble
## up a steep slope, so sliding back down over and over is recognised as going nowhere.
const STUCK_RADIUS_M: float = 1.0
## Slower than this a jump could fall short of the far side.
const JUMP_MIN_SPEED: float = 5.0
const REGROUP_OFFSET: Vector3 = Vector3(0.0, 0.0, 1.2)
const THINK_INTERVAL_S: float = 0.2
## While holding, only enemies this close are fought.
const HOLD_DEFENSE_RADIUS_M: float = 2.2

var mode: Mode = Mode.FOLLOW
var activity: CompanionPlanner.Activity = CompanionPlanner.Activity.IDLE
var leader: Protagonist
var active: bool = false

var _body: Protagonist
var _fighter: CompanionFighter
var _mage: CompanionMage
var _enemy: EnemyBase
var _hold_point: Vector3 = Vector3.ZERO
var _think_timer: float = 0.0
var _stuck_time: float = 0.0
var _stuck_anchor: Vector3 = Vector3.ZERO


func _ready() -> void:
	process_physics_priority = -50


## Called by the owning [Protagonist] once it is ready.
func setup(body: Protagonist) -> void:
	_body = body
	_fighter = CompanionFighter.new(body)
	_mage = CompanionMage.new(body)


func set_active(value: bool) -> void:
	active = value
	_stuck_time = 0.0
	_think_timer = 0.0
	_enemy = null
	activity = CompanionPlanner.Activity.IDLE
	if _body != null:
		_mage.cancel()
		_body.intent.clear()


func set_leader(new_leader: Protagonist) -> void:
	leader = new_leader if new_leader != _body else null


func follow() -> void:
	mode = Mode.FOLLOW


## Stay where you are, or on the [HoldPoint] you are standing on.
func hold() -> void:
	hold_at(_body.global_position)


## Go to [param point] (or the [HoldPoint] there) and stay.
func hold_at(point: Vector3) -> void:
	mode = Mode.HOLD
	var plate: HoldPoint = HoldPoint.find_at(get_tree(), point)
	_hold_point = plate.global_position if plate != null else point


## Attack anything nearby, not just enemies that are already fighting.
func assist() -> void:
	mode = Mode.ASSIST


## "Synergy!": cast the spell that combines with the leader's. Returns what to tell the player.
func start_synergy(prime_only: bool = false) -> String:
	if leader == null or _body.is_downed():
		return "Can't cast right now"
	return _mage.order(leader, prime_only)


## Name of the spell a Prime order would cast, or "".
func prime_spell_name() -> String:
	var spell: SpellData = _mage.partner_spell(leader.spells.current()) if leader != null else null
	return spell.display_name if spell != null else ""


## What the partner is doing, for the HUD.
func mode_label() -> String:
	if _body != null and _body.is_downed():
		return "Down! Go and revive them"
	match activity:
		CompanionPlanner.Activity.REVIVE_PARTNER:
			return "Coming to help"
		CompanionPlanner.Activity.ASSIST_COMBAT:
			return "Fighting"
		CompanionPlanner.Activity.PRIME_SYNERGY, CompanionPlanner.Activity.DETONATE_SYNERGY:
			return "Casting"
	if _mage != null and _mage.job == CompanionMage.Job.WAIT:
		return "Ready to combine spells"
	match mode:
		Mode.HOLD:
			return "Holding position"
		Mode.ASSIST:
			return "Looking for a fight"
	return "Following"


func _physics_process(delta: float) -> void:
	if not active or _body == null:
		return
	var intent: CharacterIntent = _body.intent
	intent.advance(delta)
	intent.move_world = Vector3.ZERO
	intent.desired_target = null
	intent.set_held(&"shield", false)
	if leader == null or _body.is_downed() or leader.is_downed():
		_mage.cancel()
	if leader == null or _body.is_downed():
		intent.set_held(&"context_action", false)
		return

	_mage.tick(delta)
	_think_timer -= delta
	if _mage.activity() != CompanionPlanner.Activity.IDLE or _is_casting():
		_think_timer = 0.0  # start and stop on time
	var enemy_gone: bool = not is_instance_valid(_enemy) or _enemy.is_dead()
	if enemy_gone:
		_enemy = null
	if _think_timer <= 0.0 or (enemy_gone and activity == CompanionPlanner.Activity.ASSIST_COMBAT):
		_think_timer = THINK_INTERVAL_S
		_think()
	var reviving: bool = false
	match activity:
		CompanionPlanner.Activity.REGROUP:
			_regroup()
		CompanionPlanner.Activity.REVIVE_PARTNER:
			reviving = _revive_leader(delta)
		CompanionPlanner.Activity.HOLD_POSITION:
			_hold_position(delta)
		CompanionPlanner.Activity.ASSIST_COMBAT:
			if _fighter.fight(_enemy, delta):
				_walk_to(_enemy.global_position, 0.0, delta)
		CompanionPlanner.Activity.PRIME_SYNERGY, CompanionPlanner.Activity.DETONATE_SYNERGY:
			if _mage.goal.is_finite() and mode != Mode.HOLD:
				_walk_to(_mage.goal, 0.3, delta)
		_:
			_walk_to(leader.global_position + leader.global_basis * FOLLOW_OFFSET, ARRIVE_RADIUS_M, delta)
	intent.set_held(&"context_action", reviving)


func _is_casting() -> bool:
	return activity in [
			CompanionPlanner.Activity.PRIME_SYNERGY, CompanionPlanner.Activity.DETONATE_SYNERGY]


func _think() -> void:
	if mode == Mode.HOLD:
		_enemy = _fighter.nearest_enemy(HOLD_DEFENSE_RADIUS_M)
	else:
		_enemy = _fighter.pick_enemy(leader, mode == Mode.ASSIST)
	var wanted: CompanionPlanner.Activity = CompanionPlanner.choose(
			mode == Mode.HOLD, leader.is_downed(),
			_body.global_position.distance_to(leader.global_position),
			_stuck_time > STUCK_REGROUP_S, _enemy != null, _mage.activity())
	if wanted != activity:
		activity = wanted
		_stuck_time = 0.0
		_stuck_anchor = _body.global_position


func _hold_position(delta: float) -> void:
	if _enemy != null:
		_fighter.fight(_enemy, delta)
	elif _walk_to(_hold_point, HOLD_RADIUS_M, delta) or _stuck_time > STUCK_REGROUP_S:
		if _stuck_time > STUCK_REGROUP_S:
			_hold_point = _body.global_position  # can't get there: hold here instead
		_stuck_time = 0.0


## Walks to the downed leader; true once the revive button should be held.
func _revive_leader(delta: float) -> bool:
	if not _walk_to(leader.global_position, REVIVE_RADIUS_M, delta):
		return false
	var pressing_in_vain: bool = (_body.intent.held_time(&"context_action") > 0.3
			and _body.state_machine.current_name() != &"Interact")
	return not pressing_in_vain  # let go for a tick, then press again


## Steers toward [param goal]; true once within [param arrive_m].
func _walk_to(goal: Vector3, arrive_m: float, delta: float) -> bool:
	var straight: Vector3 = goal - _body.global_position
	straight.y = 0.0
	var distance: float = straight.length()
	if distance <= arrive_m or _body.global_position.distance_to(_stuck_anchor) > STUCK_RADIUS_M:
		_stuck_anchor = _body.global_position
		_stuck_time = 0.0
	else:
		_stuck_time += delta
	if distance <= arrive_m or distance < 0.01:
		return true
	var heading: Vector3 = NavSteering.offset_to(
			_body.nav_agent, _body.global_position, goal).normalized()
	_body.intent.move_world = heading * clampf(distance / SPRINT_DISTANCE_M, 0.3, 1.0)
	if _body.is_on_floor() and _body.has_jumpable_gap(heading):
		# Sprint for the run-up, however close the leader is, and jump once fast enough.
		_body.intent.move_world = heading
		if _body.planar_speed() >= JUMP_MIN_SPEED:
			_body.intent.press(&"jump")
	return false


## Teleports just behind the leader — space the leader just walked through is known to be free.
func _regroup() -> void:
	_stuck_time = 0.0
	_think_timer = 0.0
	var behind: Vector3 = leader.global_position + leader.global_basis * REGROUP_OFFSET
	var ground: Vector3 = _body.ground_below(behind)
	_body.teleport(Transform3D(leader.global_basis, ground + Vector3.UP * 0.05))
