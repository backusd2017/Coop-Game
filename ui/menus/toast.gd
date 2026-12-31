class_name Toast
extends Label
## Short global message at the bottom of the screen ("Player 2 joined as Sable").

const HOLD_S: float = 2.2
const FADE_S: float = 0.5
const BOTTOM_PX: float = 64.0
## Split screen: high enough to clear the left pane's spells and Dread jar.
const BOTTOM_COOP_PX: float = 170.0

var _tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_bottom = -BOTTOM_PX
	add_theme_font_size_override(&"font_size", 24)
	add_theme_color_override(&"font_outline_color", Color(0.08, 0.06, 0.1))
	add_theme_constant_override(&"outline_size", 8)
	modulate.a = 0.0


func show_toast(message: String, _slot: int = -1) -> void:
	text = message
	offset_bottom = -BOTTOM_COOP_PX if Session.is_coop() else -BOTTOM_PX
	offset_top = offset_bottom
	if _tween != null:
		_tween.kill()
	modulate.a = 1.0
	_tween = create_tween()
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_interval(HOLD_S)
	_tween.tween_property(self, ^"modulate:a", 0.0, FADE_S)
