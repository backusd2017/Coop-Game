class_name ScreenFader
extends ColorRect
## Fades the whole screen to black and back (respawns; zone changes in Phase 4).


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.03, 0.02, 0.05)
	modulate.a = 0.0


## Await the returned tween's [signal Tween.finished].
func fade_to(alpha: float, seconds: float) -> Tween:
	var tween: Tween = create_tween()
	tween.tween_property(self, ^"modulate:a", alpha, seconds)
	return tween
