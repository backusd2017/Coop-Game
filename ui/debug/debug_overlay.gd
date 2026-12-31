class_name DebugOverlay
extends CanvasLayer
## F3 overlay: mode, layout, device map and per-hero state. Debug builds only.

var viewport_manager: ViewportManager
var _label: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 50
	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.position.y = 12.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	_label = Label.new()
	_label.add_theme_font_size_override(&"font_size", 15)
	panel.add_child(_label)
	visible = false


func toggle() -> void:
	visible = not visible


func _process(_delta: float) -> void:
	if not visible:
		return
	var lines: PackedStringArray = []
	lines.append("FPS %d   Physics %d Hz" % [Engine.get_frames_per_second(), Engine.physics_ticks_per_second])
	lines.append("Mode %s   Layout %s" % [
			Session.Mode.keys()[Session.mode],
			SplitLayout.Layout.keys()[viewport_manager.layout] if viewport_manager != null else "?"])
	for slot: int in InputManager.MAX_SLOTS:
		var binding: DeviceBinding = InputManager.get_binding(slot)
		lines.append("P%d: %s  (last: %s)" % [
				slot + 1,
				binding.describe() if binding != null else "—",
				InputManager.DeviceKind.keys()[InputManager.last_device_kind(slot)]])
	lines.append("Pads connected: %s" % [Input.get_connected_joypads()])
	for hero: Protagonist in Session.party:
		var driver: String = ("P%d" % (hero.controller_slot + 1) if hero.is_human_controlled()
				else "AI (%s)" % hero.companion_brain.mode_label())
		lines.append("%s  [%s]  %s  %.1f m/s  hp=%d  dread=%d (T%d)  lumen=%d  veil=%s  floor=%s  iframes=%s  lock=%s" % [
				hero.display_name(), driver, hero.state_machine.current_name(),
				hero.planar_speed(), hero.health.current, roundi(hero.dread.value), hero.dread.tier,
				roundi(hero.lumen.value), hero.veil_vision.has_sight, hero.is_on_floor(), hero.invulnerable,
				hero.lock_on.target.owner.name if hero.lock_on.target != null else "—"])
	_label.text = "\n".join(lines)
