extends Node
## Zone loading and spawn placement (ARCHITECTURE §18).
##
## Phase 1 scope: immediate zone loading into the world host + party placement, and the
## test-room boot path (running a zone scene directly with F6 boots it inside Main).
## Threaded loading, fades and ZoneTransitions arrive in Phase 4.

signal zone_change_started(from_id: StringName, to_id: StringName)
signal zone_loaded(zone_id: StringName)
signal zone_change_finished(zone_id: StringName)

const MAIN_SCENE_PATH: String = "res://main/main.tscn"

var current_zone: Zone
## Last lantern rested at in this zone, or empty.
var checkpoint: StringName = &""

var _zone_slot: Node3D
var _boot_zone_path: String = ""


func _ready() -> void:
	Events.checkpoint_activated.connect(_on_checkpoint_activated)


## Spawn point the party returns to: the last lantern, else the zone's default.
func respawn_id() -> StringName:
	return checkpoint if checkpoint != &"" else current_zone.default_spawn


## Main hands over the node zones are instanced under.
func register_world_host(zone_slot: Node3D) -> void:
	_zone_slot = zone_slot


## A zone scene was run on its own (F6): restart inside Main with this zone loaded.
func request_boot(zone_path: String) -> void:
	_boot_zone_path = zone_path
	get_tree().change_scene_to_file.call_deferred(MAIN_SCENE_PATH)


## Zone Main should load first: the boot request if any, else [param fallback].
func consume_boot_zone_path(fallback: String) -> String:
	var path: String = _boot_zone_path if not _boot_zone_path.is_empty() else fallback
	_boot_zone_path = ""
	return path


## Loads the current zone again from scratch (party wipe): enemies, chests and all.
func reload_zone() -> void:
	assert(current_zone != null, "SceneManager: no zone to reload")
	var keep: StringName = checkpoint
	load_zone_immediate(current_zone.scene_file_path, respawn_id())
	checkpoint = keep


## Replaces the current zone immediately and places the party at [param spawn_id].
func load_zone_immediate(zone_path: String, spawn_id: StringName) -> Zone:
	assert(_zone_slot != null, "SceneManager: no world host registered")
	var from_id: StringName = current_zone.zone_id if current_zone != null else &""
	var packed: PackedScene = load(zone_path) as PackedScene
	if packed == null:
		push_error("SceneManager: cannot load zone '%s'" % zone_path)
		return null
	var zone: Zone = packed.instantiate() as Zone
	if zone == null:
		push_error("SceneManager: '%s' is not a Zone scene" % zone_path)
		return null
	zone_change_started.emit(from_id, zone.zone_id)
	checkpoint = &""
	if current_zone != null:
		_zone_slot.remove_child(current_zone)
		current_zone.queue_free()
	_zone_slot.add_child(zone)
	current_zone = zone
	var spawn: SpawnPoint = zone.find_spawn(spawn_id)
	if spawn != null:
		Session.place_party(spawn)
	else:
		push_error("SceneManager: zone '%s' has no spawn point" % zone.zone_id)
	zone_loaded.emit(zone.zone_id)
	zone_change_finished.emit(zone.zone_id)
	return zone


func _on_checkpoint_activated(lantern_id: StringName) -> void:
	checkpoint = lantern_id
