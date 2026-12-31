extends Node
## Game root (ARCHITECTURE §4): builds the shared world host inside pane A, spawns the
## persistent party, wires controllers to cameras, loads the first zone and routes UI signals.

## Zone loaded at startup (unless a test room was launched directly with F6).
@export_file("*.tscn") var default_zone: String = "res://tests/scenes/test_room_phase3.tscn"
@export var wren_scene: PackedScene
@export var sable_scene: PackedScene

const WIPE_FADE_S: float = 0.8
const DEBUG_DREAD_STEP: float = 10.0

var _party: Array[Protagonist] = []

@onready var viewport_manager: ViewportManager = %ViewportManager
@onready var controller_0: PlayerController = %PlayerController0
@onready var controller_1: PlayerController = %PlayerController1
@onready var pause_menu: PauseMenu = %PauseMenu
@onready var toast: Toast = %Toast
@onready var debug_overlay: DebugOverlay = %DebugOverlay
@onready var fader: ScreenFader = %ScreenFader


func _ready() -> void:
	var world_host: Node3D = Node3D.new()
	world_host.name = "WorldHost"
	viewport_manager.world_parent().add_child(world_host)
	var zone_slot: Node3D = Node3D.new()
	zone_slot.name = "ZoneSlot"
	world_host.add_child(zone_slot)
	var party_root: Node3D = Node3D.new()
	party_root.name = "Party"
	world_host.add_child(party_root)
	SceneManager.register_world_host(zone_slot)

	for scene: PackedScene in [wren_scene, sable_scene]:
		var hero: Protagonist = scene.instantiate() as Protagonist
		party_root.add_child(hero)
		_party.append(hero)

	controller_0.setup(0, viewport_manager.pane_a.camera)
	controller_1.setup(1, viewport_manager.pane_b.camera)
	viewport_manager.pane_a.hud.show_commands(controller_0.commands)
	debug_overlay.viewport_manager = viewport_manager

	Session.mode_changed.connect(_on_mode_changed)
	Session.control_changed.connect(_on_control_changed)
	InputManager.binding_changed.connect(_on_binding_changed)
	InputManager.joypad_connected.connect(_on_joypad_connected)
	Settings.setting_changed.connect(_on_setting_changed)
	Events.toast_requested.connect(toast.show_toast)
	Events.party_wiped.connect(_on_party_wiped)

	var controllers: Array[PlayerController] = [controller_0, controller_1]
	Session.register(_party, controllers)
	Session.start_solo()
	SceneManager.load_zone_immediate(SceneManager.consume_boot_zone_path(default_zone), &"start")
	_refresh_huds()
	InputManager.set_mouse_captured(true)
	if not Input.get_connected_joypads().is_empty():
		Events.toast_requested.emit("Player 2: press Start on another controller to join", -1)


func _process(_delta: float) -> void:
	for slot: int in InputManager.MAX_SLOTS:
		if InputManager.is_just_pressed(slot, &"pause"):
			pause_menu.open(slot)
			break
	if InputManager.is_debug_just_pressed(&"debug_split"):
		_toggle_split_orientation()
	if InputManager.is_debug_just_pressed(&"debug_force_join"):
		Session.debug_toggle_join()
	if InputManager.is_debug_just_pressed(&"debug_overlay"):
		debug_overlay.toggle()
	if InputManager.is_debug_just_pressed(&"debug_kill_enemies"):
		for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
			(enemy as EnemyBase).kill()
	_apply_dread_debug_keys()
	_refresh_partner_status()


## F4 / F5 / F6: Dread up, Dread down and Veil sight for the hero in the first pane.
func _apply_dread_debug_keys() -> void:
	var hero: Protagonist = Session.get_controlled(0)
	if hero == null:
		return
	if InputManager.is_debug_just_pressed(&"debug_dread_up"):
		hero.dread.add(DEBUG_DREAD_STEP)
	if InputManager.is_debug_just_pressed(&"debug_dread_down"):
		hero.dread.reduce(DEBUG_DREAD_STEP)
	if InputManager.is_debug_just_pressed(&"debug_veil_sight"):
		hero.veil_vision.set_source(&"debug", not hero.veil_vision.has_source(&"debug"))


func _toggle_split_orientation() -> void:
	var stacked: bool = Settings.get_value(&"split_orientation") == Settings.SplitOrientation.STACKED
	Settings.set_value(&"split_orientation",
			Settings.SplitOrientation.SIDE_BY_SIDE if stacked else Settings.SplitOrientation.STACKED)


func _update_layout() -> void:
	var stacked: bool = Settings.get_value(&"split_orientation") == Settings.SplitOrientation.STACKED
	viewport_manager.set_layout(SplitLayout.layout_for(Session.is_coop(), stacked))


func _refresh_huds() -> void:
	for controller: PlayerController in [controller_0, controller_1]:
		var pane: PlayerPane = (viewport_manager.pane_a if controller.slot == 0
				else viewport_manager.pane_b)
		pane.hud.show_character(controller.character, controller.slot)
		var binding: DeviceBinding = InputManager.get_binding(controller.slot)
		pane.hud.show_device(binding.describe() if binding != null else "")
		if Session.is_coop():
			pane.hud.show_hint("")
		else:
			pane.hud.show_hint("RB / Tab: swap hero   ·   LB / G: Synergy! (hold for commands)")


func _refresh_partner_status() -> void:
	var companion: Protagonist = Session.get_companion()
	var text: String = ""
	if companion != null:
		text = "%s — %s" % [companion.display_name(), companion.companion_brain.mode_label()]
	viewport_manager.pane_a.hud.show_partner(companion, text)
	viewport_manager.pane_b.hud.show_partner(null, "")


## Both heroes down: fade out, reset the room, start again at its spawn point.
func _on_party_wiped() -> void:
	await fader.fade_to(1.0, WIPE_FADE_S).finished
	SceneManager.reload_zone()
	Session.restore_party()
	fader.fade_to(0.0, WIPE_FADE_S)


func _on_mode_changed(_mode: int) -> void:
	_update_layout()
	_refresh_huds()


func _on_control_changed(_slot: int, _hero: Protagonist) -> void:
	_refresh_huds()


func _on_binding_changed(_slot: int) -> void:
	_refresh_huds()


func _on_joypad_connected(_device: int) -> void:
	if not Session.is_coop():
		Events.toast_requested.emit("Controller connected — press Start on it to join as Player 2", -1)


func _on_setting_changed(key: StringName, value: Variant) -> void:
	if key == &"split_orientation":
		Events.split_orientation_changed.emit(value)
		_update_layout()
