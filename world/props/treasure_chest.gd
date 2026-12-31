class_name TreasureChest
extends StaticBody3D
## Opens once and heals whoever opened it (Phase 4: gives items and remembers being opened).

const OPEN_ANGLE_RAD: float = 1.9
const OPEN_S: float = 0.5

@export var message: String = "Honeycake! Hearts restored"

@onready var _interactable: Interactable = %Interactable
@onready var _lid: Node3D = %Lid


func _ready() -> void:
	_interactable.interacted.connect(_on_interacted)


func _on_interacted(actor: Node3D) -> void:
	_interactable.enabled = false
	create_tween().tween_property(_lid, ^"rotation:x", OPEN_ANGLE_RAD, OPEN_S)
	var hero: Protagonist = actor as Protagonist
	if hero != null:
		hero.health.heal(hero.health.max_health)
	Events.toast_requested.emit(message, -1)
