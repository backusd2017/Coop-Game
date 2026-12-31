class_name PlayerActionMap
extends RefCounted
## Pure helpers that turn the canonical input actions (defined once in project.godot) into
## per-slot actions such as [code]p0_attack[/code] / [code]p1_attack[/code].
##
## Kept free of engine state so it can be unit tested (tests/unit/test_player_action_map.gd).

## Every canonical action that is cloned per slot. Debug and ui_* actions are global.
const SLOT_ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_forward", &"move_back",
	&"camera_left", &"camera_right", &"camera_up", &"camera_down",
	&"jump", &"context_action", &"attack", &"cast_spell", &"use_item",
	&"lock_on", &"shield", &"companion_command", &"swap_character",
	&"spell_next", &"spell_prev", &"spell_1", &"spell_2", &"spell_3", &"item_next", &"item_prev",
	&"camera_reset", &"pause", &"inventory",
]

## Button-like actions mirrored into a character's [CharacterIntent] every physics tick.
const CHARACTER_BUTTONS: Array[StringName] = [
	&"jump", &"context_action", &"attack", &"cast_spell", &"use_item", &"lock_on", &"shield",
	&"spell_next", &"spell_prev", &"spell_1", &"spell_2", &"spell_3", &"item_next", &"item_prev",
]
## Buttons that may be a mouse wheel, whose press and release land in the same frame.
const WHEEL_BUTTONS: Array[StringName] = [&"spell_next", &"spell_prev"]

## Global (not per-slot) debug actions, active in debug builds only.
const DEBUG_ACTIONS: Array[StringName] = [
	&"debug_split", &"debug_force_join", &"debug_overlay", &"debug_kill_enemies",
	&"debug_dread_up", &"debug_dread_down", &"debug_veil_sight",
]


## Name of the per-slot copy of [param action], e.g. [code]slot_action(1, &"attack")[/code] →
## [code]&"p1_attack"[/code].
static func slot_action(slot: int, action: StringName) -> StringName:
	return StringName("p%d_%s" % [slot, action])


## Builds the events for one slot's copy of an action from the canonical [param template].
## Joypad events are cloned once per owned pad with an explicit device id; keyboard and mouse
## events are cloned (device = all) only if the binding owns the keyboard. Keys and pad buttons
## are different event classes, so one slot's keyboard events can never match another's pad.
static func events_for_binding(template: Array[InputEvent], binding: DeviceBinding) -> Array[InputEvent]:
	var out: Array[InputEvent] = []
	for event: InputEvent in template:
		if is_joypad_event(event):
			for pad: int in binding.joypads:
				var pad_event: InputEvent = event.duplicate() as InputEvent
				pad_event.device = pad
				out.append(pad_event)
		elif is_keyboard_mouse_event(event):
			if binding.uses_keyboard_mouse:
				var kb_event: InputEvent = event.duplicate() as InputEvent
				kb_event.device = -1
				out.append(kb_event)
	return out


static func is_joypad_event(event: InputEvent) -> bool:
	return event is InputEventJoypadButton or event is InputEventJoypadMotion


static func is_keyboard_mouse_event(event: InputEvent) -> bool:
	return event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion
