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

## The node whose local transform is animated.
var target: Node3D:
	set(value):
		target = value
		if target != null:
			# Animated every render frame, so it must not be physics-interpolated itself.
			target.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			_rest = target.transform

var _rest: Transform3D = Transform3D.IDENTITY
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

	var offset: Vector3 = Vector3.ZERO
	var pitch: float = 0.0
	var squash: Vector3 = Vector3.ONE

	match _hook:
		&"roll", &"sidehop_l", &"sidehop_r", &"backflip":
			var t: float = clampf(_hook_time / _hook_duration, 0.0, 1.0)
			pitch = -TAU * smoothstep(0.0, 1.0, t)
			squash = Vector3(1.05, 0.9, 1.05)
		&"fall", &"jump":
			squash = Vector3(0.94, 1.08, 0.94)
			pitch = -0.1
		&"slide":
			squash = Vector3(1.05, 0.9, 1.05)
			pitch = -0.3
		_:
			# Locomotion & idle: breathing, bob and forward lean scale with speed.
			_bob_phase += delta * lerpf(2.0, 11.5, clampf(_speed_ratio, 0.0, 1.0))
			offset.y = absf(sin(_bob_phase)) * BOB_HEIGHT_M * clampf(_speed_ratio, 0.0, 1.0)
			pitch = -LEAN_RAD * clampf(_speed_ratio, 0.0, 1.0)
			squash.y += 0.015 * sin(_clock * 2.2) * (1.0 - clampf(_speed_ratio, 0.0, 1.0))

	squash.y *= 1.0 - 0.2 * _land_squash
	squash.x *= 1.0 + 0.1 * _land_squash
	squash.z *= 1.0 + 0.1 * _land_squash

	# Rotate around the body's centre (not the feet) so rolls look like rolls.
	var pivot: Vector3 = Vector3.UP * ROLL_PIVOT_HEIGHT_M
	var spin: Transform3D = Transform3D(Basis(Vector3.RIGHT, pitch), Vector3.ZERO)
	var around_pivot: Transform3D = (
			Transform3D(Basis.IDENTITY, pivot) * spin * Transform3D(Basis.IDENTITY, -pivot))
	var scaled: Transform3D = Transform3D(Basis.from_scale(squash), offset)
	target.transform = _rest * scaled * around_pivot
