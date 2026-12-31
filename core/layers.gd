class_name Layers
extends RefCounted
## Single source of truth for render and physics layer bits (ARCHITECTURE §15).
##
## Never write a raw bitmask anywhere else. Layer names are mirrored in Project Settings so the
## inspector shows the same names.

# --- Render layers (VisualInstance3D.layers / Camera3D.cull_mask) -------------------------------
const RENDER_STORYBOOK: int = 1 << 0
const RENDER_UNSEEN: int = 1 << 1
const RENDER_STORYBOOK_VEILABLE: int = 1 << 2
const RENDER_PRIVATE_A: int = 1 << 3
const RENDER_PRIVATE_B: int = 1 << 4
const RENDER_DREAD_REVEAL: int = 1 << 5
const RENDER_DEBUG: int = 1 << 18
const RENDER_EDITOR_ONLY: int = 1 << 19

# --- Physics layers ------------------------------------------------------------------------------
const PHYS_TERRAIN: int = 1 << 0
const PHYS_PROPS_DYNAMIC: int = 1 << 1
const PHYS_PROTAGONIST: int = 1 << 2
const PHYS_ENEMY: int = 1 << 3
const PHYS_NPC: int = 1 << 4
const PHYS_HITBOX: int = 1 << 5
const PHYS_HURTBOX: int = 1 << 6
const PHYS_INTERACTABLE: int = 1 << 7
const PHYS_LOCK_ON: int = 1 << 8
const PHYS_VEIL_SOLID: int = 1 << 9
const PHYS_SPELL: int = 1 << 10
const PHYS_TRIGGER: int = 1 << 11
const PHYS_PROJECTILE: int = 1 << 12
const PHYS_CAMERA_BLOCKER: int = 1 << 13
const PHYS_AI_BARRIER: int = 1 << 14

# --- Common masks --------------------------------------------------------------------------------
## What a protagonist's body collides with (protagonists never collide with each other).
const MASK_PROTAGONIST_BODY: int = (
		PHYS_TERRAIN | PHYS_PROPS_DYNAMIC | PHYS_ENEMY | PHYS_NPC | PHYS_VEIL_SOLID)
## What an enemy's body collides with.
const MASK_ENEMY_BODY: int = (
		PHYS_TERRAIN | PHYS_PROPS_DYNAMIC | PHYS_PROTAGONIST | PHYS_ENEMY | PHYS_AI_BARRIER)
## What the camera spring arm collides with.
const MASK_CAMERA: int = PHYS_TERRAIN | PHYS_CAMERA_BLOCKER
## What counts as standable ground for ledge probes and AI.
const MASK_GROUND: int = PHYS_TERRAIN | PHYS_PROPS_DYNAMIC | PHYS_VEIL_SOLID


## Private render layer for a character id (reticles, hallucinations, character-only hints).
static func private_render_layer(character_id: StringName) -> int:
	match character_id:
		&"wren":
			return RENDER_PRIVATE_A
		&"sable":
			return RENDER_PRIVATE_B
	return 0


## Camera cull mask for a pane viewing [param character_id] (ARCHITECTURE §15.3).
static func camera_cull_mask(
		character_id: StringName, has_veil_sight: bool, dread_tier: int, show_debug: bool) -> int:
	var mask: int = RENDER_STORYBOOK | private_render_layer(character_id)
	mask |= RENDER_UNSEEN if has_veil_sight else RENDER_STORYBOOK_VEILABLE
	if dread_tier >= 2:
		mask |= RENDER_DREAD_REVEAL
	if show_debug:
		mask |= RENDER_DEBUG
	return mask
