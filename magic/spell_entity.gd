class_name SpellEntity
extends Area3D
## A spell in the world. Two spells that meet are offered to [SynergyResolver]; some recipes also
## link over a distance (ARCHITECTURE §12). Subclasses override [method _on_begin],
## [method _tick] and [method _on_end].

signal expired
signal consumed(recipe_id: StringName)

@export var lifetime_s: float = 8.0

var spell: SpellData
var caster: Protagonist
var power: float = 1.0
var age: float = 0.0
var is_finished: bool = false


func _ready() -> void:
	add_to_group(&"spell_entities")
	process_physics_priority = 10
	collision_layer = Layers.PHYS_SPELL
	collision_mask = Layers.PHYS_SPELL
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	if is_finished:
		return
	age += delta
	_tick(delta)
	if age >= lifetime_s and not is_finished:
		expire()


## Called by [SpellCaster] before the entity enters the tree.
func prepare(new_spell: SpellData, new_caster: Protagonist, new_power: float) -> void:
	spell = new_spell
	caster = new_caster
	power = new_power


## Called by [SpellCaster] once the entity is in place.
func begin() -> void:
	_on_begin()
	SynergyResolver.link(self)


## Ran out, was replaced or was let go.
func expire() -> void:
	if not is_finished:
		expired.emit()
		_finish()


## Used up by a synergy. [SynergyResolver] marks it finished first, then calls this once the
## result exists.
func finish_consumed(recipe_id: StringName) -> void:
	consumed.emit(recipe_id)
	_finish()


## Where a partner should aim to combine with this spell.
func focus_point() -> Vector3:
	return global_position


## Living enemies within [param radius] of this spell.
func enemies_within(radius: float) -> Array[EnemyBase]:
	return EnemyBase.within(get_tree(), global_position, radius)


## Loose objects light enough for spells to move.
func objects_within(radius: float) -> Array[RigidBody3D]:
	var out: Array[RigidBody3D] = []
	for node: Node in get_tree().get_nodes_in_group(&"tetherable"):
		var body: RigidBody3D = node as RigidBody3D
		if body != null and body.global_position.distance_to(global_position) <= radius:
			out.append(body)
	return out


func _on_begin() -> void:
	pass


func _tick(_delta: float) -> void:
	pass


func _on_end() -> void:
	pass


func _finish() -> void:
	is_finished = true
	_on_end()
	queue_free()


func _on_area_entered(area: Area3D) -> void:
	var other: SpellEntity = area as SpellEntity
	if other != null:
		SynergyResolver.try_resolve(self, other)
