class_name StateMachine
extends Node
## Node-based finite state machine. Child [State] nodes are the states; their node names are the
## state ids ([code]&"Idle"[/code], [code]&"Roll"[/code]...).
##
## The owning actor calls [method setup] once and then [method physics_update] from its own
## [code]_physics_process[/code], so the actor controls execution order.

signal state_changed(old_state: StringName, new_state: StringName)

@export var initial_state: State

var current: State
var states: Dictionary[StringName, State] = {}


## Collects child states, hands them the actor, and enters [member initial_state].
func setup(actor: Node) -> void:
	for child: Node in get_children():
		var state: State = child as State
		if state == null:
			continue
		states[StringName(state.name)] = state
		state.machine = self
		state.setup(actor)
	assert(initial_state != null, "StateMachine '%s' has no initial_state" % get_path())
	current = initial_state
	current.time_in_state = 0.0
	current.enter({})


## Switches to [param state_name]. Unknown names are programmer errors.
func transition_to(state_name: StringName, msg: Dictionary = {}) -> void:
	var next: State = states.get(state_name) as State
	assert(next != null, "Unknown state '%s' in %s" % [state_name, get_path()])
	if next == null:
		return
	var old_name: StringName = current_name()
	current.exit()
	current = next
	current.time_in_state = 0.0
	current.enter(msg)
	state_changed.emit(old_name, state_name)


## Ticks the active state.
func physics_update(delta: float) -> void:
	if current == null:
		return
	current.time_in_state += delta
	current.physics_update(delta)


## Id of the active state.
func current_name() -> StringName:
	return StringName(current.name) if current != null else &""
