class_name Protagonist
extends CharacterBody3D
## A playable hero (Wren or Sable). Driven exclusively through [member intent], which either a
## human [PlayerController] or this hero's [CompanionBrain] writes (ARCHITECTURE §5–6).
##
## States (states/*.gd) call the movement helpers below; this script owns no state logic.

signal state_changed(state: StringName)
## Ran out of hearts / was revived by the partner.
signal downed
signal revived

## Soft push between the two heroes (they don't collide physically).
const SEPARATION_RADIUS_M: float = 0.9
const SEPARATION_SPEED: float = 3.0
## Turn faster than turn_rate when reversing sharply so 180° turns don't feel sluggish.
const QUICK_TURN_ANGLE_RAD: float = 2.6
## Surfaces steeper than this normal Y (≈ 80°) are walls, not slopes to slide on.
const MIN_SLOPE_NORMAL_Y: float = 0.17

@export var data: CharacterData

var intent: CharacterIntent = CharacterIntent.new()
## Slot controlling this hero, or -1 when the AI companion drives it.
var controller_slot: int = -1
## True during dodge i-frames.
var invulnerable: bool = false
## Extra velocity for this tick only (a partner's Tether Beam).
var external_velocity: Vector3 = Vector3.ZERO

var _exclude_self: Array[RID] = []

@onready var visual: VisualRoot = %VisualRoot
@onready var state_machine: StateMachine = %StateMachine
@onready var companion_brain: CompanionBrain = %CompanionBrain
@onready var ledge_probe: LedgeProbe = %LedgeProbe
@onready var nav_agent: NavigationAgent3D = %NavigationAgent3D
@onready var health: HealthComponent = %Health
@onready var hurtbox: Hurtbox = %Hurtbox
@onready var hitbox: Hitbox = %Hitbox
@onready var combat: HeroCombat = %Combat
@onready var lock_on: LockOnComponent = %LockOn
@onready var sensor: InteractionSensor = %InteractionSensor
@onready var revive_zone: ReviveZone = %ReviveZone
@onready var magic: HeroMagic = %Magic
@onready var lumen: LumenComponent = %Lumen
@onready var dread: DreadComponent = %Dread
@onready var spells: SpellCaster = %Spells
@onready var veil_vision: VeilVision = %VeilVision
@onready var veil_lantern: VeilLantern = %VeilLantern
@onready var cast_origin: Marker3D = $Markers/CastOrigin


func _ready() -> void:
	assert(data != null, "Protagonist '%s' has no CharacterData" % name)
	collision_layer = Layers.PHYS_PROTAGONIST
	collision_mask = Layers.MASK_PROTAGONIST_BODY
	_exclude_self = [get_rid()]
	visual.apply_greybox_material(data.greybox_material)
	combat.setup(self)
	lock_on.setup(self)
	revive_zone.setup(self)
	(%Reticle as LockOnReticle).setup(self)
	magic.setup(self)
	veil_lantern.setup(self)
	(%AimMarker as SpellAimMarker).setup(self)
	state_machine.state_changed.connect(_on_state_changed)
	state_machine.setup(self)
	companion_brain.setup(self)
	set_controller(-1)


func _physics_process(delta: float) -> void:
	if combat.tick(delta):
		return
	magic.tick(delta)
	lock_on.update(delta)
	sensor.update(self)
	state_machine.physics_update(delta)
	visual.set_locomotion(planar_speed(), data.run_speed)


# --- Control -------------------------------------------------------------------------------------

## Hands this hero to [param slot] (≥ 0) or to its AI companion brain (-1).
func set_controller(slot: int) -> void:
	controller_slot = slot
	intent.clear()
	lock_on.release()
	companion_brain.set_active(slot < 0)


func is_human_controlled() -> bool:
	return controller_slot >= 0


## Whether control may be swapped onto this hero.
func can_take_control() -> bool:
	return not is_downed()


func is_downed() -> bool:
	return state_machine.current_name() == &"Downed"


func revive() -> void:
	combat.revive()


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
	var push: Vector3 = _separation_push() + external_velocity
	external_velocity = Vector3.ZERO
	velocity += push
	move_and_slide()
	velocity -= push


## Normal of the too-steep-to-stand-on slope touched by the last [method move_body], or
## [constant Vector3.ZERO] if there is none.
func steep_slope_normal() -> Vector3:
	for i: int in get_slide_collision_count():
		var collision: KinematicCollision3D = get_slide_collision(i)
		for j: int in collision.get_collision_count():
			if _is_steep(collision.get_normal(j)):
				var surface: Vector3 = _surface_normal(collision.get_position(j), collision.get_normal(j))
				if _is_steep(surface):
					return surface
	return Vector3.ZERO


## True if the floor ends just ahead along [param heading] and a jump would reach the other side.
func has_jumpable_gap(heading: Vector3) -> bool:
	return ledge_probe.has_jumpable_gap(heading, _exclude_self)


## Ground point under [param point], for safe teleports.
func ground_below(point: Vector3) -> Vector3:
	return ledge_probe.ground_below(point, _exclude_self)


func _is_steep(normal: Vector3) -> bool:
	return normal.y > MIN_SLOPE_NORMAL_Y and normal.y < cos(floor_max_angle)


## The capsule's round bottom reports slanted normals on box edges and steps too, so look at the
## surface just behind the contact to tell a real slope from an edge.
func _surface_normal(contact: Vector3, contact_normal: Vector3) -> Vector3:
	var inward: Vector3 = -Vector3(contact_normal.x, 0.0, contact_normal.z).normalized() * 0.05
	var from: Vector3 = contact + inward + Vector3.UP * 0.3
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(
					from, from + Vector3.DOWN * 0.6, Layers.MASK_GROUND, _exclude_self))
	return hit[&"normal"] if not hit.is_empty() else Vector3.ZERO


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
