class_name VeilObject
extends Node3D
## Makes its parent belong to the Unseen Realm: normally only Veil sight shows it and nothing can
## touch it. While stabilized it is solid for heroes and shimmers faintly for everyone
## (ARCHITECTURE §14).

signal state_changed(state: Realm)

enum Realm { HIDDEN, STABILIZED, FADING }

## Warning flicker after the last thing holding it lets go.
const FADE_S: float = 0.75
const FLICKER_S: float = 0.12

@export var solid: StaticBody3D
## Shown to Veil-sighted viewers.
@export var unseen: Node3D
## Faint hint everyone sees while it is solid.
@export var shimmer: Node3D
@export var radius_m: float = 1.2
## Any of these held down also stabilizes it.
@export var plates: Array[PressurePlate] = []

var state: Realm = Realm.HIDDEN

var _fade_left: float = 0.0


func _ready() -> void:
	add_to_group(&"veil_objects")
	RenderLayerTag.apply(unseen, Layers.RENDER_UNSEEN)
	RenderLayerTag.apply(shimmer, Layers.RENDER_STORYBOOK)
	_apply()


func _physics_process(delta: float) -> void:
	if _is_held():
		_set_state(Realm.STABILIZED)
	elif state == Realm.STABILIZED:
		_fade_left = FADE_S
		_set_state(Realm.FADING)
	elif state == Realm.FADING:
		_fade_left -= delta
		shimmer.visible = fmod(_fade_left, FLICKER_S * 2.0) > FLICKER_S
		if _fade_left <= 0.0:
			_set_state(Realm.HIDDEN)


func is_solid() -> bool:
	return state != Realm.HIDDEN


func _is_held() -> bool:
	for plate: PressurePlate in plates:
		if plate.is_pressed:
			return true
	for node: Node in get_tree().get_nodes_in_group(&"veil_stabilizers"):
		if (node as VeilStabilizer).covers(global_position, radius_m):
			return true
	return false


func _set_state(new_state: Realm) -> void:
	if new_state == state:
		return
	state = new_state
	_apply()
	state_changed.emit(state)


func _apply() -> void:
	solid.collision_layer = Layers.PHYS_VEIL_SOLID if is_solid() else 0
	shimmer.visible = is_solid()
