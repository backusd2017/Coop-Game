class_name PingMarker
extends MeshInstance3D
## Short-lived beacon both players can see ("look here"), placed by the co-op ping.

const LIFETIME_S: float = 3.0


## Drops a ping at [param point] in the shared world.
static func spawn(parent: Node, point: Vector3, color: Color) -> PingMarker:
	var marker: PingMarker = PingMarker.new()
	var beam: CylinderMesh = CylinderMesh.new()
	beam.top_radius = 0.08
	beam.bottom_radius = 0.22
	beam.height = 3.0
	marker.mesh = beam
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(color, 0.7)
	marker.material_override = material
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(marker)
	marker.global_position = point + Vector3.UP * 1.5
	var tween: Tween = marker.create_tween()
	tween.tween_interval(LIFETIME_S - 0.5)
	tween.tween_property(marker, ^"transparency", 1.0, 0.5)
	tween.tween_callback(marker.queue_free)
	return marker
