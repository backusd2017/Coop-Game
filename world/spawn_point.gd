class_name SpawnPoint
extends Marker3D
## Named arrival point in a zone. Index 0 (slot 0's hero) stands on the marker; index 1 (the
## partner) stands on the optional child [code]PartnerMarker[/code], else at [member partner_offset].
## Facing is the marker's −Z.

@export var spawn_id: StringName = &"start"
@export var partner_offset: Vector3 = Vector3(1.4, 0.0, 1.0)


func _ready() -> void:
	add_to_group(&"spawn_points")


func get_spawn_transform(index: int) -> Transform3D:
	var xform: Transform3D = global_transform.orthonormalized()
	if index == 0:
		return xform
	var partner_marker: Node3D = get_node_or_null(^"PartnerMarker") as Node3D
	if partner_marker != null:
		return partner_marker.global_transform.orthonormalized()
	xform.origin += xform.basis * partner_offset
	return xform
