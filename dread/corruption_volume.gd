class_name CorruptionVolume
extends Area3D
## Tainted ground: heroes standing in it gain Dread.

@export var dread_per_s: float = 8.0


func _ready() -> void:
	collision_layer = Layers.PHYS_TRIGGER
	collision_mask = Layers.PHYS_PROTAGONIST


func _physics_process(delta: float) -> void:
	for body: Node3D in get_overlapping_bodies():
		var hero: Protagonist = body as Protagonist
		if hero != null and not hero.is_downed():
			hero.dread.add(dread_per_s * delta)
