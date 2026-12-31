class_name CombatRules
extends RefCounted
## Pure combat decisions (ARCHITECTURE §9.3), kept free of nodes so they can be unit tested.

const SHIELD_ARC_DEG: float = 120.0
## A hit this soon after raising the shield is parried.
const PARRY_WINDOW_S: float = 0.18
## Freeze on both fighters when a melee hit lands.
const HIT_STOP_S: float = 0.06
const PARRY_STAGGER_S: float = 1.2


## True if [param to_point] lies within [param arc_deg] (total) of [param facing], ignoring height.
static func is_in_front(facing: Vector3, to_point: Vector3, arc_deg: float) -> bool:
	var a: Vector3 = Vector3(facing.x, 0.0, facing.z)
	var b: Vector3 = Vector3(to_point.x, 0.0, to_point.z)
	if a.length_squared() < 0.0001 or b.length_squared() < 0.0001:
		return true  # standing inside each other: be kind to the defender
	return a.angle_to(b) <= deg_to_rad(arc_deg * 0.5)


## What happens to a hit, before any damage: i-frames beat everything, then parry, then block.
static func resolve_defense(invulnerable: bool, guarding: bool, guard_age_s: float,
		facing: Vector3, to_attacker: Vector3) -> DamageInfo.Result:
	if invulnerable:
		return DamageInfo.Result.IGNORED
	if guarding and is_in_front(facing, to_attacker, SHIELD_ARC_DEG):
		return (DamageInfo.Result.PARRIED if guard_age_s <= PARRY_WINDOW_S
				else DamageInfo.Result.BLOCKED)
	return DamageInfo.Result.HIT


## Which dodge the context button gives while locked on: the state name for the stick direction
## relative to where the hero faces.
static func dodge_for(move: Vector3, facing: Vector3) -> StringName:
	if move.length() < 0.3:
		return &"Roll"
	var angle: float = facing.angle_to(move)
	if angle < PI * 0.25:
		return &"Roll"
	return &"Backflip" if angle > PI * 0.75 else &"SideHop"
