class_name SynergyRecipe
extends Resource
## Two spell tags that combine into something bigger (data/synergies/*.tres).

enum Consume { BOTH, PRIMER_ONLY }

@export var id: StringName = &""
@export var display_name: String = ""
## The primer's tag; the result appears at the primer.
@export var tag_a: StringName = &""
@export var tag_b: StringName = &""
@export var result_scene: PackedScene
@export var require_different_casters: bool = true
@export var consume: Consume = Consume.BOTH
## Above 0 the spells combine at up to this distance instead of having to touch.
@export var link_range_m: float = 0.0


## True if the tags match in either order.
func matches(tags_1: Array[StringName], tags_2: Array[StringName]) -> bool:
	return (tags_1.has(tag_a) and tags_2.has(tag_b)) or (tags_1.has(tag_b) and tags_2.has(tag_a))
