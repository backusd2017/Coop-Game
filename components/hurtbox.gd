class_name Hurtbox
extends Area3D
## The part of an actor that can be hit. Its owner decides the outcome through [member resolver].

signal hit_received(info: DamageInfo)

const REMEMBERED_HITS: int = 8

@export var faction: DamageInfo.Faction = DamageInfo.Faction.NEUTRAL
@export var enabled: bool = true

## [code]func(info: DamageInfo) -> DamageInfo.Result[/code], set by the owning actor.
var resolver: Callable

var _recent_hit_ids: Array[int] = []


func _ready() -> void:
	collision_layer = Layers.PHYS_HURTBOX
	collision_mask = 0
	monitoring = false


## Delivers a hit. Friendly fire and repeats of the same swing are ignored — including a swing
## that first touched during i-frames, so a well-timed dodge avoids all of it.
func take_hit(info: DamageInfo) -> DamageInfo.Result:
	if not enabled or info.faction == faction or _recent_hit_ids.has(info.hit_id):
		return DamageInfo.Result.IGNORED
	_recent_hit_ids.append(info.hit_id)
	if _recent_hit_ids.size() > REMEMBERED_HITS:
		_recent_hit_ids.pop_front()
	assert(resolver.is_valid(), "Hurtbox '%s' has no resolver" % name)
	info.result = resolver.call(info)
	if info.result != DamageInfo.Result.IGNORED:
		hit_received.emit(info)
	return info.result
