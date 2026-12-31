class_name ProceduralAnimator
extends Node
## Clip-free stand-in animation for greybox (or unrigged) models.
##
## Drives the local transform of [member target] — the model node under ModelOffset — with
## bobs, leans, squashes and spins so movement reads clearly before any real animation exists.

const BOB_HEIGHT_M: float = 0.07
const LEAN_RAD: float = 0.14
const ROLL_PIVOT_HEIGHT_M: float = 0.75
const LAND_SQUASH_RECOVERY_PER_S: float = 4.0
const HAND_SHARPNESS: float = 40.0
## Where the shield hand goes while guarding (model space).
const GUARD_POSITION: Vector3 = Vector3(-0.05, 1.0, -0.5)

## The node whose local transform is animated.
var target: Node3D:
	set(value):
		target = value
		if target != null:
			# Animated every render frame, so it must not be physics-interpolated itself.
			target.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			_rest = target.transform

## Optional hand sockets, posed for swings and guarding.
var weapon_hand: Node3D
var shield_hand: Node3D:
	set(value):
		shield_hand = value
		if shield_hand != null:
			_shield_rest = shield_hand.position

var _rest: Transform3D = Transform3D.IDENTITY
var _hand_euler: Vector3 = GreyboxPose.HAND_REST
var _shield_rest: Vector3 = Vector3.ZERO
var _guard: float = 0.0
var _hook: StringName = &"idle"
var _hook_time: float = 0.0
var _hook_duration: float = 0.0
var _speed_ratio: float = 0.0
var _bob_phase: float = 0.0
var _clock: float = 0.0
var _land_squash: float = 0.0


func play(hook: StringName, duration_s: float = -1.0) -> void:
	if hook == &"land":
		_land_squash = 1.0
		return
	_hook = hook
	_hook_time = 0.0
	_hook_duration = duration_s if duration_s > 0.0 else 0.45


## 0 = standing still, 1 = full run speed.
func set_speed_ratio(ratio: float) -> void:
	_speed_ratio = clampf(ratio, 0.0, 1.5)


func _process(delta: float) -> void:
	if target == null:
		return
	_clock += delta
	_hook_time += delta
	_land_squash = move_toward(_land_squash, 0.0, LAND_SQUASH_RECOVERY_PER_S * delta)

	var pose: GreyboxPose = GreyboxPose.new()
	if not pose.apply_hook(_hook, clampf(_hook_time / _hook_duration, 0.0, 1.0), _hook_time):
		# Locomotion & idle: breathing, bob and forward lean scale with speed.
		var moving: float = clampf(_speed_ratio, 0.0, 1.0)
		_bob_phase += delta * lerpf(2.0, 11.5, moving)
		pose.offset.y = absf(sin(_bob_phase)) * BOB_HEIGHT_M * moving
		pose.pitch = -LEAN_RAD * moving
		pose.squash.y += 0.015 * sin(_clock * 2.2) * (1.0 - moving)

	pose.squash *= Vector3(1.0 + 0.1 * _land_squash, 1.0 - 0.2 * _land_squash, 1.0 + 0.1 * _land_squash)

	# Rotate around the body's centre (not the feet) so rolls look like rolls.
	var pivot: Vector3 = Vector3.UP * ROLL_PIVOT_HEIGHT_M
	var spin: Transform3D = Transform3D(
			Basis.from_euler(Vector3(pose.pitch, pose.yaw, pose.roll)), Vector3.ZERO)
	var around_pivot: Transform3D = (
			Transform3D(Basis.IDENTITY, pivot) * spin * Transform3D(Basis.IDENTITY, -pivot))
	target.transform = _rest * Transform3D(Basis.from_scale(pose.squash), pose.offset) * around_pivot
	_pose_hands(pose, delta)


## Eases the hand sockets toward the pose so swings start and end smoothly.
func _pose_hands(pose: GreyboxPose, delta: float) -> void:
	var weight: float = 1.0 - exp(-HAND_SHARPNESS * delta)
	if weapon_hand != null:
		_hand_euler = _hand_euler.lerp(pose.hand_r, weight)
		weapon_hand.basis = Basis.from_euler(_hand_euler)
	if shield_hand != null:
		_guard = lerpf(_guard, pose.guard, weight)
		shield_hand.position = _shield_rest.lerp(GUARD_POSITION, _guard)
		shield_hand.rotation.y = lerpf(PI * 0.5, 0.0, _guard)
