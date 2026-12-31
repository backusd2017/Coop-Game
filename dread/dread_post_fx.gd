class_name DreadPostFx
extends Node
## Feeds one pane's Dread shader from the hero it shows. Changes ease in over about half a second,
## including when the pane swaps heroes.

const BLEND_PER_S: float = 2.0
const SHADER: Shader = preload("res://dread/dread_post.gdshader")

var container: SubViewportContainer
var camera: PlayerCamera

var _material: ShaderMaterial
var _dread: float = 0.0
var _veil: float = 0.0


func _ready() -> void:
	_material = ShaderMaterial.new()
	_material.shader = SHADER


func _process(delta: float) -> void:
	var hero: Protagonist = camera.target as Protagonist
	var dread: float = hero.dread.value / DreadComponent.MAXIMUM if hero != null else 0.0
	var veil: float = 1.0 if hero != null and hero.veil_vision.has_sight else 0.0
	_dread = move_toward(_dread, dread, BLEND_PER_S * delta)
	_veil = move_toward(_veil, veil, BLEND_PER_S * delta)
	# No material at all while calm, so the pass costs nothing.
	container.material = _material if _dread > 0.0 or _veil > 0.0 else null
	_material.set_shader_parameter(&"dread", _dread)
	_material.set_shader_parameter(&"veil_tint", _veil)
	_material.set_shader_parameter(&"fx_intensity", Settings.get_value(&"dread_fx_intensity"))
	_material.set_shader_parameter(&"distortion", 0.0 if Settings.get_value(&"reduce_distortion") else 1.0)
