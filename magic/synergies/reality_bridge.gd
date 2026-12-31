class_name RealityBridge
extends SynergyResult
## Light Anchor + Rift Well: a solid bridge from the anchor to the rift. Steadies any Veil object
## it touches while it lasts.

const DURATION_S: float = 15.0
const WARNING_S: float = 2.5
const WIDTH_M: float = 2.2
const THICKNESS_M: float = 0.25
## Extends past both ends so it rests on the ground there.
const OVERHANG_M: float = 0.6

var _age: float = 0.0

@onready var _shape: CollisionShape3D = $Body/CollisionShape3D
@onready var _mesh: MeshInstance3D = $Body/Mesh
@onready var _stabilizer: VeilStabilizer = $Stabilizer


func configure(primer: SpellEntity, complement: SpellEntity) -> void:
	var from: Vector3 = primer.global_position
	var to: Vector3 = complement.global_position
	var span: Vector3 = to - from
	if Vector2(span.x, span.z).length() < 0.5:
		span = primer.caster.forward() * 0.5
	var length: float = span.length() + OVERHANG_M * 2.0
	# The top surface sits just above the ground at both ends.
	global_transform = Transform3D(Basis.looking_at(span.normalized()),
			(from + to) * 0.5 + Vector3.DOWN * (THICKNESS_M * 0.5 - 0.03))
	var size: Vector3 = Vector3(WIDTH_M, THICKNESS_M, length)
	(_shape.shape as BoxShape3D).size = size
	(_mesh.mesh as BoxMesh).size = size
	_stabilizer.half_extents = size * 0.5
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_age += delta
	var left: float = DURATION_S - _age
	_mesh.visible = left > WARNING_S or fmod(_age, 0.3) < 0.2
	if left <= 0.0:
		queue_free()
