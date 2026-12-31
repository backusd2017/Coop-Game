class_name SynergyResolver
extends RefCounted
## Combines two spells into a synergy (ARCHITECTURE §12.2). New recipes are new files in
## data/synergies/; nothing here changes.

const RECIPE_DIR: String = "res://data/synergies/"

static var _recipes: Array[SynergyRecipe] = []


static func recipes() -> Array[SynergyRecipe]:
	if _recipes.is_empty():
		for file: String in DirAccess.get_files_at(RECIPE_DIR):
			# Exported games list resources as "name.tres.remap".
			var recipe: SynergyRecipe = load(RECIPE_DIR + file.trim_suffix(".remap")) as SynergyRecipe
			if recipe == null:
				push_error("SynergyResolver: '%s' is not a SynergyRecipe" % file)
			else:
				_recipes.append(recipe)
	return _recipes


## Recipe for two sets of tags in either order, or null.
static func find(tags_1: Array[StringName], tags_2: Array[StringName]) -> SynergyRecipe:
	for recipe: SynergyRecipe in recipes():
		if recipe.matches(tags_1, tags_2):
			return recipe
	return null


## Combines two spells if a recipe allows it. Returns true if a synergy happened.
static func try_resolve(a: SpellEntity, b: SpellEntity) -> bool:
	if a == b or a.is_finished or b.is_finished:
		return false
	var recipe: SynergyRecipe = find(a.spell.tags, b.spell.tags)
	if recipe == null or (recipe.require_different_casters and a.caster == b.caster):
		return false
	if recipe.link_range_m > 0.0 and a.global_position.distance_to(b.global_position) > recipe.link_range_m:
		return false
	var primer: SpellEntity = a if a.spell.tags.has(recipe.tag_a) else b
	var complement: SpellEntity = b if primer == a else a
	var result: SynergyResult = recipe.result_scene.instantiate() as SynergyResult
	assert(result != null, "Recipe '%s' has no SynergyResult scene" % recipe.id)
	# Physics callbacks can't add bodies directly, so the result arrives a moment later.
	_spawn.call_deferred(result, primer.get_parent(), primer, complement, recipe)
	primer.is_finished = true
	complement.is_finished = recipe.consume == SynergyRecipe.Consume.BOTH
	return true


## Tries the recipes that work over a distance, for a spell that was just cast.
static func link(entity: SpellEntity) -> void:
	for node: Node in entity.get_tree().get_nodes_in_group(&"spell_entities"):
		var other: SpellEntity = node as SpellEntity
		if other == null or other == entity or other.is_finished:
			continue
		var recipe: SynergyRecipe = find(entity.spell.tags, other.spell.tags)
		if recipe != null and recipe.link_range_m > 0.0 and try_resolve(entity, other):
			return


static func _spawn(result: SynergyResult, parent: Node, primer: SpellEntity,
		complement: SpellEntity, recipe: SynergyRecipe) -> void:
	if not is_instance_valid(parent) or not is_instance_valid(primer) or not is_instance_valid(complement):
		result.free()
		return
	parent.add_child(result)
	result.global_position = primer.global_position
	result.configure(primer, complement)
	var casters: Array[Node3D] = [primer.caster, complement.caster]
	Events.synergy_triggered.emit(recipe.id, primer.global_position, casters)
	Events.toast_requested.emit("%s!" % recipe.display_name, -1)
	for hero: Protagonist in [primer.caster, complement.caster]:
		if hero.is_human_controlled():
			InputManager.rumble(hero.controller_slot, 0.7, 0.5, 0.25)
	primer.finish_consumed(recipe.id)
	if recipe.consume == SynergyRecipe.Consume.BOTH:
		complement.finish_consumed(recipe.id)
