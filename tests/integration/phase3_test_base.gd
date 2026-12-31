extends "res://tests/integration/phase1_test_base.gd"
## Shared setup for the Phase 3 tests: boots the magic test room.

var dummy: EnemyBase
var sparring: EnemyBase
var crate: RigidBody3D
var _last_cast: SpellEntity


func before_each() -> void:
	zone_path = "res://tests/scenes/test_room_phase3.tscn"
	await super()
	var zone: Zone = SceneManager.current_zone
	dummy = zone.get_node(^"Actors/Dummy") as EnemyBase
	sparring = zone.get_node(^"Actors/Sparring") as EnemyBase
	crate = zone.get_node(^"Props/CrateA") as RigidBody3D
	for hero: Protagonist in Session.party:
		hero.spells.spell_cast.connect(_on_spell_cast)


## Takes both heroes off their drivers so a test can write their intents itself.
func _puppets() -> void:
	Session.controllers[0].set_physics_process(false)
	for hero: Protagonist in Session.party:
		hero.companion_brain.set_active(false)
		hero.intent.clear()


func _select(hero: Protagonist, id: StringName) -> SpellData:
	for i: int in hero.spells.spells.size():
		if hero.spells.spells[i].id == id:
			hero.spells.select(i)
			return hero.spells.spells[i]
	fail_test("%s doesn't know %s" % [hero.display_name(), id])
	return null


## Casts [param id] at [param aim] and returns what it made (null if nothing came out).
func _cast(hero: Protagonist, id: StringName, aim: Vector3) -> SpellEntity:
	_select(hero, id)
	_last_cast = null
	hero.intent.aim_point = aim
	hero.intent.set_held(&"cast_spell", true)
	await _until(func() -> bool: return _last_cast != null, 40)
	if not hero.spells.current().channeled:
		hero.intent.set_held(&"cast_spell", false)
	return _last_cast


func _on_spell_cast(_spell: SpellData, entity: SpellEntity) -> void:
	_last_cast = entity


## For _until: true once [param node] has been freed.
func _gone(node: Node) -> Callable:
	var id: int = node.get_instance_id()
	return func() -> bool: return not is_instance_id_valid(id)


func _find(group: StringName) -> Node:
	return get_tree().get_first_node_in_group(group)


func _bridge() -> RealityBridge:
	for node: Node in SceneManager.current_zone.get_children():
		if node is RealityBridge:
			return node as RealityBridge
	return null


func _floor_at(point: Vector3) -> bool:
	return not wren.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			point + Vector3.UP, point + Vector3.DOWN, Layers.MASK_GROUND)).is_empty()
