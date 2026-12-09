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

@export_group("Roll")
@export var roll_speed: float = 7.5
@export var roll_duration_s: float = 0.45
@export var roll_iframes_start_s: float = 0.08
@export var roll_iframes_end_s: float = 0.35
@export var roll_steer_rate_deg: float = 160.0

@export_group("Ledge auto-jump")
## Minimum planar speed when leaving a ledge for an automatic jump.
@export var ledge_jump_min_speed: float = 4.0
@export var ledge_jump_velocity: float = 5.0
## How far ahead the landing probe searches.
@export var ledge_jump_max_distance: float = 3.5
