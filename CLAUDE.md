# CLAUDE.md — Project Guide for AI & Human Contributors

> **Working title:** *Lanternbound* (placeholder) — a 3D co-op action-adventure RPG in the classic
> lock-on, dungeon-and-tool tradition. Cozy storybook fantasy on the surface, eldritch horror
> underneath. This is an **original IP**: no names, characters, art, music, or levels from any
> existing franchise. "Inspired by" means genre and mechanics only.

Read this file first. Then read `docs/ARCHITECTURE.md` before touching gameplay code, and
`docs/ASSET_SWAP_GUIDE.md` before touching anything under `VisualRoot`.

---

## 1. Current Status

| Phase | Scope | Status |
|------|-------|--------|
| 0 | Architecture, conventions, plan (this doc + `docs/`) | ✅ Done |
| 1 | Core project, viewport manager (split/solo), dual-controller input, swap, movement + camera | ✅ Done |
| 2 | Lock-on, melee/shield/dodge, enemy dummy, AI companion | ✅ Done |
| 3 | Magic, Dread, synergies, Veil layers | ✅ Done — awaiting playtest feedback & approval |
| 4 | WorldState, zones, dialogue, inventory | ⏳ |
| 5 | Vertical slice: Bramblewick Clearing + Root-Chapel | ⏳ |

Full checklist: `docs/ROADMAP.md`. **Never start the next phase without explicit approval.**

---

## 2. Tech Stack (pinned)

- **Engine:** Godot **4.7+**, GDScript only (no C#, no GDExtension unless agreed).
- **Physics:** Jolt (`physics/3d/physics_engine = "Jolt Physics"`), 60 Hz physics tick,
  **physics interpolation ON** (`physics/common/physics_interpolation = true`).
- **Renderer:** Forward+.
- **Tests:** [GUT](https://github.com/bitwes/Gut) for pure-logic unit tests (vendored in
  `addons/gut/` in Phase 1). Feel is verified by the manual checklists in `docs/ROADMAP.md`.
- **Platforms:** Windows / Linux / macOS. Input: up to 2 gamepads + keyboard/mouse fallback.

---

## 3. How to Run & Test

```bash
# Open in editor
godot --path . --editor

# Run the game (Main scene)
godot --path .

# Run a specific test room
godot --path . res://tests/scenes/test_room_phase3.tscn

# Headless import / parse check (catches script errors without a window)
godot --headless --path . --import --quit

# All tests (GUT): unit + integration, dirs from .gutconfig.json
godot --headless --path . -s addons/gut/gut_cmdln.gd -gconfig=res://.gutconfig.json
# (add --fixed-fps 60 to run them in simulated time, many times faster)

# Boot the game headless for a few seconds (catches runtime script errors)
godot --headless --path . --quit-after 300
```

Tests live in `tests/unit/` (pure logic) and `tests/integration/` (boots `main.tscn` and drives it
with simulated input via `Input.action_press` / `Input.parse_input_event`; shared setup and helpers
are in `phase1_test_base.gd` … `phase3_test_base.gd`).

In the editor: **F5** runs `main/main.tscn`; **F6** runs the open scene (each test room is
self-contained and spawns its own party + viewport manager).

### Debug keys (debug builds only, `OS.is_debug_build()`)

F1–F7 work now; the others arrive with the phase that adds their system.

| Key | Effect |
|-----|--------|
| F1 | Toggle split orientation (side-by-side ↔ stacked) |
| F2 | Force-join P2 on the next unassigned gamepad / force-leave P2 |
| F3 | Debug overlay (states, intents, dread, lock-on, device map) |
| F4 / F5 | Dread +10 / −10 on the character the first pane views |
| F6 | Toggle Veil sight on that character |
| F7 | Kill all enemies in zone |
| F8 | Grant all items & spells |
| F9 | Zone / spawn-point picker |
| F10 | Toggle free-fly debug camera in pane A |

---

## 4. Folder Structure (feature-first)

Scripts live **next to the scene they drive**. Authored content (stats, dialogue, recipes) lives in
`data/`. Imported art lives in `assets/`. Nothing gameplay-related lives in `assets/`.

```
res://
├── project.godot
├── CLAUDE.md · README.md · docs/
├── addons/                  # third-party only (gut/)
├── autoload/                # singletons — see ARCHITECTURE §3
├── core/                    # base classes & shared helpers
│   ├── layers.gd            # class_name Layers — ALL render/physics layer constants
│   ├── state_machine/       # StateMachine, State
│   ├── conditions.gd        # shared condition evaluator (dialogue, gates, AI)
│   └── visual/              # VisualRoot, VisualProfile, ProceduralAnimator, greybox materials
├── main/                    # main.tscn, ViewportManager, PlayerPane, PlayerController
├── input/                   # CharacterIntent, DeviceBinding, PlayerController
├── camera/                  # PlayerCamera rig + modes
├── actors/
│   ├── protagonist/         # protagonist.tscn, states/, wren/, sable/ (inherited scenes)
│   ├── companion/           # CompanionBrain + AI states
│   ├── enemies/             # enemy_base + bramble_wretch/, gloomwisp/, hollow_verger/
│   └── npcs/
├── components/              # Health, Dread, Hurtbox, Hitbox, Interactable, LockOn*, VeilVision…
├── combat/                  # DamageInfo, MeleeComboData, AttackStep
├── magic/                   # SpellData, SpellCaster, SpellEntity, Synergy*, spells/, synergies/
├── dread/                   # DreadConfig, CorruptionVolume, SanctuaryLantern, Hallucination*, shader
├── veil/                    # VeilObject, VeilPlatform, VeilLantern beam
├── world/                   # Zone, SpawnPoint, ZoneTransition, props/, zones/
├── dialogue/                # DialogueGraph, parser, runner helpers
├── inventory/               # ItemData + helpers
├── ui/                      # hud/, menus/, theme/
├── shaders/                 # shared shaders
├── data/                    # .tres / .json authored content
│   ├── characters/ spells/ synergies/ items/ enemies/ zones/ quests/ config/
│   └── dialogue/*.json
├── assets/                  # Tripo3D drop zone + textures/audio/fonts (see ASSET_SWAP_GUIDE)
└── tests/
    ├── unit/                # GUT tests
    └── scenes/              # greybox test rooms per phase
```

---

## 5. Coding Conventions (GDScript)

Follow the official GDScript style guide, plus these project rules.

### 5.1 Typing & naming
- **Static typing everywhere.** Every var, param, and return is typed. Use typed arrays
  (`Array[LockOnTarget]`) and typed dictionaries (`Dictionary[StringName, int]`).
  Project setting `debug/gdscript/warnings/untyped_declaration` = **Error**.
- Files & folders: `snake_case` (`lock_on_component.gd`, `player_pane.tscn`).
- `class_name`, node names, enums: `PascalCase`. Constants & enum values: `UPPER_SNAKE`.
- Private members: leading underscore (`_velocity_target`).
- Signals: past tense / event-style (`health_changed`, `died`, `target_changed`).
- **IDs are `StringName` literals:** `&"attack"`, `&"bramblewick.met_lamplighter"`, `&"idle"`.
- Autoloads have **no** `class_name` (avoids global-name clashes); access by autoload name.

### 5.2 Script layout order
`class_name` → `extends` → `##` doc comment → signals → enums → constants → `@export`s
(grouped with `@export_group`) → public vars → private vars → `@onready` vars →
`_init` → `_ready` → other virtuals → public methods → private methods.

### 5.3 Architecture rules (non-negotiable)
1. **Call down, signal up.** Parents call methods on children; children emit signals. No
   `get_parent().get_parent()` chains. Cross-scene references use typed `@export` nodes or
   `%UniqueName` within a scene.
2. **Gameplay never reads `Input` directly.** Characters consume a `CharacterIntent` filled by
   either a `PlayerController` (human) or a `CompanionBrain` (AI). Only `InputManager` touches raw
   `InputEvent`s and device IDs. This is what makes swap, drop-in/out, and AI parity work.
3. **Presentation is isolated in `VisualRoot`.** No gameplay logic, collision, hitboxes, or
   gameplay markers inside `VisualRoot`. Gameplay timing comes from data (`AttackStep`), never
   from animation events. See `docs/ASSET_SWAP_GUIDE.md`.
4. **Layers via constants only.** Use `Layers.RENDER_UNSEEN`, `Layers.PHYS_HURTBOX`, etc. from
   `core/layers.gd`. Never write a magic bitmask. Layer names are also set in Project Settings.
5. **Data-driven content.** Stats, spells, synergy recipes, items, zones, quests → `Resource`
   (`.tres`) in `data/`. Dialogue → JSON in `data/dialogue/`. Code reads data; data never
   contains code.
6. **The global `Events` bus is for cross-cutting events only** (mode changes, synergy
   triggered, dread tier changed, zone loaded). Local relationships use direct signals.
7. **Physics in `_physics_process`, presentation in `_process`.** Cameras and visual smoothing
   read `get_global_transform_interpolated()`. Execution order is fixed by
   `process_physics_priority` (ARCHITECTURE §15).
8. **No `await` inside state-machine physics logic.** Use state-local timers/accumulators so
   states can be interrupted cleanly (hit-stun, swap, zone change).
9. **Errors:** `assert()` for programmer errors; `push_error()`/`push_warning()` for bad content
   (missing hook, unknown flag). Never silently ignore missing data.
10. **Keep files focused:** one class per file, aim < 300 lines. Split states into their own
    files under `states/`.

### 5.4 Signals & connections
- Connect in code with callables: `health.died.connect(_on_died)`. No string-based connects.
- Signal contracts are documented in ARCHITECTURE §16 — update that table when adding one.

### 5.5 Comments & docs
- `##` doc comments on every `class_name` script and public method.
- Explain *why*, not *what*. Tuning constants carry units: `const ROLL_DURATION_S := 0.45`.

---

## 6. Input Map Standards

Canonical actions are defined **once** in `project.godot` (device = all). At boot,
`InputManager` clones each into per-slot actions `p0_<action>` / `p1_<action>` bound to that
slot's devices. Gameplay asks its `CharacterIntent`, never the raw action.

Face buttons use positional names (South/West/North/East) — labels shown in-game adapt to the
detected pad (Xbox / PlayStation / Switch Pro).

| Action | Gamepad | Keyboard / Mouse | Behaviour |
|--------|---------|------------------|-----------|
| `move_*` (4) | Left stick | W A S D | Analog walk → run; deadzone 0.2 |
| `camera_*` (4) | Right stick | Mouse motion / arrow keys | Orbit; invert-Y per player |
| `jump` | South (A / ✕) | Space | Jump (≈ 0.8 m high, ≈ 3 m far at a run). Never automatic |
| `context_action` | East (B / ○) | Ctrl | Talk/Open/Push/Climb; else roll; locked-on + dir → side-hop / backflip |
| `attack` | West (X / □) | LMB | Tap = 3-hit combo; hold ≥0.6 s = charge spin |
| `cast_spell` | North (Y / △) | E | Cast selected spell |
| `use_item` | L3 | F | Use selected quick item (Phase 3: raise / lower Wren's Veil Lantern) |
| `lock_on` | LT / L2 | Q or MMB | Lock-on (hold or toggle — setting) |
| `shield` | RT / R2 | RMB | Hold to block; early raise = parry |
| `companion_command` | LB / L1 | G | Solo: tap = Synergy! (partner casts the matching spell), hold = command wheel. Co-op: ping |
| `swap_character` | RB / R1 | Tab | Solo only: instant control swap |
| `spell_next` / `spell_prev` | D-pad → / ← | Wheel ↓ / ↑ (1–3 direct) | Cycle spells |
| `item_next` / `item_prev` | D-pad ↓ / ↑ | R | Cycle quick items |
| `camera_reset` | R3 | C | Snap camera behind character |
| `pause` | Start / Options | Esc | Pause; on an unassigned pad = **drop-in join** |
| `inventory` | Back / View | I | Inventory & equipment screen |
| `debug_*` | — | F1–F10 | Debug builds only (§3) |

Menus use Godot's built-in `ui_*` actions (any device). Godot gives `ui_accept` / `ui_cancel` no
gamepad button by default, so `project.godot` overrides them: South (A / ✕) = accept, East (B / ○)
= back.

---

## 7. Greybox Color Code

Every placeholder uses `core/visual/greybox/*.tres` materials so the scene reads at a glance.

| Thing | Color | Hex |
|-------|-------|-----|
| Protagonist A — Wren (Astral Loom) | Warm gold | `#E8B84A` |
| Protagonist B — Sable (Void Ink) | Deep violet | `#6B3FA0` |
| Enemies | Crimson | `#C0392B` |
| Mini-boss | Dark crimson + magenta trim | `#7B1E2B` / `#D63384` |
| NPCs | Leaf green | `#5DAA68` |
| Interactables (chest, lever, plate, block) | Orange | `#E67E22` |
| Walkable ground | Moss / light grey | `#8FA77A` / `#B8B8B0` |
| Walls / cliffs | Mid grey | `#7A7A80` |
| Veil (Unseen realm) geometry | Translucent cyan, emissive | `#3FE0D0` |
| Dread-revealed eldritch geometry | Magenta-black, emissive | `#8E1A6B` |
| Hazards | Red-orange | `#FF5A1F` |
| Wren's spells / Sable's spells | Gold-white / ink-violet emissive | `#FFF3C4` / `#3A1458` |
| Sanctuary Lantern | Amber emissive | `#FFB347` |
| Triggers & volumes (editor only) | Translucent blue | `#3A7BD5` @ 25% |

Every greybox actor also has a **nose cone pointing −Z** so facing is visible.

---

## 8. Git Workflow

- Work on the branch you're given; one phase ≈ one reviewable set of commits.
- Commit messages: imperative, phase-prefixed — `[P1] Add ViewportManager split/solo layouts`.
- Never commit `.godot/`, exports, or secrets. Large binaries (`.glb`, `.fbx`, textures, audio):
  see Git LFS note in `docs/ASSET_SWAP_GUIDE.md`.
- Don't create PRs unless asked.

---

## 9. Definition of Done (every phase)

1. Headless import is clean (no script errors / warnings-as-errors).
2. GUT unit tests pass for any pure-logic system added.
3. A greybox test room in `tests/scenes/` exercises every feature of the phase.
4. `docs/ARCHITECTURE.md` updated if a node tree, signal, layer, or autoload changed.
5. The phase's manual test checklist (in `docs/ROADMAP.md`) is handed to the user.
6. Stop and wait for approval.
