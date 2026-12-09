class_name PlayerCamera
extends Node3D
## Third-person orbit rig for one pane (ARCHITECTURE §7). Lives inside its pane's SubViewport,
## NOT under the hero, and follows the hero's interpolated transform every render frame.
##
## Phase 1 modes: orbit, auto-recenter, reset, swap blend, layout profiles.
## Phase 2 adds LOCK_ON / PARALLEL; Phase 4 adds CINEMATIC.

## Height of the orbit pivot above the hero's feet.
const PIVOT_HEIGHT_M: float = 1.35
const PITCH_MIN_DEG: float = -60.0
const PITCH_MAX_DEG: float = 35.0
const DEFAULT_PITCH_DEG: float = -16.0
## Exponential follow sharpness (higher = tighter).
const FOLLOW_SHARPNESS: float = 14.0
const SWAP_BLEND_S: float = 0.35
const RESET_DURATION_S: float = 0.22
## Seconds without look input before the camera drifts back behind a moving hero.
const RECENTER_DELAY_S: float = 2.0
const RECENTER_RATE_RAD_S: float = 1.4
const SPRING_MARGIN_M: float = 0.2

## Per-layout lens & distance: [keep_aspect, fov_deg, distance multiplier].
const LAYOUT_PROFILES: Dictionary[SplitLayout.Layout, Array] = {
	SplitLayout.Layout.SOLO: [Camera3D.KEEP_HEIGHT, 70.0, 1.0],
	SplitLayout.Layout.SIDE_BY_SIDE: [Camera3D.KEEP_HEIGHT, 74.0, 1.12],
	SplitLayout.Layout.STACKED: [Camera3D.KEEP_WIDTH, 96.0, 0.95],
}

@export var base_distance_m: float = 4.6

## Supplies look input. Null = no input (cinematics, tests).
var controller: PlayerController
var target: Node3D

var _yaw: float = 0.0
var _pitch: float = deg_to_rad(DEFAULT_PITCH_DEG)
var _distance_mult: float = 1.0
var _blend_from: Vector3 = Vector3.ZERO
var _blend_t: float = 1.0
var _idle_look_time: float = 0.0
var _reset_t: float = 1.0
var _reset_from_yaw: float = 0.0
var _reset_to_yaw: float = 0.0
var _reset_from_pitch: float = 0.0

@onready var _yaw_node: Node3D = $Yaw
@onready var _pitch_node: Node3D = $Yaw/Pitch
@onready var _arm: SpringArm3D = $Yaw/Pitch/SpringArm3D
@onready var camera: Camera3D = $Yaw/Pitch/SpringArm3D/Camera3D


func _ready() -> void:
	# Moved every render frame from interpolated targets, so not interpolated itself.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_arm.collision_mask = Layers.MASK_CAMERA
	_arm.margin = SPRING_MARGIN_M
	apply_layout(SplitLayout.Layout.SOLO)
	_apply_rotation()


func _process(delta: float) -> void:
	if target == null:
		return
	_handle_input(delta)
	_follow(delta)
	_apply_rotation()


## Follows [param new_target]. [param blend] eases over SWAP_BLEND_S instead of cutting.
func set_target(new_target: Node3D, blend: bool) -> void:
	var had_target: bool = target != null
	target = new_target
	if target == null:
		return
	if blend and had_target:
		_blend_from = global_position
		_blend_t = 0.0
	else:
		snap_behind()


## Cuts to directly behind the target at default pitch.
func snap_behind() -> void:
	if target == null:
		return
	global_position = _pivot_position()
	_yaw = target.global_rotation.y
	_pitch = deg_to_rad(DEFAULT_PITCH_DEG)
	_blend_t = 1.0
	_reset_t = 1.0
	_apply_rotation()
	reset_physics_interpolation()


## Basis containing only the camera yaw — PlayerController maps stick input through it.
func get_planar_basis() -> Basis:
	return Basis(Vector3.UP, _yaw)


func apply_layout(layout: SplitLayout.Layout) -> void:
	var profile: Array = LAYOUT_PROFILES[layout]
	camera.keep_aspect = profile[0]
	camera.fov = profile[1]
	_distance_mult = profile[2]
	_arm.spring_length = base_distance_m * _distance_mult


func _handle_input(delta: float) -> void:
	var look: Vector2 = controller.get_look_input(delta) if controller != null else Vector2.ZERO
	if look.length_squared() > 0.0:
		_yaw -= deg_to_rad(look.x)
		_pitch -= deg_to_rad(look.y)
		_idle_look_time = 0.0
		_reset_t = 1.0  # manual input cancels a reset in progress
	else:
		_idle_look_time += delta
	if controller != null and controller.is_camera_reset_just_pressed():
		_reset_from_yaw = _yaw
		_reset_to_yaw = target.global_rotation.y
		_reset_from_pitch = _pitch
		_reset_t = 0.0
	if _reset_t < 1.0:
		_reset_t = minf(_reset_t + delta / RESET_DURATION_S, 1.0)
		var e: float = smoothstep(0.0, 1.0, _reset_t)
		_yaw = lerp_angle(_reset_from_yaw, _reset_to_yaw, e)
		_pitch = lerpf(_reset_from_pitch, deg_to_rad(DEFAULT_PITCH_DEG), e)
	elif _idle_look_time > RECENTER_DELAY_S:
		_auto_recenter(delta)
	_pitch = clampf(_pitch, deg_to_rad(PITCH_MIN_DEG), deg_to_rad(PITCH_MAX_DEG))


func _auto_recenter(delta: float) -> void:
	var body: CharacterBody3D = target as CharacterBody3D
	if body == null:
		return
	var planar: Vector3 = Vector3(body.velocity.x, 0.0, body.velocity.z)
	var speed: float = planar.length()
	if speed < 1.0:
		return
	var behind_yaw: float = atan2(-planar.x, -planar.z)
	var rate: float = RECENTER_RATE_RAD_S * clampf(speed / 5.5, 0.0, 1.0)
	_yaw = rotate_toward(_yaw, behind_yaw, rate * delta)


func _follow(delta: float) -> void:
	var pivot: Vector3 = _pivot_position()
	if _blend_t < 1.0:
		_blend_t = minf(_blend_t + delta / SWAP_BLEND_S, 1.0)
		global_position = _blend_from.lerp(pivot, smoothstep(0.0, 1.0, _blend_t))
	else:
		global_position = global_position.lerp(pivot, 1.0 - exp(-FOLLOW_SHARPNESS * delta))


func _pivot_position() -> Vector3:
	return target.get_global_transform_interpolated().origin + Vector3.UP * PIVOT_HEIGHT_M


func _apply_rotation() -> void:
	_yaw = wrapf(_yaw, -PI, PI)
	_yaw_node.rotation = Vector3(0.0, _yaw, 0.0)
	_pitch_node.rotation = Vector3(_pitch, 0.0, 0.0)
