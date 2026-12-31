class_name DreadConfig
extends Resource
## Tuning for the Dread meter (data/config/dread_config.tres, ARCHITECTURE §13).

const TIER_NAMES: Array[String] = ["Calm", "Uneasy", "Haunted", "Unraveling"]

## Dread at which each tier starts.
@export var tier_starts: Array[float] = [0.0, 25.0, 50.0, 75.0]
## Spell power in each tier.
@export var power_mults: Array[float] = [1.0, 1.1, 1.25, 1.5]
## Seconds without gaining Dread before it starts to fade.
@export var decay_delay_s: float = 5.0
@export var decay_per_s: float = 1.0
## At 100 Dread: this many quarter-hearts lost every interval.
@export var unmoored_damage: int = 1
@export var unmoored_interval_s: float = 4.0


func tier_for(value: float) -> int:
	var tier: int = 0
	for i: int in tier_starts.size():
		if value >= tier_starts[i]:
			tier = i
	return tier


## Dread fades on its own, but never out of the current tier: that takes cleansing.
func decayed(value: float, delta: float) -> float:
	return maxf(value - decay_per_s * delta, tier_starts[tier_for(value)])
