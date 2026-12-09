class_name ViewportManager
extends Control
## Arranges the two player panes for solo / side-by-side / stacked play (ARCHITECTURE §4.1)
## and animates between layouts. Both panes render the same World3D.

signal layout_changed(layout: SplitLayout.Layout)

const TRANSITION_S: float = 0.35
const DIVIDER_PX: float = 6.0

@export var pane_a: PlayerPane
@export var pane_b: PlayerPane
@export var divider: ColorRect

var layout: SplitLayout.Layout = SplitLayout.Layout.SOLO

## Which edge pane B collapses toward in SOLO (follows the last split orientation used).
var _collapse_toward: SplitLayout.Layout = SplitLayout.Layout.SIDE_BY_SIDE
var _from_rects: Array[Rect2] = []
var _to_rects: Array[Rect2] = []
var _t: float = 1.0


func _ready() -> void:
	# Keep animating while the game is paused (layout can change from the pause menu), but
	# panes re-pause their SubViewports so the world itself still freezes.
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pane_b.sub_viewport.world_3d = pane_a.sub_viewport.find_world_3d()
	resized.connect(_on_resized)
	set_layout(SplitLayout.Layout.SOLO, false)


func _process(delta: float) -> void:
	if _t >= 1.0:
		return
	_t = minf(_t + delta / TRANSITION_S, 1.0)
	_apply_rects(SplitLayout.lerp_rects(_from_rects, _to_rects, smoothstep(0.0, 1.0, _t)))
	if _t >= 1.0:
		_finish_transition()


## Node the shared world (zone + party) is parented under.
func world_parent() -> Node:
	return pane_a.sub_viewport


func set_layout(new_layout: SplitLayout.Layout, animate: bool = true) -> void:
	if new_layout != SplitLayout.Layout.SOLO:
		_collapse_toward = new_layout
	var changed: bool = new_layout != layout
	_from_rects = _current_rects()
	layout = new_layout
	_to_rects = SplitLayout.pane_rects(layout, size, DIVIDER_PX, _collapse_toward)
	if layout != SplitLayout.Layout.SOLO:
		pane_b.set_active(true)
	pane_a.apply_layout(layout)
	pane_b.apply_layout(layout)
	if animate and changed and _from_rects.size() == 2:
		_t = 0.0
	else:
		_t = 1.0
		_apply_rects(_to_rects)
		_finish_transition()
	if changed:
		layout_changed.emit(layout)


func _current_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = [
		Rect2(pane_a.position, pane_a.size),
		Rect2(pane_b.position, pane_b.size),
	]
	return rects


func _apply_rects(rects: Array[Rect2]) -> void:
	pane_a.position = rects[0].position
	pane_a.size = rects[0].size
	pane_b.position = rects[1].position
	pane_b.size = rects[1].size
	var gap: Rect2 = SplitLayout.divider_rect(rects[0], rects[1], size)
	divider.position = gap.position
	divider.size = gap.size
	divider.visible = gap.has_area()


func _finish_transition() -> void:
	if layout == SplitLayout.Layout.SOLO:
		pane_b.set_active(false)


func _on_resized() -> void:
	_to_rects = SplitLayout.pane_rects(layout, size, DIVIDER_PX, _collapse_toward)
	if _t >= 1.0:
		_apply_rects(_to_rects)
