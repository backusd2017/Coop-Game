class_name EnemyData
extends Resource
## Authored stats for an enemy (data/enemies/*.tres).

@export var id: StringName = &""
@export var display_name: String = ""
@export var greybox_material: Material
@export var max_health: int = 20
## Hits with at least this much stagger power interrupt it.
@export var poise: float = 1.0
@export var stagger_s: float = 0.7
## Seconds after defeat before it returns; 0 = stays gone.
@export var respawn_s: float = 0.0
## Damage multiplier per damage type (missing = 1).
@export var weaknesses: Dictionary[DamageInfo.DamageType, float] = {}

@export_group("Movement")
## Stationary enemies turn to face you but never walk or get pushed.
@export var stationary: bool = false
@export var move_speed: float = 2.6
@export var turn_rate_deg: float = 240.0

@export_group("Senses")
@export var sight_range_m: float = 14.0
@export var sight_cone_deg: float = 110.0
@export var hearing_radius_m: float = 3.0

@export_group("Attack")
@export var attack: AttackStep
## Distance at which it starts an attack.
@export var attack_range_m: float = 1.9
@export var telegraph_s: float = 0.7
@export var recover_s: float = 0.9
