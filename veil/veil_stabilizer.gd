class_name VeilStabilizer
extends Node3D
## Holds Veil objects in the ordinary world while they are inside its shape: a Light Anchor's
## glow, the Veil Lantern's beam (along −Z) or a Reality Bridge.

enum Shape { SPHERE, CONE, BOX }

@export var shape: Shape = Shape.SPHERE
@export var radius_m: float = 3.0
@export var length_m: float = 10.0
@export var half_angle_deg: float = 13.0
@export var half_extents: Vector3 = Vector3.ONE
@export var active: bool = true


func _ready() -> void:
	add_to_group(&"veil_stabilizers")


## True if an object centred at [param center], about [param object_radius] across, is touched.
func covers(center: Vector3, object_radius: float) -> bool:
	if not active:
		return false
	var offset: Vector3 = center - global_position
	match shape:
		Shape.SPHERE:
			return offset.length() <= radius_m + object_radius
		Shape.CONE:
			var distance: float = offset.length()
			if distance > length_m + object_radius:
				return false
			if distance <= object_radius:
				return true
			var slack: float = asin(object_radius / distance)
			return (-global_basis.z).angle_to(offset) <= deg_to_rad(half_angle_deg) + slack
	var local: Vector3 = (global_basis.orthonormalized().inverse() * offset).abs()
	var reach: Vector3 = half_extents + Vector3.ONE * object_radius
	return local.x <= reach.x and local.y <= reach.y and local.z <= reach.z
