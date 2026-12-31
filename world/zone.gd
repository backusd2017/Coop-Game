class_name Zone
extends Node3D
## Root of every zone / test-room scene (ARCHITECTURE §18).
##
## Zones are disposable: the party lives above them in Main's WorldHost. Running a zone scene
## directly (F6) boots it inside Main so test rooms are always fully playable.

@export var zone_id: StringName = &""
@export var default_spawn: StringName = &"start"
## Characters falling below this height are returned to the last lantern or the default spawn.
@export var kill_y: float = -30.0
## Optional navmesh for AI, baked when the zone loads if it wasn't baked in the editor.
@export var navigation: NavigationRegion3D


func _ready() -> void:
	if get_tree().current_scene == self:
		set_physics_process(false)
		SceneManager.request_boot(scene_file_path)
		return
	if navigation != null and navigation.navigation_mesh.get_polygon_count() == 0:
		navigation.bake_navigation_mesh(false)


func _physics_process(_delta: float) -> void:
	for hero: Protagonist in Session.party:
		if hero.global_position.y < kill_y:
			var spawn: SpawnPoint = find_spawn(SceneManager.respawn_id())
			if spawn != null:
				hero.teleport(spawn.get_spawn_transform(0 if hero == Session.get_controlled(0) else 1))


## Finds the spawn point with [param spawn_id]; falls back to the first spawn point.
func find_spawn(spawn_id: StringName) -> SpawnPoint:
	var fallback: SpawnPoint = null
	for node: Node in get_tree().get_nodes_in_group(&"spawn_points"):
		var spawn: SpawnPoint = node as SpawnPoint
		if spawn == null or not is_ancestor_of(spawn):
			continue
		if spawn.spawn_id == spawn_id:
			return spawn
		if fallback == null:
			fallback = spawn
	return fallback
