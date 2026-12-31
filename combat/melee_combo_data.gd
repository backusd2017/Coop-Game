class_name MeleeComboData
extends Resource
## A hero's melee kit: the combo, and the two charged spins (ARCHITECTURE §9.2).

@export var steps: Array[AttackStep] = []
@export var spin: AttackStep
@export var full_spin: AttackStep
@export var charge_time_s: float = 0.6
@export var full_charge_time_s: float = 1.4
## Distance at which the AI starts swinging.
@export var reach_m: float = 1.7


## 0 = not charged, 1 = spin, 2 = full spin.
func charge_level(held_s: float) -> int:
	if held_s >= full_charge_time_s:
		return 2
	return 1 if held_s >= charge_time_s else 0
