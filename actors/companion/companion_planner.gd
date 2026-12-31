class_name CompanionPlanner
extends RefCounted
## Pure decision: what should the AI partner be doing right now? (ARCHITECTURE §10, unit tested)

enum Activity { IDLE, FOLLOW, ASSIST_COMBAT, HOLD_POSITION, REGROUP, REVIVE_PARTNER,
		PRIME_SYNERGY, DETONATE_SYNERGY }

## Beyond this (or after being stuck) the companion teleports back to the leader.
const REGROUP_DISTANCE_M: float = 25.0


## [param synergy] is the spell job the leader ordered, or IDLE.
static func choose(holding: bool, leader_downed: bool, leader_distance: float, stuck: bool,
		has_enemy: bool, synergy: Activity = Activity.IDLE) -> Activity:
	if leader_downed:
		return Activity.REGROUP if stuck else Activity.REVIVE_PARTNER
	if synergy != Activity.IDLE:
		return synergy
	if holding:
		return Activity.HOLD_POSITION
	if stuck or leader_distance > REGROUP_DISTANCE_M:
		return Activity.REGROUP
	return Activity.ASSIST_COMBAT if has_enemy else Activity.FOLLOW
