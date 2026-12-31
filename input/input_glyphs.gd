class_name InputGlyphs
extends RefCounted
## Button names for on-screen prompts, matched to the device in use (unit tested).

enum PadStyle { XBOX, PLAYSTATION, NINTENDO }

const KEYBOARD: Dictionary[StringName, String] = {
	&"jump": "Space", &"context_action": "Ctrl", &"attack": "LMB", &"shield": "RMB",
	&"lock_on": "Q", &"swap_character": "Tab", &"companion_command": "G",
	&"cast_spell": "E", &"use_item": "F",
}
## Order: Xbox, PlayStation, Nintendo.
const PAD: Dictionary[StringName, Array] = {
	&"jump": ["A", "✕", "B"], &"context_action": ["B", "○", "A"], &"attack": ["X", "□", "Y"],
	&"shield": ["RT", "R2", "ZR"], &"lock_on": ["LT", "L2", "ZL"],
	&"cast_spell": ["Y", "△", "X"], &"use_item": ["L3", "L3", "LS"],
	&"swap_character": ["RB", "R1", "R"], &"companion_command": ["LB", "L1", "L"],
}


static func pad_style(joy_name: String) -> PadStyle:
	var lower: String = joy_name.to_lower()
	for word: String in ["ps3", "ps4", "ps5", "playstation", "dualsense", "dualshock"]:
		if lower.contains(word):
			return PadStyle.PLAYSTATION
	for word: String in ["nintendo", "switch", "joy-con"]:
		if lower.contains(word):
			return PadStyle.NINTENDO
	return PadStyle.XBOX


static func label(action: StringName, uses_pad: bool, style: PadStyle = PadStyle.XBOX) -> String:
	if uses_pad:
		var names: Array = PAD.get(action, ["?", "?", "?"])
		return names[style]
	return KEYBOARD.get(action, "?")


## Label for the device [param slot] used last.
static func for_slot(action: StringName, slot: int) -> String:
	var uses_pad: bool = InputManager.last_device_kind(slot) == InputManager.DeviceKind.JOYPAD
	var pad: int = InputManager.last_used_pad(slot)
	return label(action, uses_pad, pad_style(Input.get_joy_name(pad)) if pad >= 0 else PadStyle.XBOX)
