class_name SanctuaryLantern
extends StaticBody3D
## Safe light: washes Dread away, refills Lumen and becomes the place the party returns to after
## a wipe. (Phase 4: also saves the game.)

const CLEANSE_S: float = 1.5
const LIT_ENERGY: float = 4.0

## Also the spawn id of the SpawnPoint in this scene.
@export var lantern_id: StringName = &"lantern"

@onready var _interactable: Interactable = %Interactable
@onready var _spawn: SpawnPoint = %SpawnPoint
@onready var _light: OmniLight3D = %Light


func _ready() -> void:
	add_to_group(&"sanctuary_lanterns")
	add_to_group(&"light_sources")
	_spawn.spawn_id = lantern_id
	_interactable.interacted.connect(_on_interacted)


func _on_interacted(_actor: Node3D) -> void:
	for hero: Protagonist in Session.party:
		if not hero.is_downed():
			hero.dread.cleanse_over(CLEANSE_S)
			hero.lumen.refill()
	create_tween().tween_property(_light, ^"light_energy", LIT_ENERGY, CLEANSE_S)
	Events.checkpoint_activated.emit(lantern_id)
	Events.toast_requested.emit("The lantern's light calms you. You'll return here if you fall", -1)
