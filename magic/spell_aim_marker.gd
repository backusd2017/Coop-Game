class_name SpellAimMarker
extends MeshInstance3D
## Ring on the ground showing where the selected spell would land. Private to the hero's player.

var _hero: Protagonist
var _material: StandardMaterial3D


func setup(hero: Protagonist) -> void:
	_hero = hero
	layers = Layers.private_render_layer(hero.character_id())


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.24
	ring.outer_radius = 0.32
	mesh = ring
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material_override = _material


func _process(_delta: float) -> void:
	var spell: SpellData = _hero.spells.current() if _hero != null else null
	visible = (spell != null and spell.ground_targeted and spell.max_range_m > 0.0 and _hero.is_human_controlled()
			and not _hero.is_downed() and not _hero.lock_on.is_engaged())
	if visible:
		global_position = _hero.magic.aim_preview + Vector3.UP * 0.05
		_material.albedo_color = Color(spell.color, 0.55)
