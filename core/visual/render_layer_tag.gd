class_name RenderLayerTag
extends Node3D
## Puts everything under it on a special render layer, with the shadow and GI rules that keep it
## from leaking to cameras that can't see it (ARCHITECTURE §14).

@export_flags_3d_render var render_layers: int = Layers.RENDER_UNSEEN


func _ready() -> void:
	apply(self, render_layers)


## Applies [param mask] to every visual under [param root].
static func apply(root: Node, mask: int) -> void:
	var leaks_possible: bool = (mask & ~Layers.RENDER_STORYBOOK) != 0
	for node: Node in root.find_children("*", "VisualInstance3D", true, false):
		var instance: VisualInstance3D = node as VisualInstance3D
		instance.layers = mask
		var geometry: GeometryInstance3D = instance as GeometryInstance3D
		if leaks_possible and geometry != null:
			geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			geometry.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
