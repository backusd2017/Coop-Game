class_name VisualRoot
extends Node3D
## THE asset-swap point (docs/ASSET_SWAP_GUIDE.md). Presentation only: no gameplay logic,
## collision or gameplay markers live under this node.
##
## Expected children: [code]ModelOffset[/code] (rotation/scale fixes) → one model node
## (greybox or imported .glb). Gameplay talks to it only through the public API below.

signal hook_finished(hook: StringName)

## Hook → ordered fallbacks used when a model doesn't provide the hook (ASSET_SWAP_GUIDE §7).
const HOOK_FALLBACKS: Dictionary[StringName, Array] = {
	&"idle_dread": [&"idle"],
	&"walk": [&"run", &"move", &"idle"],
	&"run": [&"walk", &"move", &"idle"],
	&"strafe_l": [&"walk"], &"strafe_r": [&"walk"], &"strafe_back": [&"walk"],
	&"sidehop_l": [&"roll"], &"sidehop_r": [&"roll"], &"backflip": [&"roll"],
	&"attack_2": [&"attack_1"], &"attack_3": [&"attack_1"],
	&"spin_attack": [&"attack_3", &"attack_1"],
	&"jump": [&"fall"], &"slide": [&"fall"], &"land": [&"idle"],
	&"knockback": [&"hurt"], &"downed": [&"hurt"],
	&"charge_loop": [&"shield_hold"], &"shield_raise": [&"shield_hold"],
	&"shield_impact": [&"hurt"], &"parry": [&"shield_impact", &"hurt"],
	&"interact": [&"idle"], &"move": [&"idle"], &"alert": [&"idle"], &"telegraph": [&"idle"],
	&"recover": [&"idle"], &"stagger": [&"hurt"], &"death": [&"hurt"],
}
## Speed ratio thresholds for locomotion hooks.
const WALK_THRESHOLD: float = 0.05
const RUN_THRESHOLD: float = 0.55

@export var profile: VisualProfile
## Render layers re-applied to every mesh of the model (plus shadow/GI leak rules).
@export_flags_3d_render var render_layers: int = Layers.RENDER_STORYBOOK

var _model: Node3D
var _anim_player: AnimationPlayer
var _procedural: ProceduralAnimator
var _current_hook: StringName = &""
var _locomotion_mode: bool = true
var _speed_ratio: float = 0.0
var _hook_end_time: float = -1.0
var _clock: float = 0.0
var _sockets: Dictionary[StringName, Node3D] = {}
var _flash_material: StandardMaterial3D
var _flash_strength: float = 0.0
## Strength lost per second (0 = stays until changed).
var _flash_decay: float = 0.0

@onready var model_offset: Node3D = $ModelOffset


func _ready() -> void:
	_resolve_model()
	apply_render_layers(render_layers)
	play_locomotion()


func _process(delta: float) -> void:
	_clock += delta
	if _flash_decay > 0.0 and _flash_strength > 0.0:
		_flash_strength = maxf(_flash_strength - _flash_decay * delta, 0.0)
		_apply_flash()
	if _hook_end_time > 0.0 and _clock >= _hook_end_time:
		_hook_end_time = -1.0
		hook_finished.emit(_current_hook)


## Plays a standard animation hook. [param duration_s] > 0 time-stretches the clip so it lasts
## exactly as long as the gameplay state that requested it.
func play_hook(hook: StringName, blend_s: float = -1.0, duration_s: float = -1.0) -> void:
	_locomotion_mode = false
	_play(hook, blend_s, duration_s)


## Hands animation back to speed-driven idle / walk / run.
func play_locomotion() -> void:
	_locomotion_mode = true
	_current_hook = &""
	_update_locomotion_hook()


## Feeds planar speed for locomotion blending. Call every physics tick.
func set_locomotion(speed_mps: float, max_speed_mps: float, _strafe: Vector2 = Vector2.ZERO) -> void:
	_speed_ratio = speed_mps / maxf(max_speed_mps, 0.001)
	if _procedural != null:
		_procedural.set_speed_ratio(_speed_ratio if _locomotion_mode else 0.0)
	if _locomotion_mode:
		_update_locomotion_hook()


func has_hook(hook: StringName) -> bool:
	if _anim_player == null:
		return true  # the procedural animator accepts every hook
	return _clip_for(hook) != &""


func current_hook() -> StringName:
	return _current_hook


## True while a hook played with a duration is still running.
func is_hook_playing() -> bool:
	return _hook_end_time > 0.0


## Tints the whole model until changed (0 = off). Used for attack telegraphs.
func set_flash(color: Color, strength: float) -> void:
	_flash_decay = 0.0
	_flash_strength = strength
	_flash_color(color)


## One quick flash that fades out over [param seconds] (hits, parries).
func flash(color: Color, seconds: float) -> void:
	_flash_strength = 0.85
	_flash_decay = 0.85 / maxf(seconds, 0.01)
	_flash_color(color)


## Holds the current frame (hit-stop).
func set_frozen(frozen: bool) -> void:
	if _procedural != null:
		_procedural.set_process(not frozen)
	elif _anim_player != null:
		_anim_player.active = not frozen


## Node that follows [param socket] (a Marker3D on greybox models). Null if missing.
func get_socket(socket: StringName) -> Node3D:
	return _sockets.get(socket) as Node3D


## Applies [param mask] to every VisualInstance3D in the model. Anything not on the plain
## Storybook layer loses shadows and GI so it can't leak to cameras that can't see it.
func apply_render_layers(mask: int) -> void:
	render_layers = mask
	var leaks_possible: bool = (mask & ~Layers.RENDER_STORYBOOK) != 0
	for node: Node in find_children("*", "VisualInstance3D", true, false):
		var instance: VisualInstance3D = node as VisualInstance3D
		instance.layers = mask
		var geometry: GeometryInstance3D = instance as GeometryInstance3D
		if leaks_possible and geometry != null:
			geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			geometry.gi_mode = GeometryInstance3D.GI_MODE_DISABLED


## Tints the greybox model (meshes in group &"greybox_tint").
func apply_greybox_material(material: Material) -> void:
	if material == null or _model == null:
		return
	for node: Node in _model.find_children("*", "MeshInstance3D", true, false):
		if node.is_in_group(&"greybox_tint"):
			(node as MeshInstance3D).material_override = material


func _resolve_model() -> void:
	for child: Node in model_offset.get_children():
		var node: Node3D = child as Node3D
		if node != null and node.visible:
			_model = node
			break
	if _model == null:
		push_warning("VisualRoot %s: no visible model under ModelOffset" % get_path())
		return
	if profile != null and not profile.animation_player_path.is_empty():
		_anim_player = model_offset.get_node_or_null(profile.animation_player_path) as AnimationPlayer
		if _anim_player == null:
			push_warning("VisualRoot %s: AnimationPlayer '%s' not found; using procedural animation"
					% [get_path(), profile.animation_player_path])
	if _anim_player == null:
		_procedural = ProceduralAnimator.new()
		_procedural.name = "ProceduralAnimator"
		add_child(_procedural)
		_procedural.target = _model
	_collect_sockets()


func _flash_color(color: Color) -> void:
	if _flash_material == null:
		_flash_material = StandardMaterial3D.new()
		_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_material.albedo_color = color
	_apply_flash()


func _apply_flash() -> void:
	_flash_material.albedo_color.a = _flash_strength
	var overlay: Material = _flash_material if _flash_strength > 0.0 else null
	for node: Node in model_offset.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).material_overlay = overlay


func _collect_sockets() -> void:
	var socket_root: Node = _model.find_child("Sockets", true, false)
	if socket_root != null:
		for child: Node in socket_root.get_children():
			if child is Node3D:
				_sockets[StringName(child.name)] = child as Node3D
	if _procedural != null:
		_procedural.weapon_hand = get_socket(&"hand_r")
		_procedural.shield_hand = get_socket(&"hand_l")
	# Later: create BoneAttachment3D nodes from profile.socket_bones for rigged models.


func _update_locomotion_hook() -> void:
	var hook: StringName = &"idle"
	if _speed_ratio >= RUN_THRESHOLD:
		hook = &"run"
	elif _speed_ratio >= WALK_THRESHOLD:
		hook = &"walk"
	if hook != _current_hook:
		_play(hook, -1.0, -1.0)


func _play(hook: StringName, blend_s: float, duration_s: float) -> void:
	_current_hook = hook
	_hook_end_time = _clock + duration_s if duration_s > 0.0 else -1.0
	if _procedural != null:
		_procedural.play(hook, duration_s)
		return
	var clip: StringName = _clip_for(hook)
	if clip == &"":
		return
	var blend: float = blend_s if blend_s >= 0.0 else profile.default_blend
	var speed: float = profile.hook_speed.get(hook, 1.0)
	if duration_s > 0.0:
		var length: float = _anim_player.get_animation(clip).length
		speed = length / duration_s
	_anim_player.play(clip, blend, speed)


func _clip_for(hook: StringName) -> StringName:
	if profile == null or _anim_player == null:
		return &""
	var candidates: Array = [hook]
	candidates.append_array(HOOK_FALLBACKS.get(hook, []))
	for candidate: StringName in candidates:
		var clip: StringName = profile.hook_map.get(candidate, &"")
		if clip != &"" and _anim_player.has_animation(clip):
			return clip
	return &""
