class_name VeilVision
extends Node
## Whether a hero currently sees the Unseen Realm. Several things can grant it at once (Veil
## Lantern, an open Rift Well, debug); sight ends when the last one does.

signal sight_changed(has_sight: bool)

var has_sight: bool = false

var _sources: Array[StringName] = []


func set_source(source: StringName, granted: bool) -> void:
	if granted and not _sources.has(source):
		_sources.append(source)
	elif not granted:
		_sources.erase(source)
	var now: bool = not _sources.is_empty()
	if now != has_sight:
		has_sight = now
		sight_changed.emit(has_sight)


func clear() -> void:
	_sources.clear()
	if has_sight:
		has_sight = false
		sight_changed.emit(false)


func has_source(source: StringName) -> bool:
	return _sources.has(source)
