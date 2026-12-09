class_name ReconnectPrompt
extends Control
## Shown (and the game paused) when a player's controller disconnects (ARCHITECTURE §5.3).

var _slot: int = -1
var _label: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	visible = false
	Session.reconnect_required.connect(open)
	Session.reconnected.connect(_on_reconnected)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		_continue_without()


func open(slot: int) -> void:
	_slot = slot
	if slot == 1:
		_label.text = ("Player 2's controller disconnected.\n\nReconnect it to keep playing,\n"
				+ "or press A / Space / Enter to continue solo.")
	else:
		_label.text = ("Player 1's controller disconnected.\n\nReconnect it,\n"
				+ "or press Space / Enter to continue on keyboard.")
	visible = true
	get_tree().paused = true
	InputManager.set_mouse_captured(false)


func _continue_without() -> void:
	if _slot == 1:
		Session.leave(1)
	_close()


func _on_reconnected(_slot_reconnected: int) -> void:
	if visible:
		Events.toast_requested.emit("Controller reconnected", -1)
		_close()


func _close() -> void:
	visible = false
	_slot = -1
	get_tree().paused = false
	InputManager.set_mouse_captured(true)


func _build() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.08, 0.75)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override(&"font_size", 28)
	center.add_child(_label)
