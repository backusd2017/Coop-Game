class_name State
extends Node
## One state of a [StateMachine]. Subclasses override the virtual hooks below.
##
## States must never [code]await[/code] inside [method physics_update]: keep timers as fields
## (e.g. [member time_in_state]) so any state can be interrupted cleanly.

## The machine that owns this state (set by [method StateMachine.setup]).
var machine: StateMachine
## Seconds since [method enter] was last called. Maintained by the machine.
var time_in_state: float = 0.0


## Called once by the machine after the owning actor is ready. Override to cache typed refs.
func setup(_actor: Node) -> void:
	pass


## Called when the machine switches into this state. [param _msg] carries optional parameters.
func enter(_msg: Dictionary) -> void:
	pass


## Called when the machine switches away from this state.
func exit() -> void:
	pass


## Called every physics tick while active.
func physics_update(_delta: float) -> void:
	pass


## Convenience wrapper around [method StateMachine.transition_to].
func transition_to(state_name: StringName, msg: Dictionary = {}) -> void:
	machine.transition_to(state_name, msg)
