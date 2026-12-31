class_name BurstFx
extends MeshInstance3D
## Quick expanding, fading sphere for impacts and blasts.


static func spawn(parent: Node, point: Vector3, radius: float, color: Color, seconds: float = 0.35) -> void:
	var fx: BurstFx = BurstFx.new()
	fx.mesh = SphereMesh.new()
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(color, 0.55)
	fx.material_override = material
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	fx.scale = Vector3.ONE * 0.2
	parent.add_child(fx)
	fx.global_position = point
	var tween: Tween = fx.create_tween().set_parallel()
	tween.tween_property(fx, ^"scale", Vector3.ONE * radius * 2.0, seconds).set_ease(Tween.EASE_OUT)
	tween.tween_property(material, ^"albedo_color:a", 0.0, seconds)
	tween.chain().tween_callback(fx.queue_free)
