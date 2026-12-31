class_name CharacterData
extends Resource
## Authored stats for a protagonist (data/characters/*.tres). Tuning lives here, not in code.

@export var id: StringName = &""
@export var display_name: String = ""
@export var greybox_material: Material

@export_group("Movement")
@export var walk_speed: float = 2.2
@export var run_speed: float = 5.5
## Analog deflection at which walking turns into running (keyboard is always full deflection).
@export_range(0.1, 1.0) var run_threshold: float = 0.55
@export var acceleration: float = 30.0
@export var deceleration: float = 40.0
@export var air_acceleration: float = 9.0
@export var turn_rate_deg: float = 720.0
@export var gravity: float = 22.0
@export var max_fall_speed: float = 30.0

## Top speed while locked on.
@export var strafe_speed: float = 4.4

@export_group("Combat")
## Quarter-hearts (12 = three hearts).
@export var max_health: int = 12
@export var combo: MeleeComboData
## Fraction of run speed while the shield is up.
@export var shield_speed_mult: float = 0.4
## Walking speed (m/s) while charging a spin.
@export var charge_speed: float = 1.8

@export_group("Magic")
@export var spells: Array[SpellData] = []
## 0 = this hero doesn't use Lumen.
@export var max_lumen: float = 0.0
@export var lumen_regen_per_s: float = 8.0
## Until Phase 4's inventory, whether this hero carries the Veil Lantern.
@export var has_veil_lantern: bool = false

@export_group("Roll")
@export var roll_speed: float = 7.5
@export var roll_duration_s: float = 0.45
@export var roll_iframes_start_s: float = 0.08
@export var roll_iframes_end_s: float = 0.35
@export var roll_steer_rate_deg: float = 160.0

@export_group("Jump")
## Upward take-off speed (m/s). With 22 m/s² gravity, 6.0 is ≈ 0.8 m high and ≈ 3 m far at a run.
@export var jump_velocity: float = 6.0
## The jump button still works this long after walking off an edge.
@export var jump_coyote_s: float = 0.1

@export_group("Steep slopes")
## Downhill pull (m/s²) on slopes too steep to stand on. Higher = less far up, faster back down.
@export var slide_acceleration: float = 16.0
@export var slide_max_speed: float = 9.0
## Uphill speed (m/s) when pushing at a steep slope without a run-up, or landing on one.
@export var scramble_speed: float = 3.0
