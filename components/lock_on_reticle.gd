class_name LockOnReticle
extends MeshInstance3D
## Floating chevron over a hero's lock-on target. Drawn on that hero's private render layer, so
## only the pane viewing the hero shows it (ARCHITECTURE §8).

const COLOR_HOSTILE: Color = Color(0.95, 0.25, 0.2)
const COLOR_NEUTRAL: Color = Color(1.0, 0.85, 0.3)
const BOB_M: float = 0.07
const SPIN_RAD_S: float = 2.5

var _hero: Protagonist
var _material: StandardMaterial3D
var _clock: float = 0.0


func setup(hero: Protagonist) -> void:
	_hero = hero
	layers = Layers.private_render_layer(hero.character_id())


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.2
	cone.bottom_radius = 0.0
	cone.height = 0.3
	cone.radial_segments = 4
	cone.rings = 1
	mesh = cone
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.no_depth_test = true
	material_override = _material
	visible = false


func _process(delta: float) -> void:
	var target: LockOnTarget = _hero.lock_on.target if _hero != null else null
	visible = target != null and _hero.is_human_controlled()
	if not visible:
		return
	_clock += delta
	_material.albedo_color = COLOR_HOSTILE if target.hostile else COLOR_NEUTRAL
	var bob: float = sin(_clock * 4.0) * BOB_M
	global_transform = Transform3D(Basis(Vector3.UP, _clock * SPIN_RAD_S),
			target.get_global_transform_interpolated().origin + Vector3.UP * (target.reticle_height + bob))
