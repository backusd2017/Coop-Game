class_name CommandWheelView
extends Control
## Draws the companion command wheel while it is open.

const RADIUS_PX: float = 130.0
const BADGE_PX: float = 58.0
const COLOR_IDLE: Color = Color(0.1, 0.07, 0.14, 0.85)
const COLOR_PICKED: Color = Color(0.85, 0.6, 0.2, 0.95)

var commands: CompanionCommandInput


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false


func _process(_delta: float) -> void:
	visible = commands != null and commands.is_open
	if visible:
		queue_redraw()


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var font: Font = get_theme_default_font()
	var count: int = CompanionCommandInput.COMMANDS.size()
	for i: int in count:
		var at: Vector2 = center + CommandWheel.direction_of(i, count) * RADIUS_PX
		draw_circle(at, BADGE_PX, COLOR_PICKED if i == commands.selection else COLOR_IDLE)
		draw_string(font, at + Vector2(-BADGE_PX, 7.0), CompanionCommandInput.LABELS[i],
				HORIZONTAL_ALIGNMENT_CENTER, BADGE_PX * 2.0, 19)
		var companion: Protagonist = Session.get_companion()
		if CompanionCommandInput.COMMANDS[i] == &"prime" and companion != null:
			draw_string(font, at + Vector2(-BADGE_PX, 26.0), companion.companion_brain.prime_spell_name(),
					HORIZONTAL_ALIGNMENT_CENTER, BADGE_PX * 2.0, 13)
