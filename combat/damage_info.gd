class_name DamageInfo
extends RefCounted
## One hit travelling from a [Hitbox] to a [Hurtbox] (ARCHITECTURE §9.1).

enum DamageType { PHYSICAL, ASTRAL, VOID, BANISH, FIRE }
enum Faction { PLAYER, ENEMY, NEUTRAL }
## What the defender did with the hit.
enum Result { IGNORED, BLOCKED, PARRIED, HIT }

static var _next_hit_id: int = 1

## Quarter-hearts for protagonists, HP for enemies.
var amount: int = 0
var type: DamageType = DamageType.PHYSICAL
var faction: Faction = Faction.NEUTRAL
## Push applied to the victim (m/s, world space).
var knockback: Vector3 = Vector3.ZERO
## The attacking actor.
var source: Node3D
var is_spin: bool = false
## Enemies stagger when this reaches their poise.
var stagger_power: float = 0.0
## Eldritch attacks raise the target's Dread (Phase 3).
var dread_inflicted: float = 0.0
## Shared by every hit of one swing, so a swing can't hit the same target twice.
var hit_id: int = 0
## Filled in by the defender.
var result: Result = Result.IGNORED


## A fresh id for one swing, spell or blast.
static func new_hit_id() -> int:
	_next_hit_id += 1
	return _next_hit_id


## Independent copy, so each victim of a swing gets its own knockback and result.
func copy() -> DamageInfo:
	var out: DamageInfo = DamageInfo.new()
	out.amount = amount
	out.type = type
	out.faction = faction
	out.knockback = knockback
	out.source = source
	out.is_spin = is_spin
	out.stagger_power = stagger_power
	out.dread_inflicted = dread_inflicted
	out.hit_id = hit_id
	return out
