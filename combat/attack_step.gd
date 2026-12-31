class_name AttackStep
extends Resource
## One swing: timing, reach and damage (ARCHITECTURE §9.2). Animations stretch to fit it.

enum Phase { WINDUP, ACTIVE, RECOVERY, DONE }

@export var hook: StringName = &"attack_1"
@export var damage: int = 2
@export var windup_s: float = 0.1
@export var active_s: float = 0.12
@export var recovery_s: float = 0.28
## How long after the active window the next combo step may start.
@export var combo_window_s: float = 0.28
## Forward travel during wind-up and active time.
@export var lunge_m: float = 0.5
@export var hitbox_size: Vector3 = Vector3(1.6, 1.3, 1.5)
@export var hitbox_offset: Vector3 = Vector3(0.0, 1.0, -1.0)
## Above 0 the hitbox is a cylinder of this radius around the attacker instead of a box.
@export var spin_radius_m: float = 0.0
@export var knockback: float = 2.0
@export var stagger_power: float = 0.4


func total_s() -> float:
	return windup_s + active_s + recovery_s


func phase_at(time_s: float) -> Phase:
	if time_s < windup_s:
		return Phase.WINDUP
	if time_s < windup_s + active_s:
		return Phase.ACTIVE
	return Phase.RECOVERY if time_s < total_s() else Phase.DONE


## True while a buffered attack may continue the combo.
func can_chain(time_s: float) -> bool:
	var since_active: float = time_s - windup_s - active_s
	return since_active >= 0.0 and since_active <= combo_window_s


func lunge_speed() -> float:
	return lunge_m / maxf(windup_s + active_s, 0.01)


func make_shape() -> Shape3D:
	if spin_radius_m > 0.0:
		var cylinder: CylinderShape3D = CylinderShape3D.new()
		cylinder.radius = spin_radius_m
		cylinder.height = hitbox_size.y
		return cylinder
	var box: BoxShape3D = BoxShape3D.new()
	box.size = hitbox_size
	return box


func make_damage(source: Node3D, faction: DamageInfo.Faction) -> DamageInfo:
	var info: DamageInfo = DamageInfo.new()
	info.amount = damage
	info.source = source
	info.faction = faction
	info.stagger_power = stagger_power
	info.is_spin = spin_radius_m > 0.0
	return info
