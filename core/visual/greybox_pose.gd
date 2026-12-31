class_name GreyboxPose
extends RefCounted
## One frame of the clip-free stand-in animation: body offset/lean/spin plus hand rotation, so
## swings and guards read clearly on greybox models. Used by [ProceduralAnimator].

## Weapons extend along −Z of the hand; at rest the tip points up and forward.
const HAND_REST: Vector3 = Vector3(0.9, 0.0, 0.0)

var offset: Vector3 = Vector3.ZERO
var pitch: float = 0.0
var yaw: float = 0.0
var roll: float = 0.0
var squash: Vector3 = Vector3.ONE
## Euler rotation of the weapon hand.
var hand_r: Vector3 = HAND_REST
## 0 = shield at the side, 1 = held in front.
var guard: float = 0.0


## Fills the pose for an action hook. [param t] is 0..1 through the hook, [param time] is seconds
## since it began. Returns false for hooks that use plain locomotion instead.
func apply_hook(hook: StringName, t: float, time: float) -> bool:
	match hook:
		&"roll":
			pitch = -TAU * smoothstep(0.0, 1.0, t)
			squash = Vector3(1.05, 0.9, 1.05)
		&"backflip":
			pitch = TAU * smoothstep(0.0, 1.0, t)
		&"sidehop_l":
			roll = 0.35 * sin(t * PI)
		&"sidehop_r":
			roll = -0.35 * sin(t * PI)
		&"fall", &"jump":
			squash = Vector3(0.94, 1.08, 0.94)
			pitch = -0.1
		&"slide":
			squash = Vector3(1.05, 0.9, 1.05)
			pitch = -0.3
		&"attack_1":
			_sweep(t, -1.9, 1.7)
		&"attack_2":
			_sweep(t, 1.7, -1.9)
		&"attack_3", &"attack":
			var chop: float = smoothstep(0.15, 0.45, t)
			hand_r = Vector3(lerpf(2.3, -0.7, chop), 0.0, 0.0)
			pitch = lerpf(0.2, -0.35, chop) * (1.0 - smoothstep(0.7, 1.0, t))
		&"spin_attack":
			hand_r = Vector3(0.0, 0.0, 0.0)
			yaw = TAU * smoothstep(0.0, 0.7, t)
		&"charge_loop":
			hand_r = Vector3(0.1, -2.2 + 0.05 * sin(time * 30.0), 0.0)
			yaw = -0.3
		&"shield_hold":
			guard = 1.0
			squash = Vector3(1.03, 0.95, 1.03)
		&"shield_impact":
			guard = 1.0
			pitch = 0.2 * (1.0 - t)
		&"parry":
			guard = 1.0
			yaw = -0.9 * sin(t * PI)
		&"cast_point", &"cast_release":
			hand_r = Vector3(lerpf(1.6, 0.0, smoothstep(0.3, 0.6, t)), 0.0, 0.0)
			pitch = lerpf(0.15, -0.12, smoothstep(0.3, 0.6, t))
		&"cast_channel":
			hand_r = Vector3(0.05 * sin(time * 12.0), 0.0, 0.0)
			pitch = -0.08
		&"hurt", &"knockback", &"stagger":
			pitch = 0.35 * (1.0 - t)
			roll = 0.2 * sin(time * 28.0) * (1.0 - t)
		&"downed", &"death":
			var fallen: float = smoothstep(0.0, 1.0, minf(time / 0.35, 1.0))
			pitch = PI * 0.5 * fallen
			offset.y = -0.42 * fallen
		&"telegraph":
			hand_r = Vector3(2.3 + 0.08 * sin(time * 34.0), 0.0, 0.0)
			pitch = 0.18
		&"recover":
			pitch = -0.3
			hand_r = Vector3(-0.8, 0.0, 0.0)
		&"alert":
			offset.y = 0.25 * sin(minf(time / 0.3, 1.0) * PI)
		&"interact":
			pitch = -0.4
		_:
			return false
	return true


func _sweep(t: float, from_yaw: float, to_yaw: float) -> void:
	var swing: float = smoothstep(0.1, 0.5, t)
	hand_r = Vector3(0.05, lerpf(from_yaw, to_yaw, swing), 0.0)
	yaw = lerpf(from_yaw, to_yaw, swing) * 0.2 * (1.0 - smoothstep(0.6, 1.0, t))
	pitch = -0.1
