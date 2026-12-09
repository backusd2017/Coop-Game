extends GutTest
## SplitLayout: pane rectangles for solo / side-by-side / stacked.

const SCREEN: Vector2 = Vector2(1920, 1080)
const DIVIDER: float = 6.0


func test_solo_fills_screen_and_collapses_b_to_right_edge() -> void:
	var rects: Array[Rect2] = SplitLayout.pane_rects(SplitLayout.Layout.SOLO, SCREEN, DIVIDER)
	assert_eq(rects[0], Rect2(Vector2.ZERO, SCREEN))
	assert_eq(rects[1].end.x, SCREEN.x)
	assert_eq(rects[1].size.x, SplitLayout.COLLAPSED_PX)
	assert_eq(rects[1].size.y, SCREEN.y)


func test_solo_collapses_b_to_bottom_when_stacked_preferred() -> void:
	var rects: Array[Rect2] = SplitLayout.pane_rects(
			SplitLayout.Layout.SOLO, SCREEN, DIVIDER, SplitLayout.Layout.STACKED)
	assert_eq(rects[1].end.y, SCREEN.y)
	assert_eq(rects[1].size.y, SplitLayout.COLLAPSED_PX)


func test_side_by_side_halves_with_divider() -> void:
	var rects: Array[Rect2] = SplitLayout.pane_rects(SplitLayout.Layout.SIDE_BY_SIDE, SCREEN, DIVIDER)
	assert_eq(rects[0], Rect2(0, 0, 957, 1080))
	assert_eq(rects[1], Rect2(963, 0, 957, 1080))
	assert_eq(rects[0].size.x + DIVIDER + rects[1].size.x, SCREEN.x)


func test_stacked_halves_with_divider() -> void:
	var rects: Array[Rect2] = SplitLayout.pane_rects(SplitLayout.Layout.STACKED, SCREEN, DIVIDER)
	assert_eq(rects[0], Rect2(0, 0, 1920, 537))
	assert_eq(rects[1], Rect2(0, 543, 1920, 537))


func test_odd_sizes_never_overlap_or_leave_gaps() -> void:
	var size: Vector2 = Vector2(1601, 899)
	var side: Array[Rect2] = SplitLayout.pane_rects(SplitLayout.Layout.SIDE_BY_SIDE, size, DIVIDER)
	assert_eq(side[1].position.x - side[0].end.x, DIVIDER)
	assert_eq(side[1].end.x, size.x)
	var stacked: Array[Rect2] = SplitLayout.pane_rects(SplitLayout.Layout.STACKED, size, DIVIDER)
	assert_eq(stacked[1].position.y - stacked[0].end.y, DIVIDER)
	assert_eq(stacked[1].end.y, size.y)


func test_divider_rect_between_panes() -> void:
	var side: Array[Rect2] = SplitLayout.pane_rects(SplitLayout.Layout.SIDE_BY_SIDE, SCREEN, DIVIDER)
	assert_eq(SplitLayout.divider_rect(side[0], side[1], SCREEN), Rect2(957, 0, 6, 1080))
	var stacked: Array[Rect2] = SplitLayout.pane_rects(SplitLayout.Layout.STACKED, SCREEN, DIVIDER)
	assert_eq(SplitLayout.divider_rect(stacked[0], stacked[1], SCREEN), Rect2(0, 537, 1920, 6))
	var solo: Array[Rect2] = SplitLayout.pane_rects(SplitLayout.Layout.SOLO, SCREEN, DIVIDER)
	assert_false(SplitLayout.divider_rect(solo[0], solo[1], SCREEN).has_area())


func test_lerp_midpoint() -> void:
	var a: Array[Rect2] = [Rect2(0, 0, 100, 100), Rect2(100, 0, 0, 100)]
	var b: Array[Rect2] = [Rect2(0, 0, 50, 100), Rect2(50, 0, 50, 100)]
	var mid: Array[Rect2] = SplitLayout.lerp_rects(a, b, 0.5)
	assert_eq(mid[0], Rect2(0, 0, 75, 100))
	assert_eq(mid[1], Rect2(75, 0, 25, 100))


func test_layout_for_session() -> void:
	assert_eq(SplitLayout.layout_for(false, true), SplitLayout.Layout.SOLO)
	assert_eq(SplitLayout.layout_for(true, false), SplitLayout.Layout.SIDE_BY_SIDE)
	assert_eq(SplitLayout.layout_for(true, true), SplitLayout.Layout.STACKED)
