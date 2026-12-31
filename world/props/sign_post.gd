class_name SignPost
extends StaticBody3D
## Readable sign. Shows its text as a message (Phase 4: dialogue box).

@export_multiline var text: String = ""


func _ready() -> void:
	(%Interactable as Interactable).interacted.connect(_on_interacted)


func _on_interacted(_actor: Node3D) -> void:
	Events.toast_requested.emit(text, -1)
