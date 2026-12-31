class_name Interactable
extends Node3D
## Something a hero can use with the context button: signs, chests, a downed partner…

signal interacted(actor: Node3D)

## Verb shown in the HUD prompt, e.g. "Open".
@export var prompt: String = "Use"
@export var radius_m: float = 1.8
## Seconds the button must be held; 0 = a tap.
@export var hold_s: float = 0.0
@export var enabled: bool = true
## When several are in reach the highest wins, then the nearest.
@export var priority: int = 0

## 0..1 while someone is holding the button (HUD).
var progress: float = 0.0


func _ready() -> void:
	add_to_group(&"interactables")


## Override to add conditions.
func can_interact(_actor: Protagonist) -> bool:
	return enabled


## Performs the interaction.
func interact(actor: Protagonist) -> void:
	progress = 0.0
	interacted.emit(actor)
