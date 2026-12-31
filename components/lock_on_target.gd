class_name LockOnTarget
extends Node3D
## Something a hero can lock onto. Place it at chest height; its position is the aim anchor.

enum Kind { ENEMY, NPC, OBJECT }

@export var kind: Kind = Kind.ENEMY
## Higher wins ties; hostile targets get a large bonus on top.
@export var priority: float = 0.0
@export var max_distance: float = 15.0
@export var hostile: bool = false
## Reticle height above the anchor.
@export var reticle_height: float = 1.0
@export var enabled: bool = true


func _ready() -> void:
	add_to_group(&"lock_on_targets")
