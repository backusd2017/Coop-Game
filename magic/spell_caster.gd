class_name SpellCaster
extends Node
## A hero's spellbook: selection, cooldowns, costs, aiming and spawning (ARCHITECTURE §12.1).

signal spell_cast(spell: SpellData, entity: SpellEntity)
signal cast_failed(spell: SpellData, reason: StringName)
signal selection_changed(spell: SpellData)

## Step used to look for solid ground when aiming over a drop.
const GROUND_SEARCH_STEP_M: float = 0.5

var spells: Array[SpellData] = []
var selected: int = 0

var _hero: Protagonist
var _cooldowns: Dictionary[StringName, float] = {}
## Latest entity of each spell; recasting replaces it.
var _active: Dictionary[StringName, SpellEntity] = {}


func setup(hero: Protagonist, known_spells: Array[SpellData]) -> void:
	_hero = hero
	spells = known_spells


func tick(delta: float) -> void:
	for id: StringName in _cooldowns:
		_cooldowns[id] = maxf(_cooldowns[id] - delta, 0.0)


func current() -> SpellData:
	return spells[selected] if selected < spells.size() else null


func select(index: int) -> void:
	if index == selected or index < 0 or index >= spells.size():
		return
	selected = index
	selection_changed.emit(current())


func cycle(step: int) -> void:
	if not spells.is_empty():
		select(posmod(selected + step, spells.size()))


## Seconds until [param spell] can be cast again.
func cooldown_left(spell: SpellData) -> float:
	return _cooldowns.get(spell.id, 0.0)


## Why [param spell] can't be cast now: &"cooldown", &"lumen", or &"" if it can.
func failure_reason(spell: SpellData) -> StringName:
	if cooldown_left(spell) > 0.0:
		return &"cooldown"
	if spell.lumen_cost > 0.0 and _hero.lumen.value < spell.lumen_cost:
		return &"lumen"
	return &""


## The selected spell if it can be cast now; otherwise reports why not and returns null.
func try_begin() -> SpellData:
	var spell: SpellData = current()
	if spell == null:
		return null
	var reason: StringName = failure_reason(spell)
	if reason != &"":
		cast_failed.emit(spell, reason)
		return null
	return spell


## Pays for [param spell] and spawns it. Null if it can no longer be paid for.
func release(spell: SpellData) -> SpellEntity:
	if not _hero.lumen.spend(spell.lumen_cost):
		cast_failed.emit(spell, &"lumen")
		return null
	# Power comes from the Dread the hero already carried, not from this cast's own gain.
	var power: float = _hero.dread.power()
	_hero.dread.add(spell.dread_gain)
	_cooldowns[spell.id] = spell.cooldown_s
	var previous: SpellEntity = active_entity(spell)
	if previous != null:
		previous.expire()
	var entity: SpellEntity = spell.entity_scene.instantiate() as SpellEntity
	assert(entity != null, "Spell '%s' has no SpellEntity scene" % spell.id)
	entity.prepare(spell, _hero, power)
	SceneManager.current_zone.add_child(entity)
	entity.global_position = (
			ground_point(spell) if spell.ground_targeted else _hero.cast_origin.global_position)
	entity.reset_physics_interpolation()
	_active[spell.id] = entity
	entity.begin()
	spell_cast.emit(spell, entity)
	return entity


## The living entity of [param spell] cast by this hero, or null.
func active_entity(spell: SpellData) -> SpellEntity:
	var entity: Variant = _active.get(spell.id)
	if not is_instance_valid(entity) or (entity as SpellEntity).is_finished:
		return null
	return entity as SpellEntity


## Ends everything this hero has cast (going down, room reset).
func dismiss_all() -> void:
	for spell: SpellData in spells:
		var entity: SpellEntity = active_entity(spell)
		if entity != null:
			entity.expire()


## Where a ground-targeted [param spell] would land: the aim point limited to its range, pulled
## back to the last solid ground if that is over a drop.
func ground_point(spell: SpellData) -> Vector3:
	var origin: Vector3 = _hero.global_position
	var offset: Vector3 = _hero.intent.aim_point - origin
	var height: float = offset.y
	offset.y = 0.0
	var distance: float = minf(offset.length(), spell.max_range_m)
	var direction: Vector3 = offset.normalized()
	while distance > 0.0:
		var ground: Dictionary = _ground_at(origin + direction * distance + Vector3.UP * maxf(height, 0.0))
		if not ground.is_empty():
			return ground[&"position"]
		distance -= GROUND_SEARCH_STEP_M
	return origin


func _ground_at(point: Vector3) -> Dictionary:
	return _hero.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			point + Vector3.UP * 0.5, point + Vector3.DOWN * 4.0, Layers.MASK_GROUND))
