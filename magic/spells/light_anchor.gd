class_name LightAnchor
extends SpellEntity
## Glowing stake: lights the area, speeds up Lumen and steadies nearby Veil objects.


func _on_begin() -> void:
	add_to_group(&"light_sources")
