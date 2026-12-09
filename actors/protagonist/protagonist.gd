class_name Protagonist
extends CharacterBody3D
## A playable hero (Wren or Sable). Driven exclusively through [member intent], which either a
## human [PlayerController] or this hero's [CompanionBrain] writes (ARCHITECTURE §5–6).
##
## States (states/*.gd) call the movement helpers below; this script owns no state logic.

signal state_changed(state: StringName)

## Soft push between the two heroes (they don't collide physically).
const SEPARATION_RADIUS_M: float = 0.9
const SEPARATION_SPEED: float = 3.0
## Turn faster than turn_rate when reversing sharply so 180° turns don't feel sluggish.
const QUICK_TURN_ANGLE_RAD: float = 2.6

@export var data: CharacterData

var intent: CharacterIntent = CharacterIntent.new()
## Slot controlling this hero, or -1 when the AI companion drives it.
var controller_slot: int = -1
## True during roll i-frames (consumed by the Phase 2 damage pipeline).
var invulnerable: bool = false

var _exclude_self: Array[RID] = []

@onready var visual: VisualRoot = %VisualRoot
@onready var state_machine: StateMachine = %StateMachine
@onready var companion_brain: CompanionBrain = %CompanionBrain
@onready var ledge_probe: LedgeProbe = %LedgeProbe


func _ready() -> void:
	assert(data != null, "Protagonist '%s' has no CharacterData" % name)
	collision_layer = Layers.PHYS_PROTAGONIST
	collision_mask = Layers.MASK_PROTAGONIST_BODY
	_exclude_self = [get_rid()]
	visual.apply_greybox_material(data.greybox_material)
	state_machine.state_changed.connect(_on_state_changed)
	state_machine.setup(self)
	companion_brain.setup(self)
	set_controller(-1)


func _physics_process(delta: float) -> void:
	state_machine.physics_update(delta)
	visual.set_locomotion(planar_speed(), data.run_speed)


# --- Control -------------------------------------------------------------------------------------

## Hands this hero to [param slot] (≥ 0) or to its AI companion brain (-1).
func set_controller(slot: int) -> void:
	controller_slot = slot
	intent.clear()
	companion_brain.set_active(slot < 0)


func is_human_controlled() -> bool:
	return controller_slot >= 0


## Whether control may be swapped onto this hero (Phase 2: false while downed).
func can_take_control() -> bool:
	return true


func display_name() -> String:
	return data.display_name


func character_id() -> StringName:
	return data.id


## Moves instantly (spawns, regroup). Clears velocity and interpolation history.
func teleport(xform: Transform3D) -> void:
	global_transform = xform
	velocity = Vector3.ZERO
	reset_physics_interpolation()


# --- Movement helpers (used by states) -----------------------------------------------------------

func planar_velocity() -> Vector3:
	return Vector3(velocity.x, 0.0, velocity.z)


func planar_speed() -> float:
	return planar_velocity().length()


## Gameplay forward (−Z of the body), flattened.
func forward() -> Vector3:
	var f: Vector3 = -global_basis.z
	f.y = 0.0
	return f.normalized() if f.length_squared() > 0.0001 else Vector3.FORWARD


## Target ground speed for an analog stick deflection in 0..1.
func speed_for_input(magnitude: float) -> float:
	if magnitude <= 0.0:
		return 0.0
	if magnitude < data.run_threshold:
		return data.walk_speed * (magnitude / data.run_threshold)
	var t: float = (magnitude - data.run_threshold) / maxf(1.0 - data.run_threshold, 0.001)
	return lerpf(data.walk_speed, data.run_speed, clampf(t, 0.0, 1.0))


## Moves planar velocity toward [param target_velocity] at [param rate] m/s².
func accelerate_planar(target_velocity: Vector3, rate: float, delta: float) -> void:
	var planar: Vector3 = planar_velocity().move_toward(
			Vector3(target_velocity.x, 0.0, target_velocity.z), rate * delta)
	velocity.x = planar.x
	velocity.z = planar.z


func apply_gravity(delta: float) -> void:
	if is_on_floor() and velocity.y <= 0.0:
		velocity.y = -0.1  # keep floor contact without accumulating speed
		return
	velocity.y = maxf(velocity.y - data.gravity * delta, -data.max_fall_speed)


## Turns toward [param direction] at [param turn_rate_deg] °/s (faster for sharp reversals).
func face_towards(direction: Vector3, turn_rate_deg: float, delta: float) -> void:
	var flat: Vector3 = Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		return
	var target_yaw: float = atan2(-flat.x, -flat.z)
	var diff: float = wrapf(target_yaw - rotation.y, -PI, PI)
	var rate: float = deg_to_rad(turn_rate_deg)
	if absf(diff) > QUICK_TURN_ANGLE_RAD:
		rate *= 2.5
	rotation.y += clampf(diff, -rate * delta, rate * delta)


## Snaps facing to [param direction].
func face_instantly(direction: Vector3) -> void:
	var flat: Vector3 = Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() > 0.0001:
		rotation.y = atan2(-flat.x, -flat.z)


## move_and_slide plus the soft separation push between heroes.
func move_body() -> void:
	var push: Vector3 = _separation_push()
	velocity += push
	move_and_slide()
	velocity -= push


## True if running off the current edge should trigger an automatic jump.
func should_auto_jump() -> bool:
	return (planar_speed() >= data.ledge_jump_min_speed
			and ledge_probe.has_landing(planar_velocity(), data.ledge_jump_max_distance, _exclude_self))


## Ground point under [param point], for safe teleports.
func ground_below(point: Vector3) -> Vector3:
	return ledge_probe.ground_below(point, _exclude_self)


func _separation_push() -> Vector3:
	var push: Vector3 = Vector3.ZERO
	for node: Node in get_tree().get_nodes_in_group(&"protagonists"):
		if node == self:
			continue
		var offset: Vector3 = global_position - (node as Node3D).global_position
		offset.y = 0.0
		var distance: float = offset.length()
		if distance > 0.001 and distance < SEPARATION_RADIUS_M:
			push += offset / distance * (SEPARATION_RADIUS_M - distance) / SEPARATION_RADIUS_M * SEPARATION_SPEED
	return push


func _on_state_changed(_old_state: StringName, new_state: StringName) -> void:
	state_changed.emit(new_state)
