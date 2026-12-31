class_name HealthComponent
extends Node
## Hit points: quarter-hearts for protagonists, plain HP for enemies.

signal health_changed(current: int, max_health: int)
signal damaged(info: DamageInfo)
signal died

var max_health: int = 12
var current: int = 12


## Sets the maximum and fills up to it.
func setup(maximum: int) -> void:
	max_health = maximum
	current = maximum
	health_changed.emit(current, max_health)


func is_dead() -> bool:
	return current <= 0


func apply_damage(info: DamageInfo) -> void:
	if is_dead() or info.amount <= 0:
		return
	current = maxi(current - info.amount, 0)
	health_changed.emit(current, max_health)
	damaged.emit(info)
	if current == 0:
		died.emit()


## Restores [param amount] (also brings back someone at 0). Use [member max_health] to fill up.
func heal(amount: int) -> void:
	current = clampi(current + amount, 0, max_health)
	health_changed.emit(current, max_health)
