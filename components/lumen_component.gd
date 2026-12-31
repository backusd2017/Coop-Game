class_name LumenComponent
extends Node
## Wren's spell fuel. Refills by itself after a short pause, faster next to a light.

signal lumen_changed(value: float, maximum: float)

const REGEN_DELAY_S: float = 1.0
const NEAR_LIGHT_MULT: float = 2.5

## False for heroes who don't use Lumen.
var enabled: bool = false
var maximum: float = 0.0
var value: float = 0.0

var _regen_per_s: float = 0.0
var _delay: float = 0.0


func setup(new_maximum: float, regen_per_s: float) -> void:
	maximum = new_maximum
	_regen_per_s = regen_per_s
	enabled = maximum > 0.0
	refill()


## Pays [param amount] if there is enough. Costs of 0 always succeed.
func spend(amount: float) -> bool:
	if amount <= 0.0:
		return true
	if value < amount:
		return false
	value -= amount
	_delay = REGEN_DELAY_S
	lumen_changed.emit(value, maximum)
	return true


func refill() -> void:
	value = maximum
	lumen_changed.emit(value, maximum)


func tick(delta: float, near_light: bool) -> void:
	if not enabled or value >= maximum:
		return
	_delay -= delta
	if _delay <= 0.0:
		value = minf(value + _regen_per_s * (NEAR_LIGHT_MULT if near_light else 1.0) * delta, maximum)
		lumen_changed.emit(value, maximum)
