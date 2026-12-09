extends Node
## Persistent flags, inventory, quests and save data (ARCHITECTURE §17).
##
## Phase 1 stub: only the flag API exists so other systems can already depend on it.
## Full inventory, quests, persistent objects and JSON saves arrive in Phase 4.

signal flag_changed(key: StringName, value: Variant)

var flags: Dictionary[StringName, Variant] = {}


func set_flag(key: StringName, value: Variant = true) -> void:
	flags[key] = value
	flag_changed.emit(key, value)


func get_flag(key: StringName, default: Variant = false) -> Variant:
	return flags.get(key, default)
