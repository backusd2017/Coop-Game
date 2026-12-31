class_name EnemyStatus
extends RefCounted
## Lingering spell effects on an enemy: slowed and burning.

const BURN_INTERVAL_S: float = 1.0

## Multiplies movement speed.
var speed_mult: float = 1.0

var _slow_left: float = 0.0
var _burn_ticks: int = 0
var _burn_timer: float = 0.0


## Moves at [param mult] speed for [param seconds]; reapply to keep it going.
func slow(mult: float, seconds: float) -> void:
	speed_mult = mult
	_slow_left = seconds


## Takes 1 damage per second, [param ticks] times. Burning again restarts it, it doesn't stack.
func burn(ticks: int) -> void:
	_burn_ticks = ticks
	_burn_timer = BURN_INTERVAL_S


func is_burning() -> bool:
	return _burn_ticks > 0


func clear() -> void:
	speed_mult = 1.0
	_slow_left = 0.0
	_burn_ticks = 0


## Advances timers; returns burn damage due this tick.
func tick(delta: float) -> int:
	_slow_left -= delta
	if _slow_left <= 0.0:
		speed_mult = 1.0
	if _burn_ticks <= 0:
		return 0
	_burn_timer -= delta
	if _burn_timer > 0.0:
		return 0
	_burn_timer = BURN_INTERVAL_S
	_burn_ticks -= 1
	return 1
