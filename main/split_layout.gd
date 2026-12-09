class_name SplitLayout
extends RefCounted
## Pure rectangle math for the split-screen layouts (unit tested).
##
## "Side-by-side" is the default vertical split (a vertical divider line); "stacked" is the
## horizontal split. In SOLO, pane B collapses to a sliver on the edge it will grow from.

enum Layout { SOLO, SIDE_BY_SIDE, STACKED }

## Width/height pane B keeps while collapsed, so its SubViewport never has a zero size.
const COLLAPSED_PX: float = 2.0


## Rects for [pane A, pane B] within a screen of [param size].
## [param collapse_toward] decides where pane B hides in SOLO (SIDE_BY_SIDE = right edge,
## STACKED = bottom edge), so animating SOLO ↔ split grows it from the correct side.
static func pane_rects(layout: Layout, size: Vector2, divider_px: float,
		collapse_toward: Layout = Layout.SIDE_BY_SIDE) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	match layout:
		Layout.SIDE_BY_SIDE:
			var width_a: float = floorf((size.x - divider_px) * 0.5)
			rects.append(Rect2(0.0, 0.0, width_a, size.y))
			rects.append(Rect2(width_a + divider_px, 0.0, size.x - width_a - divider_px, size.y))
		Layout.STACKED:
			var height_a: float = floorf((size.y - divider_px) * 0.5)
			rects.append(Rect2(0.0, 0.0, size.x, height_a))
			rects.append(Rect2(0.0, height_a + divider_px, size.x, size.y - height_a - divider_px))
		_:
			rects.append(Rect2(Vector2.ZERO, size))
			if collapse_toward == Layout.STACKED:
				rects.append(Rect2(0.0, size.y - COLLAPSED_PX, size.x, COLLAPSED_PX))
			else:
				rects.append(Rect2(size.x - COLLAPSED_PX, 0.0, COLLAPSED_PX, size.y))
	return rects


## The gap between two pane rects (zero-area when they touch or overlap).
static func divider_rect(rect_a: Rect2, rect_b: Rect2, size: Vector2) -> Rect2:
	if rect_b.position.x >= rect_a.end.x - 0.5 and rect_b.position.y < rect_a.end.y - 0.5:
		return Rect2(rect_a.end.x, 0.0, maxf(rect_b.position.x - rect_a.end.x, 0.0), size.y)
	return Rect2(0.0, rect_a.end.y, size.x, maxf(rect_b.position.y - rect_a.end.y, 0.0))


## Linear blend between two rect lists (same length).
static func lerp_rects(from: Array[Rect2], to: Array[Rect2], t: float) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for i: int in to.size():
		out.append(Rect2(from[i].position.lerp(to[i].position, t), from[i].size.lerp(to[i].size, t)))
	return out


## Layout for a session: SOLO, or the user's preferred split orientation in co-op.
static func layout_for(coop: bool, stacked_preferred: bool) -> Layout:
	if not coop:
		return Layout.SOLO
	return Layout.STACKED if stacked_preferred else Layout.SIDE_BY_SIDE
