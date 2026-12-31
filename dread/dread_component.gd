class_name DreadComponent
extends Node
## How frayed a hero is, 0–100. Ink spells and corruption raise it; it makes spells stronger and
## the world worse (ARCHITECTURE §13).

signal dread_changed(value: float, tier: int)
signal tier_changed(old_tier: int, new_tier: int)
signal cleansed

const MAXIMUM: float = 100.0

@export var config: DreadConfig

var value: float = 0.0
var tier: int = 0

var _calm_s: float = 0.0
var _unmoored_s: float = 0.0
var _cleanse_per_s: float = 0.0


func power() -> float:
	return config.power_mults[tier]


func add(amount: float) -> void:
	if amount <= 0.0:
		return
	_calm_s = 0.0
	_set_value(value + amount)


## Lowers Dread, through tiers if need be.
func reduce(amount: float) -> void:
	_set_value(value - amount)


## Fades Dread to nothing over [param seconds] (Sanctuary Lantern).
func cleanse_over(seconds: float) -> void:
	_cleanse_per_s = maxf(value, 1.0) / maxf(seconds, 0.01)


func clear() -> void:
	_cleanse_per_s = 0.0
	_set_value(0.0)


## Advances fading. Returns the damage due from being Unmoored (100 Dread), usually 0.
func tick(delta: float) -> int:
	if _cleanse_per_s > 0.0:
		_set_value(value - _cleanse_per_s * delta)
		if value <= 0.0:
			_cleanse_per_s = 0.0
			cleansed.emit()
		return 0
	if value >= MAXIMUM:
		_unmoored_s += delta
		if _unmoored_s >= config.unmoored_interval_s:
			_unmoored_s = 0.0
			return config.unmoored_damage
	else:
		_unmoored_s = 0.0
	_calm_s += delta
	if _calm_s >= config.decay_delay_s and value > 0.0:
		_set_value(config.decayed(value, delta))
	return 0


func _set_value(new_value: float) -> void:
	var clamped: float = clampf(new_value, 0.0, MAXIMUM)
	if clamped == value:
		return
	value = clamped
	var old_tier: int = tier
	tier = config.tier_for(value)
	dread_changed.emit(value, tier)
	if tier != old_tier:
		tier_changed.emit(old_tier, tier)
