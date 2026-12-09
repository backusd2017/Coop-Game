class_name DeviceBinding
extends RefCounted
## Which physical devices drive one player slot.
##
## A slot may own the keyboard/mouse, any number of joypads, or both. In solo play slot 0 owns
## the keyboard and every pad; after a drop-in, slots are narrowed to their own devices.

var uses_keyboard_mouse: bool = false
var joypads: Array[int] = []


func _init(keyboard_mouse: bool = false, pads: Array[int] = []) -> void:
	uses_keyboard_mouse = keyboard_mouse
	joypads = pads.duplicate()


## True if [param device] (a joypad id) belongs to this binding.
func owns_joypad(device: int) -> bool:
	return joypads.has(device)


## True if this binding has no device at all.
func is_empty() -> bool:
	return not uses_keyboard_mouse and joypads.is_empty()


## Independent copy.
func copy() -> DeviceBinding:
	return DeviceBinding.new(uses_keyboard_mouse, joypads)


## Human-readable summary for HUD / debug overlay, e.g. "Keyboard + Pad 0".
func describe() -> String:
	var parts: PackedStringArray = []
	if uses_keyboard_mouse:
		parts.append("Keyboard")
	for pad: int in joypads:
		parts.append("Pad %d" % pad)
	return " + ".join(parts) if not parts.is_empty() else "No device"
