class_name HeartRow
extends Control
## Draws health as hearts, each worth four quarter-hearts.

const HEART_PX: float = 30.0
const GAP_PX: float = 5.0
const COLOR_FULL: Color = Color(0.92, 0.22, 0.28)
const COLOR_EMPTY: Color = Color(0.12, 0.08, 0.14, 0.75)
const COLOR_OUTLINE: Color = Color(0.08, 0.05, 0.1)

## Size multiplier (the partner's row is smaller).
var heart_scale: float = 1.0

var _current: int = 0
var _maximum: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_health(current: int, maximum: int) -> void:
	if current == _current and maximum == _maximum:
		return
	_current = current
	_maximum = maximum
	custom_minimum_size = Vector2((HEART_PX + GAP_PX) * _heart_count(), HEART_PX) * heart_scale
	queue_redraw()


func _heart_count() -> int:
	return ceili(_maximum / 4.0)


func _draw() -> void:
	var px: float = HEART_PX * heart_scale
	for i: int in _heart_count():
		var origin: Vector2 = Vector2(i * (HEART_PX + GAP_PX) * heart_scale, 0.0)
		var heart: PackedVector2Array = _heart_polygon(origin, px)
		draw_colored_polygon(heart, COLOR_EMPTY)
		var fill: float = clampf((_current - i * 4) / 4.0, 0.0, 1.0)
		if fill > 0.0:
			var slice: PackedVector2Array = PackedVector2Array([
				origin, origin + Vector2(px * fill, 0.0),
				origin + Vector2(px * fill, px), origin + Vector2(0.0, px)])
			for part: PackedVector2Array in Geometry2D.intersect_polygons(heart, slice):
				draw_colored_polygon(part, COLOR_FULL)
		heart.append(heart[0])
		draw_polyline(heart, COLOR_OUTLINE, 2.0 * heart_scale, true)


static func _heart_polygon(origin: Vector2, px: float) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i: int in 28:
		var a: float = TAU * i / 28.0
		# Classic heart curve, normalised to 0..1.
		var x: float = pow(sin(a), 3.0) * 0.5 + 0.5
		var y: float = -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)) / 29.0 + 0.41
		points.append(origin + Vector2(x, y) * px)
	return points
