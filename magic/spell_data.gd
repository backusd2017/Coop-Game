class_name SpellData
extends Resource
## One spell: cost, timing and what it spawns (data/spells/*.tres, ARCHITECTURE §12.1).

enum School { LOOM, INK }

@export var id: StringName = &""
@export var display_name: String = ""
@export var school: School = School.LOOM
## What the spell counts as in synergy recipes, e.g. &"anchor".
@export var tags: Array[StringName] = []
@export var color: Color = Color.WHITE
@export var entity_scene: PackedScene
@export var cast_hook: StringName = &"cast_point"

## Stays around long enough for a partner to combine with (else it is the finishing half).
@export var can_prime: bool = true

@export_group("Cost")
@export var lumen_cost: float = 0.0
## Extra Lumen per second while channelling.
@export var lumen_per_s: float = 0.0
@export var dread_gain: float = 0.0
@export var cooldown_s: float = 1.0

@export_group("Casting")
@export var cast_time_s: float = 0.2
## 0 = cast at the hero's own feet.
@export var max_range_m: float = 12.0
## Lasts for as long as the cast button is held.
@export var channeled: bool = false
## Placed on the ground (false = flies from the hero's hands).
@export var ground_targeted: bool = true
