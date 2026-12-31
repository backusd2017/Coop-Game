class_name VoidBarrier
extends StaticBody3D
## Wall of solidified dread. Nothing gets through it until a Banishing Nova breaks it.

const COLOR: Color = Color(0.85, 0.25, 0.6)

@export var size: Vector3 = Vector3(4.0, 3.0, 0.4)

@onready var _shape: CollisionShape3D = $CollisionShape3D
@onready var _mesh: MeshInstance3D = $Mesh


func _ready() -> void:
	add_to_group(&"void_barriers")
	(_shape.shape as BoxShape3D).size = size
	(_mesh.mesh as BoxMesh).size = size


## Distance from [param point] to the nearest part of the barrier.
func distance_to(point: Vector3) -> float:
	var local: Vector3 = _shape.global_transform.affine_inverse() * point
	return local.distance_to(local.clamp(size * -0.5, size * 0.5))


func shatter() -> void:
	BurstFx.spawn(get_parent(), _shape.global_position, size.length() * 0.5, COLOR, 0.5)
	queue_free()
