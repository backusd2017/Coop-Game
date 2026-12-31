class_name VeilLantern
extends Node3D
## Wren's lantern: while raised it grants Veil sight and its beam steadies Veil objects
## (ARCHITECTURE §14). An inventory item from Phase 4.

const LUMEN_PER_S: float = 4.0
const MIN_LUMEN: float = 8.0

var is_raised: bool = false

var _hero: Protagonist

@onready var _stabilizer: VeilStabilizer = $Stabilizer
@onready var _beam: Node3D = $Beam


func _ready() -> void:
	_stabilizer.active = false
	_beam.visible = false


func setup(hero: Protagonist) -> void:
	_hero = hero


func can_raise() -> bool:
	return _hero.data.has_veil_lantern and _hero.lumen.value >= MIN_LUMEN


func raise() -> void:
	_set_raised(true)


func lower() -> void:
	_set_raised(false)


## Points the beam at [param point].
func aim_at(point: Vector3) -> void:
	var offset: Vector3 = point - global_position
	if offset.length() > 0.5 and absf(offset.normalized().y) < 0.99:
		look_at(point, Vector3.UP)


func _set_raised(raised: bool) -> void:
	is_raised = raised
	_stabilizer.active = raised
	_beam.visible = raised
	_hero.veil_vision.set_source(&"lantern", raised)
