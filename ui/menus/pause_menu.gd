class_name PauseMenu
extends Control
## Global pause menu (ARCHITECTURE §21). Pausing is global; any device can navigate (ui_*).

## Choices the "Dread effects" button steps through.
const FX_LEVELS: Array[float] = [1.0, 0.5, 0.0]

var _opened_frame: int = -1
var _resume_button: Button
var _split_button: Button
var _lock_button: Button
var _fx_button: Button
var _distortion_button: Button
var _leave_button: Button
var _quit_button: Button
var _title: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	visible = false


func _process(_delta: float) -> void:
	if not visible or Engine.get_process_frames() == _opened_frame:
		return
	if InputManager.any_slot_just_pressed(&"pause"):
		close()


func _unhandled_input(event: InputEvent) -> void:
	# Esc is both "back" and "pause". Leave it to _process: closing here would unpause Main in time
	# to see the same press as "pause" and reopen the menu.
	if event.is_action_pressed(&"pause"):
		return
	if visible and event.is_action_pressed(&"ui_cancel") and Engine.get_process_frames() != _opened_frame:
		get_viewport().set_input_as_handled()
		close()


func open(slot: int) -> void:
	if visible:
		return
	_opened_frame = Engine.get_process_frames()
	_title.text = "Paused (Player %d)" % (slot + 1)
	_refresh()
	visible = true
	get_tree().paused = true
	InputManager.set_mouse_captured(false)
	_resume_button.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	InputManager.set_mouse_captured(true)


func _refresh() -> void:
	var stacked: bool = Settings.get_value(&"split_orientation") == Settings.SplitOrientation.STACKED
	_split_button.text = "Split screen: %s" % ("Stacked" if stacked else "Side-by-side")
	_leave_button.visible = Session.is_coop()
	var toggle: bool = Settings.get_value(&"lock_on_mode") == Settings.LockOnMode.TOGGLE
	_lock_button.text = "Lock-on: %s" % ("Press to toggle" if toggle else "Hold the button")
	var fx: float = Settings.get_value(&"dread_fx_intensity")
	_fx_button.text = "Dread screen effects: %s" % ("Off" if fx <= 0.0 else "%d%%" % roundi(fx * 100.0))
	var reduced: bool = Settings.get_value(&"reduce_distortion")
	_distortion_button.text = "Screen warping: %s" % ("Off" if reduced else "On")


func _on_split_pressed() -> void:
	var stacked: bool = Settings.get_value(&"split_orientation") == Settings.SplitOrientation.STACKED
	Settings.set_value(&"split_orientation",
			Settings.SplitOrientation.SIDE_BY_SIDE if stacked else Settings.SplitOrientation.STACKED)
	_refresh()


func _on_lock_pressed() -> void:
	var toggle: bool = Settings.get_value(&"lock_on_mode") == Settings.LockOnMode.TOGGLE
	Settings.set_value(&"lock_on_mode",
			Settings.LockOnMode.HOLD if toggle else Settings.LockOnMode.TOGGLE)
	_refresh()


func _on_fx_pressed() -> void:
	var fx: float = Settings.get_value(&"dread_fx_intensity")
	Settings.set_value(&"dread_fx_intensity", FX_LEVELS[(FX_LEVELS.find(fx) + 1) % FX_LEVELS.size()])
	_refresh()


func _on_distortion_pressed() -> void:
	var reduced: bool = Settings.get_value(&"reduce_distortion")
	Settings.set_value(&"reduce_distortion", not reduced)
	_refresh()


func _on_leave_pressed() -> void:
	Session.leave(1)
	close()


func _build() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.08, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	center.add_child(panel)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override(StringName("margin_" + side), 28)
	panel.add_child(margin)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 12)
	column.custom_minimum_size = Vector2(420, 0)
	margin.add_child(column)

	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override(&"font_size", 32)
	column.add_child(_title)

	_resume_button = _add_button(column, "Resume", close)
	_split_button = _add_button(column, "Split screen", _on_split_pressed)
	_lock_button = _add_button(column, "Lock-on", _on_lock_pressed)
	_fx_button = _add_button(column, "Dread screen effects", _on_fx_pressed)
	_distortion_button = _add_button(column, "Screen warping", _on_distortion_pressed)
	_leave_button = _add_button(column, "Leave game (Player 2)", _on_leave_pressed)
	_quit_button = _add_button(column, "Quit to desktop", get_tree().quit)


func _add_button(parent: Control, label: String, callback: Callable) -> Button:
	var button: Button = Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(0, 48)
	button.add_theme_font_size_override(&"font_size", 22)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button
