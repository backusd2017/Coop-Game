class_name HoldPoint
extends Node3D
## A spot worth standing on (stand-in for Phase 3 pressure plates). Glows while occupied. A hero
## left here by a swap holds position automatically.

@export var radius_m: float = 0.9
@export var lit_material: Material

@onready var _mesh: MeshInstance3D = $Mesh


func _ready() -> void:
	add_to_group(&"hold_points")


func _physics_process(_delta: float) -> void:
	_mesh.material_override = lit_material if is_occupied() else null


func is_occupied() -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"protagonists"):
		if contains((node as Node3D).global_position):
			return true
	return false


func contains(point: Vector3) -> bool:
	var offset: Vector3 = point - global_position
	return absf(offset.y) < 1.0 and Vector2(offset.x, offset.z).length() <= radius_m


## The hold point under [param point], or null.
static func find_at(tree: SceneTree, point: Vector3) -> HoldPoint:
	for node: Node in tree.get_nodes_in_group(&"hold_points"):
		var hold_point: HoldPoint = node as HoldPoint
		if hold_point != null and hold_point.contains(point):
			return hold_point
	return null
