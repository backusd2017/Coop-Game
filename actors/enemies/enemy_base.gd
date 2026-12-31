class_name EnemyBase
extends CharacterBody3D
## Shared enemy body: senses, health, being hit, and a state machine that telegraphs every attack
## (ARCHITECTURE §11). Specific enemies are inherited scenes with their own [EnemyData].

signal state_changed(state: StringName)

const COLOR_HURT: Color = Color(1.0, 0.95, 0.9)
const COLOR_BURN: Color = Color(1.0, 0.45, 0.1)
const GRAVITY: float = 22.0
const KNOCKBACK_FRICTION: float = 14.0

@export var data: EnemyData

## Hero this enemy is fighting, or null.
var target: Protagonist
var home: Transform3D
var status: EnemyStatus = EnemyStatus.new()
## Extra velocity for this tick only (Gravity Pull, Tether Beam).
var external_velocity: Vector3 = Vector3.ZERO
## Being thrown by a Comet Sling, which moves it instead.
var is_flung: bool = false

var _hit_stop: float = 0.0

@onready var visual: VisualRoot = %VisualRoot
@onready var state_machine: StateMachine = %StateMachine
@onready var health: HealthComponent = %Health
@onready var hurtbox: Hurtbox = %Hurtbox
@onready var hitbox: Hitbox = %Hitbox
@onready var lock_on_target: LockOnTarget = %LockOnTarget
@onready var perception: PerceptionComponent = %Perception
@onready var nav_agent: NavigationAgent3D = %NavigationAgent3D
@onready var _shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	assert(data != null, "Enemy '%s' has no EnemyData" % name)
	add_to_group(&"enemies")
	collision_layer = Layers.PHYS_ENEMY
	collision_mask = Layers.MASK_ENEMY_BODY
	home = global_transform
	health.setup(data.max_health)
	perception.sight_range_m = data.sight_range_m
	perception.sight_cone_deg = data.sight_cone_deg
	perception.hearing_radius_m = data.hearing_radius_m
	hurtbox.resolver = _resolve_hit
	hitbox.hit_landed.connect(_on_hit_landed)
	visual.apply_greybox_material(data.greybox_material)
	state_machine.state_changed.connect(_on_state_changed)
	state_machine.setup(self)


func _physics_process(delta: float) -> void:
	if _hit_stop > 0.0:
		_hit_stop -= delta
		if _hit_stop <= 0.0:
			visual.set_frozen(false)
		return
	if status.tick(delta) > 0 and not is_dead():
		_take_burn()
	if is_flung:
		return
	if target != null and target.is_downed():
		target = null
	state_machine.physics_update(delta)
	visual.set_locomotion(Vector2(velocity.x, velocity.z).length(), maxf(data.move_speed, 0.1))


## Living enemies within [param radius] of [param point].
static func within(tree: SceneTree, point: Vector3, radius: float) -> Array[EnemyBase]:
	var out: Array[EnemyBase] = []
	for node: Node in tree.get_nodes_in_group(&"enemies"):
		var enemy: EnemyBase = node as EnemyBase
		if enemy != null and not enemy.is_dead() and enemy.global_position.distance_to(point) <= radius:
			out.append(enemy)
	return out


func is_dead() -> bool:
	return health.is_dead()


## True while it is awake and fighting someone.
func is_engaged() -> bool:
	return target != null and not is_dead()


## True from the start of a telegraph until the swing is over.
func is_threatening() -> bool:
	return state_machine.current_name() in [&"Telegraph", &"Attack"]


func forward() -> Vector3:
	return Vector3(-global_basis.z.x, 0.0, -global_basis.z.z).normalized()


func distance_to(point: Vector3) -> float:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length()


func face_towards(direction: Vector3, delta: float) -> void:
	if Vector2(direction.x, direction.z).length_squared() < 0.0001:
		return
	rotation.y = rotate_toward(
			rotation.y, atan2(-direction.x, -direction.z), deg_to_rad(data.turn_rate_deg) * delta)


## Applies planar motion toward [param planar] plus gravity.
func move_body(planar: Vector3, delta: float, acceleration: float = KNOCKBACK_FRICTION) -> void:
	var flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z).move_toward(
			planar * status.speed_mult, acceleration * delta)
	velocity = Vector3(flat.x, -0.1 if is_on_floor() else velocity.y - GRAVITY * delta, flat.z)
	if data.stationary:
		velocity.x = 0.0
		velocity.z = 0.0
		external_velocity = Vector3.ZERO
	velocity += external_velocity
	move_and_slide()
	velocity -= external_velocity
	external_velocity = Vector3.ZERO


## Turns the enemy on (alive) or off (defeated, waiting to respawn or vanish).
func set_alive(alive: bool) -> void:
	hurtbox.enabled = alive
	lock_on_target.enabled = alive
	_shape.set_deferred(&"disabled", not alive)


## Debug F7.
func kill() -> void:
	if not is_dead():
		health.current = 0
		state_machine.transition_to(&"Dead")


func _resolve_hit(info: DamageInfo) -> DamageInfo.Result:
	if is_dead():
		return DamageInfo.Result.IGNORED
	info.amount = roundi(info.amount * data.weaknesses.get(info.type, 1.0))
	health.apply_damage(info)
	visual.flash(COLOR_HURT, 0.2)
	_freeze()
	var attacker: Protagonist = info.source as Protagonist
	if attacker != null:
		target = attacker
	velocity += info.knockback
	if is_dead():
		state_machine.transition_to(&"Dead")
	elif info.stagger_power >= data.poise:
		state_machine.transition_to(&"Stagger", {&"duration": data.stagger_s})
	elif state_machine.current_name() == &"Idle":
		state_machine.transition_to(&"Alert")
	return DamageInfo.Result.HIT


func _take_burn() -> void:
	var info: DamageInfo = DamageInfo.new()
	info.amount = 1
	info.type = DamageInfo.DamageType.FIRE
	health.apply_damage(info)
	visual.flash(COLOR_BURN, 0.4)
	if is_dead():
		state_machine.transition_to(&"Dead")


func _on_hit_landed(_hurtbox: Hurtbox, info: DamageInfo) -> void:
	_freeze()
	if info.result == DamageInfo.Result.PARRIED:
		state_machine.transition_to(&"Stagger", {&"duration": CombatRules.PARRY_STAGGER_S})


func _freeze() -> void:
	_hit_stop = CombatRules.HIT_STOP_S
	visual.set_frozen(true)


func _on_state_changed(_old_state: StringName, new_state: StringName) -> void:
	state_changed.emit(new_state)
