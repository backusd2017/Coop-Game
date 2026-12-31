class_name PlayerController
extends Node
## Human driver for one player slot (ARCHITECTURE §5.1).
##
## Each physics tick it converts that slot's input into world space using its own camera and
## writes the controlled hero's [CharacterIntent]. It also feeds its camera rig look input and
## forwards swaps to [code]Session[/code]. Companion commands live in [member commands].

## Exponent applied to right-stick deflection for finer aim near the centre.
const LOOK_STICK_CURVE: float = 1.6

var slot: int = 0
var camera: PlayerCamera
var character: Protagonist
var commands: CompanionCommandInput


func _ready() -> void:
	process_physics_priority = -50
	commands = CompanionCommandInput.new()
	commands.name = "Commands"
	add_child(commands)


func _notification(what: int) -> void:
	# The button that closed a menu is usually still down: B must not also roll, Space not jump.
	if what == NOTIFICATION_UNPAUSED and character != null and InputManager.is_slot_active(slot):
		for action: StringName in PlayerActionMap.CHARACTER_BUTTONS:
			character.intent.sync_held(action, InputManager.is_pressed(slot, action))


func setup(new_slot: int, new_camera: PlayerCamera) -> void:
	slot = new_slot
	commands.slot = new_slot
	camera = new_camera
	camera.controller = self


## Takes control of [param hero]. [param blend_camera] eases the camera instead of cutting.
func control(hero: Protagonist, blend_camera: bool) -> void:
	if hero == character:
		return
	if character != null and character.controller_slot == slot:
		character.set_controller(-1)
	character = hero
	if character != null:
		character.set_controller(slot)
	camera.set_target(character, blend_camera)


func release() -> void:
	control(null, false)


func _physics_process(delta: float) -> void:
	if character == null or not InputManager.is_slot_active(slot):
		return
	var intent: CharacterIntent = character.intent
	intent.advance(delta)

	var stick: Vector2 = InputManager.get_move_vector(slot)
	var basis: Basis = camera.get_planar_basis()
	var move: Vector3 = basis.x * stick.x + basis.z * stick.y
	move.y = 0.0
	intent.move_world = move.limit_length(1.0)
	intent.view_forward = -basis.z

	for action: StringName in PlayerActionMap.CHARACTER_BUTTONS:
		intent.set_held(action, InputManager.is_pressed(slot, action))
	for action: StringName in PlayerActionMap.WHEEL_BUTTONS:
		# Already let go within this frame, so set_held() above never saw it.
		if InputManager.is_just_pressed(slot, action) and not InputManager.is_pressed(slot, action):
			intent.press(action)
	var locked: LockOnTarget = character.lock_on.target
	intent.aim_point = locked.global_position if locked != null else camera.get_aim_point()

	if InputManager.is_just_pressed(slot, &"swap_character"):
		Session.request_swap(slot)


## Orbit input for this frame in degrees (x = yaw right, y = pitch down). Called by the camera
## every render frame so mouse look stays smooth at any refresh rate.
func get_look_input(delta: float) -> Vector2:
	if commands.is_open:
		return Vector2.ZERO  # the stick is choosing a command
	var stick: Vector2 = InputManager.get_camera_vector(slot)
	if stick.length_squared() > 0.0:
		stick = stick.normalized() * pow(minf(stick.length(), 1.0), LOOK_STICK_CURVE)
	var stick_speed: float = Settings.get_slot_value(&"stick_look_speed", slot)
	var look: Vector2 = stick * stick_speed * delta
	var mouse_sensitivity: float = Settings.get_value(&"mouse_sensitivity")
	look += InputManager.consume_mouse_delta(slot) * mouse_sensitivity
	if Settings.get_slot_value(&"invert_x", slot):
		look.x = -look.x
	if Settings.get_slot_value(&"invert_y", slot):
		look.y = -look.y
	return look


func is_camera_reset_just_pressed() -> bool:
	return InputManager.is_just_pressed(slot, &"camera_reset")
