class_name HeroMagic
extends Node
## Ticks a hero's magical side: spell selection, Lumen, Dread and Veil sight, and reports the
## changes the rest of the game cares about (ARCHITECTURE §12–14).

const NEAR_LIGHT_M: float = 4.0
const DIRECT_SELECT: Array[StringName] = [&"spell_1", &"spell_2", &"spell_3"]

## Where the selected spell would land (for the aim marker).
var aim_preview: Vector3 = Vector3.ZERO

var _hero: Protagonist


func setup(hero: Protagonist) -> void:
	_hero = hero
	hero.lumen.setup(hero.data.max_lumen, hero.data.lumen_regen_per_s)
	hero.spells.setup(hero, hero.data.spells)
	hero.dread.tier_changed.connect(_on_tier_changed)
	hero.veil_vision.sight_changed.connect(_on_sight_changed)
	hero.downed.connect(hero.spells.dismiss_all)
	SceneManager.zone_change_started.connect(_on_zone_change_started)


func tick(delta: float) -> void:
	if _hero.is_downed():
		return
	_hero.spells.tick(delta)
	_hero.lumen.tick(delta, _is_near_light())
	var unmoored_damage: int = _hero.dread.tick(delta)
	if unmoored_damage > 0:
		_hero.combat.suffer(unmoored_damage)
	_select_spells()
	var spell: SpellData = _hero.spells.current()
	if spell != null and _hero.is_human_controlled():
		aim_preview = _hero.spells.ground_point(spell)


## Back to a fresh start (room reset).
func restore() -> void:
	_hero.spells.dismiss_all()
	_hero.veil_vision.clear()
	_hero.dread.clear()
	_hero.lumen.refill()


func _select_spells() -> void:
	if _hero.intent.consume(&"spell_next"):
		_hero.spells.cycle(1)
	if _hero.intent.consume(&"spell_prev"):
		_hero.spells.cycle(-1)
	for i: int in DIRECT_SELECT.size():
		if _hero.intent.consume(DIRECT_SELECT[i]):
			_hero.spells.select(i)


func _is_near_light() -> bool:
	if not _hero.lumen.enabled:
		return false
	for node: Node in get_tree().get_nodes_in_group(&"light_sources"):
		if (node as Node3D).global_position.distance_to(_hero.global_position) <= NEAR_LIGHT_M:
			return true
	return false


## Spells live in the zone, so end them properly before it goes away.
func _on_zone_change_started(_from_id: StringName, _to_id: StringName) -> void:
	_hero.spells.dismiss_all()


func _on_tier_changed(old_tier: int, new_tier: int) -> void:
	Events.dread_tier_changed.emit(_hero, old_tier, new_tier)


func _on_sight_changed(has_sight: bool) -> void:
	Events.veil_sight_changed.emit(_hero, has_sight)
