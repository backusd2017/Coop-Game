extends Node
## Game mode, party and "who controls whom" (ARCHITECTURE §3, §5).
##
## Owns solo/co-op switching, drop-in/drop-out and the instant character swap. Holds no UI:
## Main listens to the signals below and shows prompts/toasts.

signal mode_changed(mode: Mode)
signal control_changed(slot: int, character: Protagonist)
## A human slot lost its controller; gameplay should pause until resolved.
signal reconnect_required(slot: int)
signal reconnected(slot: int)

enum Mode { SOLO, CO_OP }

const SWAP_COOLDOWN_S: float = 0.4

var mode: Mode = Mode.SOLO
## Wren first, Sable second. Persistent across zone loads.
var party: Array[Protagonist] = []
var controllers: Array[PlayerController] = []
## While true (zone transitions, cutscenes) swapping and joining are refused.
var transition_locked: bool = false

var _swap_cooldown: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	InputManager.join_requested.connect(_on_join_requested)
	InputManager.slot_disconnected.connect(_on_slot_disconnected)
	InputManager.slot_reconnected.connect(_on_slot_reconnected)


func _process(delta: float) -> void:
	_swap_cooldown = maxf(_swap_cooldown - delta, 0.0)


## Called by Main after it spawns the party and controllers. Resets device routing to solo
## so a fresh Main (game restart, test run) never inherits a stale co-op binding.
func register(new_party: Array[Protagonist], new_controllers: Array[PlayerController]) -> void:
	party = new_party
	controllers = new_controllers
	transition_locked = false
	_swap_cooldown = 0.0
	InputManager.reset_to_solo()


## Solo play: slot 0 drives [param primary_index]; the other hero follows as the AI companion.
func start_solo(primary_index: int = 0) -> void:
	var primary: Protagonist = party[primary_index]
	controllers[1].release()
	controllers[0].control(primary, false)
	for hero: Protagonist in party:
		if hero != primary:
			hero.companion_brain.set_leader(primary)
			hero.companion_brain.follow()
	_set_mode(Mode.SOLO)
	control_changed.emit(0, primary)


func is_coop() -> bool:
	return mode == Mode.CO_OP


func get_controlled(slot: int) -> Protagonist:
	return controllers[slot].character if slot < controllers.size() else null


func get_partner(hero: Protagonist) -> Protagonist:
	for other: Protagonist in party:
		if other != hero:
			return other
	return null


## In solo, the AI-driven hero. Null in co-op.
func get_companion() -> Protagonist:
	return get_partner(get_controlled(0)) if mode == Mode.SOLO else null


## Instant control swap (solo only). Returns true on success.
func request_swap(slot: int) -> bool:
	if mode != Mode.SOLO or slot != 0 or transition_locked or _swap_cooldown > 0.0:
		return false
	if get_tree().paused:
		return false
	var current: Protagonist = get_controlled(0)
	var other: Protagonist = get_partner(current)
	if current == null or other == null or not other.can_take_control():
		return false
	controllers[0].control(other, true)
	# The hero we left keeps helping: it follows the new leader (Phase 2: holds if on a HoldPoint).
	current.companion_brain.set_leader(other)
	current.companion_brain.follow()
	_swap_cooldown = SWAP_COOLDOWN_S
	control_changed.emit(0, other)
	Events.active_character_swapped.emit(0, other)
	Events.toast_requested.emit("Now playing as %s" % other.display_name(), 0)
	return true


## Companion Command button. Phase 1 placeholder: toggles Follow / Hold. (Phase 2: tap =
## Synergy!, hold = command wheel; co-op = ping.)
func companion_command(slot: int) -> void:
	if mode != Mode.SOLO or slot != 0:
		return
	var companion: Protagonist = get_companion()
	if companion == null:
		return
	companion.companion_brain.toggle_hold()
	Events.toast_requested.emit(
			"%s: %s" % [companion.display_name(), companion.companion_brain.mode_label()], 0)


## Drop-in: Player 2 joins on [param pad] and takes the hero Player 1 isn't using.
func join(pad: int) -> bool:
	if mode == Mode.CO_OP or transition_locked or controllers.size() < 2 or pad < 0:
		return false
	var p1_hero: Protagonist = get_controlled(0)
	var p2_hero: Protagonist = get_partner(p1_hero)
	if p2_hero == null:
		return false
	var p1_pads: Array[int] = []
	var p1_last_pad: int = InputManager.last_used_pad(0)
	if p1_last_pad >= 0 and p1_last_pad != pad and Input.get_connected_joypads().has(p1_last_pad):
		p1_pads.append(p1_last_pad)
	InputManager.assign(0, DeviceBinding.new(true, p1_pads))
	InputManager.assign(1, DeviceBinding.new(false, [pad]))
	controllers[1].control(p2_hero, false)
	controllers[1].camera.snap_behind()
	_set_mode(Mode.CO_OP)
	control_changed.emit(1, p2_hero)
	Events.player_joined.emit(1, pad)
	Events.toast_requested.emit("Player 2 joined as %s" % p2_hero.display_name(), -1)
	return true


## Drop-out: Player 2 leaves; their hero becomes the AI companion again.
func leave(slot: int) -> void:
	if mode != Mode.CO_OP or slot != 1:
		return
	var hero: Protagonist = get_controlled(1)
	controllers[1].release()
	InputManager.reset_to_solo()
	if hero != null:
		hero.companion_brain.set_leader(get_controlled(0))
		hero.companion_brain.follow()
	_set_mode(Mode.SOLO)
	control_changed.emit(1, null)
	Events.player_left.emit(1)
	Events.toast_requested.emit("Player 2 left — %s rejoins as your companion" % (
			hero.display_name() if hero != null else "partner"), -1)


## Debug F2: join on the best free pad, or leave if already in co-op.
func debug_toggle_join() -> void:
	if mode == Mode.CO_OP:
		leave(1)
		return
	var pad: int = InputManager.suggest_join_pad()
	if pad < 0:
		Events.toast_requested.emit("No controller available for Player 2", -1)
		return
	join(pad)


## Places the party at [param spawn]: slot 0's hero on the main marker, the partner beside it.
func place_party(spawn: SpawnPoint) -> void:
	var lead: Protagonist = get_controlled(0) if get_controlled(0) != null else party[0]
	lead.teleport(spawn.get_spawn_transform(0))
	var partner: Protagonist = get_partner(lead)
	if partner != null:
		partner.teleport(spawn.get_spawn_transform(1))
	for controller: PlayerController in controllers:
		if controller.character != null:
			controller.camera.snap_behind()


func _set_mode(new_mode: Mode) -> void:
	if mode == new_mode:
		mode_changed.emit(mode)  # re-emit so listeners can resync after a restart
		return
	mode = new_mode
	mode_changed.emit(mode)
	Events.game_mode_changed.emit(mode)


func _on_join_requested(device: int) -> void:
	join(device)


func _on_slot_disconnected(slot: int) -> void:
	reconnect_required.emit(slot)


func _on_slot_reconnected(slot: int) -> void:
	reconnected.emit(slot)
