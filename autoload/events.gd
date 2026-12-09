extends Node
## Global signal bus for cross-cutting events only (ARCHITECTURE §16.1).
##
## Holds no state and no logic. Local relationships use direct signals instead.

@warning_ignore_start("unused_signal")

# --- Session / players ---------------------------------------------------------------------------
signal player_joined(slot: int, device: int)
signal player_left(slot: int)
signal game_mode_changed(mode: int)
signal active_character_swapped(slot: int, character: Node3D)
signal split_orientation_changed(orientation: int)

# --- Systems (later phases) -------------------------------------------------------------------
signal dread_tier_changed(character: Node3D, old_tier: int, new_tier: int)
signal veil_sight_changed(character: Node3D, has_sight: bool)
signal synergy_triggered(recipe_id: StringName, position: Vector3, casters: Array[Node3D])
signal enemy_defeated(enemy_id: StringName, position: Vector3)
signal boss_defeated(boss_id: StringName)
signal checkpoint_activated(lantern_id: StringName)
signal party_wiped
signal slice_completed

# --- UI feedback ------------------------------------------------------------------------------
## Short on-screen message. [param slot] -1 = global toast.
signal toast_requested(text: String, slot: int)

@warning_ignore_restore("unused_signal")
