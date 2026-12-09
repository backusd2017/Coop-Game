class_name VisualProfile
extends Resource
## Per-model mapping from standard animation hooks / sockets to whatever the imported model
## actually contains (docs/ASSET_SWAP_GUIDE.md §5.2). Gameplay never sees clip or bone names.

## Path to the AnimationPlayer, relative to [code]VisualRoot/ModelOffset[/code].
## Empty = no clips: the procedural greybox animator is used instead.
@export var animation_player_path: NodePath
## Standard hook → clip name in the AnimationPlayer (e.g. &"run" → &"Armature|Run_Fast").
@export var hook_map: Dictionary[StringName, StringName] = {}
## Optional per-hook playback multiplier.
@export var hook_speed: Dictionary[StringName, float] = {}
## Standard socket → bone name in the model's Skeleton3D (e.g. &"hand_r" → &"RightHand").
@export var socket_bones: Dictionary[StringName, StringName] = {}
## Optional per-socket nudge (e.g. grip alignment).
@export var socket_offsets: Dictionary[StringName, Transform3D] = {}
## Default crossfade in seconds.
@export var default_blend: float = 0.15
