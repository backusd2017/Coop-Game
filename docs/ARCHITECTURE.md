# Architecture

Technical blueprint for the vertical slice and the systems it must scale into. Conventions live in
`CLAUDE.md`; asset rules in `docs/ASSET_SWAP_GUIDE.md`; task order in `docs/ROADMAP.md`.

**Contents**
1. [Guiding principles](#1-guiding-principles)
2. [Project settings](#2-project-settings)
3. [Autoloads](#3-autoloads)
4. [Main scene & ViewportManager](#4-main-scene--viewportmanager)
5. [Players, controllers, intents & devices](#5-players-controllers-intents--devices)
6. [Protagonist](#6-protagonist)
7. [Camera rig](#7-camera-rig)
8. [Lock-on](#8-lock-on)
9. [Combat](#9-combat)
10. [AI companion](#10-ai-companion)
11. [Enemies & mini-boss](#11-enemies--mini-boss)
12. [Magic & synergies](#12-magic--synergies)
13. [Dread](#13-dread)
14. [The Veil](#14-the-veil)
15. [Layers, groups & execution order](#15-layers-groups--execution-order)
16. [Signal contracts](#16-signal-contracts)
17. [WorldState & saves](#17-worldstate--saves)
18. [SceneManager & zones](#18-scenemanager--zones)
19. [Dialogue](#19-dialogue)
20. [Inventory, items & conditions](#20-inventory-items--conditions)
21. [UI & HUD](#21-ui--hud)
22. [Vertical slice content map](#22-vertical-slice-content-map)
23. [Risks & open questions](#23-risks--open-questions)

---

## 1. Guiding Principles

1. **One world, many eyes.** There is exactly one `World3D`. Split-screen, the Veil, Dread
   hallucinations and per-player reticles are all *views* of it — selected by per-camera
   `cull_mask` and per-pane post-processing — never duplicated scenes.
2. **Pawns don't know who drives them.** Protagonists consume a `CharacterIntent`. A human
   `PlayerController` or an AI `CompanionBrain` writes it. Swapping control, drop-in/out and AI
   parity all reduce to "who writes this intent."
3. **Gameplay owns truth; visuals decorate it.** Collision, hitboxes, gameplay markers and
   timings live on the actor root. `VisualRoot` only plays named animation hooks.
4. **Content is data.** New spells, synergies, items, zones, quests and conversations are new
   `.tres`/`.json` files, not new code paths.
5. **Persistent party, swappable zones.** The two protagonists live above the zone and survive
   zone loads; zones are disposable scenes.

```mermaid
flowchart TB
  subgraph Autoloads
    Settings --- Events
    InputManager --- Session
    WorldState --- SceneManager
    DialogueManager --- AudioDirector
  end
  subgraph Main["main.tscn"]
    VM[ViewportManager] --> PA[PlayerPane A]
    VM --> PB[PlayerPane B]
    PC0[PlayerController 0]
    PC1[PlayerController 1]
  end
  subgraph World["Shared World3D (under Pane A SubViewport)"]
    WH[WorldHost] --> ZS[ZoneSlot: current zone]
    WH --> Party[Party: Wren + Sable]
  end
  InputManager -->|per-slot actions| PC0 & PC1
  Session -->|binds slot → character| PC0 & PC1
  PC0 & PC1 -->|CharacterIntent| Party
  SceneManager -->|instances| ZS
  PA -->|CameraRig follows| Party
  PB -->|CameraRig follows| Party
```

---

## 2. Project Settings

| Setting | Value | Why |
|--------|-------|-----|
| `application/run/main_scene` | `res://main/main.tscn` | |
| `rendering/renderer/rendering_method` | `forward_plus` | |
| `physics/3d/physics_engine` | `Jolt Physics` | |
| `physics/common/physics_ticks_per_second` | `60` | |
| `physics/common/physics_interpolation` | `true` | Smooth cameras at any refresh rate |
| `display/window/size/viewport_width/height` | `1920 × 1080` | Base UI resolution |
| `display/window/stretch/mode` / `aspect` | `canvas_items` / `expand` | UI scales; 3D renders native |
| `input_devices/pointing/emulate_mouse_from_touch` | `false` | |
| `debug/gdscript/warnings/untyped_declaration` | Error | Enforce static typing |
| Layer names (`layer_names/3d_render/*`, `3d_physics/*`) | §15 tables | Inspector readability |

**SubViewport gotcha:** SubViewports do *not* inherit the project's MSAA/screen-space AA/scaling
settings. `PlayerPane` applies `msaa_3d`, `screen_space_aa`, `scaling_3d_mode`,
`scaling_3d_scale` from `Settings` to its SubViewport explicitly.

---

## 3. Autoloads

Registered in this order (later ones may depend on earlier ones in `_ready`):

| # | Name | Script | Responsibility | Key API |
|---|------|--------|----------------|---------|
| 1 | `Settings` | `autoload/settings.gd` | User settings persisted to `user://settings.cfg` (split orientation, lock-on hold/toggle, invert-Y & sensitivity per slot, Dread FX intensity, render scale, rumble). | `get_value(key)`, `set_value(key, v)`, `setting_changed` |
| 2 | `Events` | `autoload/events.gd` | Global signal bus for cross-cutting events only (§16). No state, no methods. | signals only |
| 3 | `InputManager` | `autoload/input_manager.gd` | Joypad registry, `DeviceBinding` per slot, generation of `p0_*`/`p1_*` actions, join detection, disconnect handling, mouse-delta accumulation, rumble, button-glyph family. The **only** place that handles raw `InputEvent`s. | `get_binding(slot)`, `assign(slot, binding)`, `get_look_delta(slot)`, `action_name(slot, action)`, `rumble(slot, weak, strong, dur)` |
| 4 | `WorldState` | `autoload/world_state.gd` | Flags, inventory, quest stages, per-character persistent stats, persistent-object states, save/load. | §17 |
| 5 | `Session` | `autoload/session.gd` | Game mode (SOLO / CO_OP), party references, slot → character control map, swap, join/leave orchestration, downed/revive & game-over rules. | `mode`, `party`, `get_controlled(slot)`, `swap_active()`, `join(slot, binding)`, `leave(slot)` |
| 6 | `SceneManager` | `autoload/scene_manager.gd` | Zone registry, threaded loading, fade, zone instancing into `WorldHost/ZoneSlot`, spawn placement. | `change_zone(zone_id, spawn_id)`, `current_zone` |
| 7 | `DialogueManager` | `autoload/dialogue_manager.gd` | Loads/caches dialogue JSON → `DialogueGraph`, runs conversations per slot, applies actions, chooses Dread variants. | `start(slot, conversation_id, speaker)`, `advance(slot)`, `choose(slot, idx)` |
| 8 | `AudioDirector` | `autoload/audio_director.gd` | Music crossfades per zone, Dread-layered stems, global SFX one-shots. | `play_zone_music(zone)`, `set_dread_mix(t)` |

`Main` registers its `WorldHost` and `ViewportManager` with `SceneManager`/`Session` on `_ready`
(`SceneManager.register_world_host(host)`), so autoloads never search the tree.

---

## 4. Main Scene & ViewportManager

```
Main (Node)                                   main/main.gd
├── ViewportManager (Control, full rect)      main/viewport_manager.gd
│   ├── PaneA (Control)                       main/player_pane.gd  [slot 0 / solo]
│   │   ├── SubViewportContainer              stretch=true, mouse_filter=IGNORE,
│   │   │   │                                 material = dread/dread_post.gdshader
│   │   │   └── SubViewport                   ← owns the shared World3D
│   │   │       ├── WorldHost (Node3D)
│   │   │       │   ├── ZoneSlot (Node3D)     ← SceneManager instances zones here
│   │   │       │   └── Party (Node3D)        ← Wren & Sable (persistent)
│   │   │       └── CameraRig                 camera/player_camera.tscn
│   │   └── PlayerHUD (Control overlay)       ui/hud/player_hud.tscn
│   ├── PaneB (Control)                       [slot 1]
│   │   ├── SubViewportContainer              same shader material (own instance)
│   │   │   └── SubViewport                   world_3d = PaneA SubViewport.find_world_3d()
│   │   │       └── CameraRig
│   │   └── PlayerHUD
│   └── Divider (ColorRect)                   thin storybook-ink line between panes
├── PlayerController0 (Node)                  input/player_controller.gd
├── PlayerController1 (Node)
├── GlobalUI (CanvasLayer, layer 10)
│   ├── PauseMenu                             ui/menus/pause_menu.tscn
│   ├── JoinToast                             "Press Start to join"
│   ├── ReconnectPrompt
│   └── TransitionFader                       full-screen fade for zone changes
└── DebugOverlay (CanvasLayer, layer 50)      debug builds only
```

### 4.1 Layouts

| Layout | Pane A | Pane B | Pane B SubViewport |
|--------|--------|--------|--------------------|
| `SOLO` | full rect | hidden | `render_target_update_mode = UPDATE_DISABLED` (zero cost) |
| `SPLIT_SIDE_BY_SIDE` (default; "vertical split" — divided by a vertical line) | left half | right half | `UPDATE_ALWAYS` |
| `SPLIT_STACKED` ("horizontal split") | top half | bottom half | `UPDATE_ALWAYS` |

- Layout changes tween pane rects over 0.35 s (cozy, not jarring). Orientation persists in
  `Settings` and is toggled from the pause menu.
- Each layout applies a **camera layout profile** (FOV, `keep_aspect`, distance multiplier) so a
  tall-narrow pane isn't claustrophobic and a wide-short pane isn't fish-eyed. Tuned in Phase 1.

### 4.2 Why this shape
- **Shared world:** the zone and party live under Pane A's SubViewport; Pane B's SubViewport
  points at the same `World3D`. Each `CameraRig` must sit inside the SubViewport it renders to,
  so rigs are *not* children of the characters — they follow by script.
- **Per-pane post-processing for free:** the `SubViewportContainer` draws its viewport texture
  through its `material`, so the Dread shader is applied per pane with no extra passes, and the
  HUD (a sibling overlay) is never distorted.
- **No input through viewports:** containers use `mouse_filter = IGNORE`; gameplay polls intents
  (§5), so SubViewport input propagation is irrelevant.
- **Audio:** each Camera3D is its pane's listener; Godot mixes 3D audio across both listeners.

---

## 5. Players, Controllers, Intents & Devices

### 5.1 Concepts

| Concept | Type | Lives in | Description |
|--------|------|----------|-------------|
| **Slot** | `int` 0/1 | `Session` | A human seat. Slot 0 always exists. Slot 1 exists only in co-op. |
| **DeviceBinding** | `RefCounted` | `InputManager` | `{ uses_keyboard_mouse: bool, joypads: Array[int] }` |
| **PlayerController** | `Node` | `Main` | One per slot. Each physics frame: reads `pN_*` actions + look delta, converts stick input to world space with its camera's basis, writes the controlled character's intent. |
| **CompanionBrain** | `Node` | each Protagonist | AI writer of the same intent. Enabled only when no slot controls that character. |
| **CharacterIntent** | `RefCounted` | each Protagonist | The only input a Protagonist reads. |

```gdscript
class_name CharacterIntent extends RefCounted
var move_world: Vector3          # desired planar direction, length 0..1, already world-space
var look: Vector2                # camera orbit input (humans only; AI leaves zero)
var aim_point: Vector3           # spell/tether aim (camera ray for humans, target for AI)
var held: Dictionary[StringName, bool]
var pressed_at: Dictionary[StringName, float]   # timestamp → input buffer
func is_held(action: StringName) -> bool
func consume(action: StringName, buffer_s: float = 0.15) -> bool  # buffered just-pressed
func held_time(action: StringName) -> float
func clear() -> void
```

Because both humans and AI produce the same intent, the AI can do exactly what a player can do
(no cheats), and an instant swap never leaves a character in an impossible state.

### 5.2 Per-slot action generation
1. `project.godot` defines canonical actions (`attack`, `move_left`, …) with keyboard/mouse
   *and* joypad events, `device = -1` (all devices).
2. On boot and whenever a binding changes, `InputManager` (re)creates `p0_attack`, `p1_attack`, …:
   - joypad events from the template, cloned once **per joypad in the slot's binding** with
     `event.device = <id>`;
   - keyboard/mouse events cloned as-is (`device = -1`) **only** for the slot that owns
     keyboard/mouse. Keys and joypad buttons are different event classes, so a slot's keyboard
     events can never match another slot's pad.
3. Mouse motion isn't an action: `InputManager._input` accumulates it and exposes
   `get_look_delta(slot)` to whichever slot owns keyboard/mouse.

### 5.3 Device policy
- **Solo:** slot 0 binding = keyboard/mouse + *every* connected joypad. Any device plays.
- **Drop-in:** pressing `pause` (Start) on a joypad while in solo → join request. Slot 0 is
  narrowed to keyboard/mouse + the joypad it most recently used; slot 1 gets the joining pad.
  If slot 0 has only been using that same pad, slot 0 keeps it and the join is refused with a
  toast ("Player 1 is using this controller").
- **Drop-out:** "Leave Game" in pause (by slot 1) or slot 1's only pad disconnecting.
  Disconnect → pause + `ReconnectPrompt` ("Reconnect Player 2's controller, or press A to
  continue solo"). Continue → slot 1 removed, its character handed to its `CompanionBrain`,
  layout → `SOLO`.
- **Slot 0 disconnect:** pause + reconnect prompt; any device can resume as slot 0.

```mermaid
sequenceDiagram
  participant Pad as Joypad 1
  participant IM as InputManager
  participant S as Session
  participant VM as ViewportManager
  participant Sable as Sable (CompanionBrain)
  Pad->>IM: Start pressed (unassigned device)
  IM->>S: join_requested(device=1)
  S->>IM: assign(0, kb+pad0) / assign(1, pad1)
  IM->>IM: regenerate p0_*/p1_* actions
  S->>Sable: disable CompanionBrain
  S->>S: PlayerController1.control(Sable)
  S->>VM: set_layout(SPLIT_SIDE_BY_SIDE)
  S-->>Events: player_joined(1, 1) · game_mode_changed(CO_OP)
```

### 5.4 Instant swap (solo)
`swap_character` → `Session.swap_active()`:
1. Rejected if: co-op, dialogue/cutscene/zone change active, target character is downed, or
   swap cooldown (0.4 s) running.
2. `PlayerController0` re-targets to the other character; the old character's `CompanionBrain`
   enables. **Context rule:** if the character you left is standing on a `HoldPoint`
   (pressure plate, lantern pedestal) it enters `HOLD_POSITION`; otherwise `FOLLOW`.
3. Pane A's `CameraRig` re-targets with a 0.35 s positional blend (time never stops).
4. Pane A's post-process + `cull_mask` switch to the new character's Dread & Veil state.
5. `Events.active_character_swapped(slot, character)`.

---

## 6. Protagonist

Both heroes share `actors/protagonist/protagonist.tscn`; `wren.tscn` and `sable.tscn` are
inherited scenes that set `CharacterData` (stats, spell kit, visuals).

| | **Wren** (Protagonist A) | **Sable** (Protagonist B) |
|-|--------------------------|---------------------------|
| School | Astral Loom (whimsy, light, thread) | Void Ink (eldritch, rift, gravity) |
| Spells | Light Anchor · Kinetic Ward · Tether Beam | Rift Well · Spectral Flame · Gravity Pull |
| Fuel | **Lumen** (regenerates; faster near light) | **Dread** (each cast raises it; power scales with it) |
| Veil sight | Veil Lantern item (held up) | Rift Well grants sight while active |
| Melee | Sword (balanced) | Hooked staff (slower, longer reach) |

*Names are placeholders.*

```
Protagonist (CharacterBody3D)        actors/protagonist/protagonist.gd
│   collision_layer = PHYS_PROTAGONIST
│   collision_mask  = TERRAIN | PROPS_DYNAMIC | ENEMY | NPC | VEIL_SOLID
├── CollisionShape3D                 Capsule r=0.35 h=1.7
├── VisualRoot (Node3D)              core/visual/visual_root.gd   ← ASSET SWAP POINT
│   └── ModelOffset (Node3D)         rotation/scale fixes only
│       └── GreyboxModel             capsule + −Z nose cone (+ weapon primitive)
├── Markers (Node3D)                 gameplay-owned, never inside VisualRoot
│   ├── LockOnPoint (Marker3D)       chest height
│   ├── CastOrigin (Marker3D)
│   └── ReticleAnchor (Marker3D)     overhead
├── StateMachine (Node)              core/state_machine/state_machine.gd
│   └── Idle, Move, Roll, SideHop, Backflip, Attack, ChargeSpin, Shield, Cast,
│       Interact, Push, LedgeJump, Climb, Fall, Hurt, Downed, Talk
├── Components
│   ├── HealthComponent              quarter-heart HP (4 HP = 1 heart)
│   ├── DreadComponent
│   ├── LumenComponent               (Wren only — enabled by CharacterData)
│   ├── Hurtbox (Area3D)             PHYS_HURTBOX
│   ├── MeleeHitbox (Area3D)         PHYS_HITBOX — shape/size driven by AttackStep data
│   ├── InteractionSensor (Area3D)   detects Interactables
│   ├── LockOnComponent
│   ├── SpellCaster
│   ├── VeilVision                   owns this character's Veil-sight state
│   ├── LedgeProbe                   RayCast3Ds: chest, head, forward-down
│   └── ReviveZone (Area3D)          active while Downed
├── NavigationAgent3D                used only when AI-driven
└── CompanionBrain (Node)            actors/companion/companion_brain.gd (disabled when human)
```

### 6.1 State machine

Node-based: `StateMachine` holds `State` children with `enter(msg: Dictionary)`, `exit()`,
`physics_update(delta)`; transitions via `state_machine.transition_to(&"Roll", {...})`.
States read only `CharacterIntent` and components.

```mermaid
stateDiagram-v2
  [*] --> Idle
  Idle --> Move: move_world ≠ 0
  Move --> Idle: no input
  Idle --> Attack: attack
  Move --> Attack: attack
  Attack --> Attack: attack in combo window (≤3)
  Attack --> ChargeSpin: attack held ≥ 0.6 s
  Move --> Roll: context_action (no interactable, not locked)
  Move --> SideHop: context_action + locked + left/right
  Move --> Backflip: context_action + locked + back
  Idle --> Shield: shield held
  Move --> Shield: shield held
  Idle --> Cast: cast_spell
  Move --> Cast: cast_spell
  Idle --> Interact: context_action + focused interactable
  Move --> Push: pushing block ≥ 0.3 s
  Move --> LedgeJump: run off ledge at speed
  Move --> Climb: context_action at climbable ledge
  Move --> Fall: no floor
  Fall --> Idle: landed
  Idle --> Talk: Interact(npc)
  state "Any" as Any
  Any --> Hurt: hit (not blocked/i-frames)
  Hurt --> Downed: HP = 0
  Downed --> Idle: revived
```

**Movement feel targets (tuned in P1):** walk 2.2 m/s, run 5.5 m/s, accel 30 m/s², turn rate
720°/s, gravity 22 m/s², ledge auto-jump when leaving a ledge at ≥ 4 m/s onto a landing found by
`LedgeProbe` within 3.5 m; otherwise walk off. Climb: ledges 0.9–2.2 m high with context prompt.

### 6.2 Downed & revive
- HP 0 → `Downed` (not dead). Partner holds `context_action` in `ReviveZone` for 1.5 s → revive at
  1 heart. AI partners revive automatically (top priority).
- Solo: if the active character goes down, control auto-swaps to the partner.
- Both downed → fade → respawn at the last activated Sanctuary Lantern (Dread reset, enemies in
  the current room reset).

---

## 7. Camera Rig

```
CameraRig (Node3D, top_level)        camera/player_camera.gd
│   physics_interpolation_mode = OFF (updated every render frame in _process)
└── Yaw (Node3D)
    └── Pitch (Node3D)
        └── SpringArm3D              mask = TERRAIN | CAMERA_BLOCKER, margin 0.2
            └── Camera3D             cull_mask computed (§15.3)
```

| Mode | Behaviour |
|------|-----------|
| `ORBIT` | Right stick / mouse orbit; soft auto-recenter behind movement after 2 s idle; pitch −60°…+40°. |
| `LOCK_ON` | Yaw tracks the player→target line; framing point lerps 35 % toward target; distance grows with separation (3.5–7 m); letterbox bars on that pane. |
| `PARALLEL` | Lock-on pressed with no target: snaps behind the character, character strafes forward. |
| `CINEMATIC` | Dialogue / chest / item-get: framed shot from data (`CameraShot` resource). |
| `SWAP_BLEND` | 0.35 s transition when its target changes. |

- Follows `target.get_global_transform_interpolated()` for stutter-free motion.
- `CameraHintVolume` (Area3D, `PHYS_TRIGGER`) can override distance/pitch/yaw in tight rooms.
- Exposes `get_planar_basis()` for `PlayerController` stick → world conversion.
- Camera collision ignores characters, spells and Veil geometry (so the Veil can't be "felt"
  through the camera).

---

## 8. Lock-on

- **`LockOnTarget`** (Node3D + Area3D on `PHYS_LOCK_ON`) on enemies, NPCs, signs, chests,
  levers: `kind` (ENEMY/NPC/OBJECT), `priority`, `max_distance` (default 15 m), `anchor`
  (gameplay marker). Joins group `lock_on_targets`.
- **`LockOnComponent`** on each protagonist:
  - On press: candidates within range, with line-of-sight, inside a 70° cone around the
    *viewing camera's* forward (AI uses body forward); score = angle-to-center × 0.6 +
    distance × 0.3 − priority. Enemies outrank objects when hostile.
  - Hold or toggle per `Settings`. Pressing again while locked cycles to the next-best target.
  - Breaks when target dies, exceeds `max_distance × 1.2`, or LOS is blocked > 0.5 s.
  - No target → `PARALLEL` camera mode (strafe without a target).
- **While locked:** character faces target; movement is strafing; `context_action` + left/right
  → `SideHop`, + back → `Backflip`, + forward → roll toward target. Both hops have i-frames.
- **Reticle:** a floating 3D chevron over the target's anchor, rendered on the *locking
  character's private layer* (`PRIVATE_A/B`) so each pane only shows its own reticle (and an
  AI partner's internal lock-on is never drawn in solo).
  Color: yellow (neutral/NPC), red (hostile), cyan (Veil entity).
- Signal: `target_changed(target: LockOnTarget)` (null on release).

---

## 9. Combat

### 9.1 Damage pipeline
```
Attacker MeleeHitbox / Projectile / SpellEntity  (PHYS_HITBOX)
   └─ overlaps → Hurtbox (PHYS_HURTBOX) → owner.receive_hit(info)
        ├─ i-frames? → ignore
        ├─ Shield state & hit within frontal 120° arc? → blocked (parry if within window)
        └─ HealthComponent.apply_damage(info) → Hurt state / knockback / hit-stop
```

```gdscript
class_name DamageInfo extends RefCounted
var amount: int                 # quarter-hearts for protagonists, HP for enemies
var type: DamageType            # PHYSICAL, ASTRAL, VOID, BANISH, FIRE
var knockback: Vector3
var source: Node3D
var is_spin: bool
var stagger_power: float
var dread_inflicted: float      # eldritch attacks raise target Dread
```

- Each hitbox activation has a unique `hit_id`; a hurtbox ignores repeat hits from the same id
  (no multi-hit per swing).
- Factions on hitboxes (`PLAYER`, `ENEMY`, `NEUTRAL`) — no friendly fire between protagonists.
- **Hit-stop** 50–80 ms on landed melee hits; **rumble** on the attacker's and victim's pads.

### 9.2 Melee
- `MeleeComboData` (Resource): `Array[AttackStep]`. Each `AttackStep`: `hook` (animation hook),
  `damage`, `windup_s`, `active_s`, `recovery_s`, `combo_window_s`, `lunge_m`, `hitbox_size`,
  `hitbox_offset`, `knockback`.
- 3-hit combo: next attack is buffered (0.2 s) and fires at the end of the current step's active
  window if inside `combo_window_s`.
- **Charge spin:** hold `attack` ≥ 0.6 s → `ChargeSpin` (slow walk). Release ≥ 0.6 s = spin
  (360° hitbox, 2× damage); ≥ 1.4 s = full spin (bigger radius, 3×). Costs nothing (OoT-style
  magic cost is replaced by our spell systems).

### 9.3 Shield, parry, dodge
| Move | Rule |
|------|------|
| Block | Hold `shield`; frontal 120° arc negates damage, slight pushback; move at 40 % speed. |
| Parry | Hit lands ≤ 0.18 s after shield raise → attacker staggered 1.2 s, no pushback, sparkle FX. |
| Roll | `context_action` while moving, unlocked. 0.45 s, i-frames 0.08–0.35 s. |
| Side-hop | Locked + lateral. 0.35 s, i-frames 0.05–0.25 s. |
| Backflip | Locked + back. 0.5 s, i-frames 0.05–0.35 s. |

---

## 10. AI Companion

`CompanionBrain` drives the non-human protagonist through the same `CharacterIntent`.
It runs its own small `StateMachine` and a priority check each 0.2 s.

```mermaid
stateDiagram-v2
  [*] --> Follow
  Follow --> AssistCombat: hostile within 12 m of leader (auto)
  AssistCombat --> Follow: no hostiles 4 s
  Follow --> HoldPosition: command Hold / left on HoldPoint at swap
  HoldPosition --> Follow: command Follow
  Follow --> PrimeSynergy: Synergy! (no partner spell up)
  AssistCombat --> PrimeSynergy: Synergy!
  Follow --> DetonateSynergy: Synergy! (partner spell up)
  PrimeSynergy --> Follow: primer cast / timeout 6 s
  DetonateSynergy --> Follow: complement cast
  Follow --> Regroup: > 25 m from leader or off-navmesh 3 s
  Regroup --> Follow
  state "Any" as A2
  A2 --> RevivePartner: leader Downed
  A2 --> Idle: dialogue / cutscene
```

| State | Behaviour |
|-------|-----------|
| `Follow` | Stay 2.5–4 m behind-right of the leader via NavigationAgent3D; run if > 8 m. Avoids hazards & `PHYS_AI_BARRIER`. |
| `AssistCombat` | Target = leader's lock-on target, else nearest unengaged hostile. Wren: melee + Ward to protect leader. Sable: keeps 6–10 m, Spectral Flame / Gravity Pull. **Respects Dread budget:** Sable's AI won't cast above Dread 74 unless commanded. |
| `HoldPosition` | Walk to hold point (leader's position, or the `HoldPoint` the leader is locked onto) and stay. Still blocks and swings at enemies within 2 m. Puzzle anchor for solo play. |
| `PrimeSynergy` | Cast its primer spell at the leader's lock-on target / aim point, then wait for the leader's complement. |
| `DetonateSynergy` | Cast its complement spell onto the leader's active primer entity. |
| `Regroup` | Teleport to a free navmesh point behind the leader when off-screen; otherwise sprint. |
| `RevivePartner` | Top priority: path to downed leader, hold revive. |
| `Idle` | Dialogue/cutscene/zone transition: stand, face speaker. |

**Companion Command (solo, `companion_command`):**
- **Tap → "Synergy!"** — contextual: if the leader has an active synergy-capable spell entity in
  range → `DetonateSynergy`; else → `PrimeSynergy`.
- **Hold → command wheel** (game slows to 30 % while open): Follow · Hold Here · Assist ·
  Prime ⟨spell⟩.
- In co-op the same button places a **ping marker** visible to both panes.

---

## 11. Enemies & Mini-boss

```
EnemyBase (CharacterBody3D)          actors/enemies/enemy_base.gd
├── CollisionShape3D
├── VisualRoot → ModelOffset → GreyboxModel
├── Markers: LockOnPoint, TelegraphAnchor
├── StateMachine: Idle/Patrol, Alert, Chase, Telegraph, Attack, Recover, Stagger, Dead
├── HealthComponent · Hurtbox · AttackHitbox · LockOnTarget
├── PerceptionComponent              sight cone 110°/14 m + LOS, hearing radius
└── NavigationAgent3D
```
`EnemyData` resource: HP, speed, damage, weaknesses (`Dictionary[DamageType, float]`), dread aura,
loot table, telegraph durations. Every attack has a readable telegraph (≥ 0.5 s, glow on
`TelegraphAnchor`) and a punishable recovery.

| Enemy | Role | Hook |
|-------|------|------|
| **Bramble Wretch** | Melee brute in thorn-bark armor. Telegraphed overhead swipe (parryable), lunging grab. | Weak to Spectral Flame (burns armor off → back weak point). |
| **Gloomwisp** | Floating ink-moth caster; dashes, fires slow void orbs (+Dread on hit). Untouchable while airborne. | Gravity Pull or Tether Beam drags it to the ground → stunned 3 s. |
| **The Hollow Verger** *(mini-boss)* | The chapel's corrupted caretaker, swinging a censer-lantern. **P1:** censer sweeps, summons ink puddles; vulnerable during recovery. **P2 (≤ 50 % HP):** dons a void-mask — immune to physical damage, arena gains a CorruptionVolume; mask cracks only to **Banishing Nova** (Ward + Spectral Flame), then a stagger window. | Forces the synergy loop. Drops the **Rootheart Sigil**. |

Spawning: `EncounterController` (zone node) owns enemy groups, locks room doors on start, opens
them on clear, and resets on party wipe.

---

## 12. Magic & Synergies

### 12.1 Data
```gdscript
class_name SpellData extends Resource
@export var id: StringName
@export var display_name: String
@export var school: School            # LOOM, INK
@export var tags: Array[StringName]   # &"anchor", &"ward", &"tether", &"rift", &"flame", &"gravity"
@export var lumen_cost: float
@export var dread_gain: float
@export var cooldown_s: float
@export var cast_time_s: float
@export var max_range_m: float
@export var entity_scene: PackedScene # a SpellEntity
@export var icon: Texture2D
@export var cast_hook: StringName     # animation hook
```

- **`SpellCaster`** (component): selected spell, cooldowns, resource checks, spawns the entity at
  `CastOrigin` toward `intent.aim_point`, applies Dread power multiplier (§13).
- **`SpellEntity`** (Area3D on `PHYS_SPELL`, group `spell_entities`): `spell`, `caster`, `tags`,
  `lifetime`, `power`. Subclasses: `StaticSpellEntity` (anchor, ward, rift), `ProjectileSpellEntity`
  (flame), `BeamSpellEntity` (tether), `FieldSpellEntity` (gravity).

| Spell | Owner | Cost | Effect | Synergy role |
|-------|-------|------|--------|--------------|
| Light Anchor | Wren | 20 Lumen | Glowing stake at aim point (≤ 12 m), 12 s. Lights dark areas; **stabilizes Veil objects within 3 m**. | Primer → Reality Bridge |
| Kinetic Ward | Wren | 25 Lumen | 3 m dome, 6 s. Blocks projectiles, knocks enemies back on spawn. | Primer → Banishing Nova |
| Tether Beam | Wren | 10 + 5/s Lumen | Channelled thread to a target: pulls light objects, slows enemies, leashes partner. | Primer → Comet Sling |
| Rift Well | Sable | +12 Dread | Rift at aim point, 8 s. Slows enemies inside; Sable has Veil sight while it's open. | Complement → Reality Bridge |
| Spectral Flame | Sable | +6 Dread | Fast projectile, burn DoT, ×2 vs thorn/bramble. | Complement → Banishing Nova |
| Gravity Pull | Sable | +10 Dread | 1.5 s singularity pulling enemies/objects; grounds fliers. | Complement → Comet Sling |

### 12.2 Synergy resolution
- `SynergyRecipe` (Resource): `tag_a`, `tag_b` (unordered), `result_scene`, `require_different_casters`
  (true for the slice — synergy is about *two* heroes), `consume: Both | PrimerOnly`.
- `SynergyResolver` (static class, recipes preloaded from `data/synergies/`): when a spell entity
  overlaps or is hit by another spell entity, it calls
  `SynergyResolver.try_resolve(a, b) -> bool`. Lookup is keyed by the sorted tag pair.
- On success: consume entities, spawn result at the primer's position, emit
  `Events.synergy_triggered(recipe_id, position, casters)`, rumble both pads, brief chord SFX.

| Recipe | Result |
|--------|--------|
| Anchor + Rift | **Solidified Reality Bridge** — walkable bridge from anchor to rift (≤ 14 m), 15 s. Any Veil object it touches is STABILIZED while it lasts. |
| Ward + Flame | **Banishing Nova** — 6 m burst, 6 BANISH damage, stagger, destroys `VoidBarrier`s, cracks the Verger's mask, cleanses 15 Dread from protagonists inside. |
| Tether + Gravity | **Comet Sling** — the gravity well snaps along the tether, hurling the tethered object/enemy into the aim point (stretch goal: sling the partner across a gap). |

The other six school pairings are reserved for future content (new recipe files, no code).

```mermaid
sequenceDiagram
  participant W as Wren SpellCaster
  participant Ward as Ward (SpellEntity)
  participant S as Sable SpellCaster
  participant F as Flame (SpellEntity)
  participant R as SynergyResolver
  W->>Ward: spawn (tags: ward)
  S->>F: spawn projectile (tags: flame)
  F->>Ward: area_entered
  Ward->>R: try_resolve(Ward, F)
  R->>R: recipe(ward, flame) = Banishing Nova
  R-->>Ward: consume · F: consume
  R->>World: spawn BanishingNova at Ward.position
  R-->>Events: synergy_triggered(&"banishing_nova", pos, [Wren, Sable])
```

---

## 13. Dread

**`DreadComponent`** per protagonist: `value` 0–100, `tier`.

| Tier | Range | Spell power | Post-FX | Dialogue | World |
|------|-------|-------------|---------|----------|-------|
| 0 Calm | 0–24 | ×1.00 | none | normal | — |
| 1 Uneasy | 25–49 | ×1.10 | faint vignette | normal | — |
| 2 Haunted | 50–74 | ×1.25 | vignette, desaturation, mild chromatic aberration | **High-Dread variants** | `RENDER_DREAD_REVEAL` geometry visible |
| 3 Unraveling | 75–100 | ×1.50 | strong FX + slow edge warp, whisper audio | High-Dread variants | Hallucination hazards spawn |

- **Sources:** Ink spell casts (`dread_gain`), `CorruptionVolume` (Area3D, `dread_per_s`), void
  damage (`DamageInfo.dread_inflicted`), standing near eldritch watchers.
- **Decay:** after 5 s with no gain, decays 1/s — but only down to the *floor of the current
  tier*. Once Haunted, you stay ≥ 50 until cleansed.
- **At 100:** "Unmoored" — 0.25 heart damage every 4 s until cleansed or reduced.
- **Cleansing:** `SanctuaryLantern` (interact) → Dread → 0 over 1.5 s, full Lumen, sets respawn
  checkpoint, autosaves. Banishing Nova cleanses 15.
- **Hallucinations:** `HallucinationDirector` (per zone) spawns `Hallucination` hazards near a
  Tier-3 character on *that character's private layer* — only its viewer sees them, but they
  deal real (small) damage and Dread. Co-op partners see nothing — deliberately unsettling.
- **Post-process:** `dread/dread_post.gdshader` (canvas_item, on each pane's
  `SubViewportContainer`): `dread` 0–1, `fx_intensity` 0–1 (accessibility setting),
  `veil_tint` 0–1. Effects: vignette, desaturation, chromatic aberration, slow UV warp, film
  grain. Values blend over 0.5 s; on swap, the pane blends to the new character's values.
- **Accessibility:** "Dread FX intensity" slider and "Reduce distortion" (disables warp + CA)
  in settings.
- **Signals:** `dread_changed(value, tier)`, `tier_changed(old, new)`, `cleansed()`;
  `Events.dread_tier_changed(character, old, new)`.

---

## 14. The Veil

Both realms coexist in the single world. The **Storybook Realm** is what everyone sees. The
**Unseen Realm** is geometry on `RENDER_UNSEEN` that only cameras with Veil sight render.

- **`VeilVision`** (per protagonist): `has_sight` (bool) from any active source: Veil Lantern
  held up (Wren; drains 4 Lumen/s), Rift Well open (Sable), debug F6.
  Emits `sight_changed(bool)` → the camera viewing that character recomputes `cull_mask`.
- **`VeilObject`** (component on a veil platform, watcher, glyph…):

| State | Rendering | Collision |
|-------|-----------|-----------|
| `HIDDEN` | `RENDER_UNSEEN` only (visible to Veil-sighted viewers) | none |
| `STABILIZED` | `RENDER_UNSEEN` (solid look) **+** a faint shimmer mesh on `RENDER_STORYBOOK` so non-sighted players get a hint | `PHYS_VEIL_SOLID` enabled |

  Stabilization sources (any → stabilized): Veil Lantern beam focused on it, a Light Anchor
  within 3 m, a linked `PressurePlate`, a Reality Bridge touching it, or a permanent WorldState
  flag. Losing all sources → 0.75 s flicker warning → `HIDDEN`.
- **`RENDER_STORYBOOK_VEILABLE`**: illusions that *disappear* under Veil sight (a painted wall
  hiding a passage).
- **Asynchronous co-op:** the sighted player sees the true path; the crosser sees only shimmer
  and must be guided. In solo, the AI holds the stabilizer (`HOLD_POSITION`) while you cross —
  or you hold it and swap to the crosser.
- **Leak rules (important):** meshes on any non-`STORYBOOK` layer must have
  `cast_shadow = OFF` and `gi_mode = DISABLED`, and are never baked into lightmaps/VoxelGI —
  otherwise their shadows/bounce light would reveal them to cameras that can't see them.
  `VisualRoot.apply_render_layers()` enforces this for swapped-in models.

---

## 15. Layers, Groups & Execution Order

All constants live in `core/layers.gd` (`class_name Layers`).

### 15.1 Render layers (`VisualInstance3D.layers` / `Camera3D.cull_mask`)

| # | Name | Contents | Seen by |
|---|------|----------|---------|
| 1 | `STORYBOOK` | The normal world, characters, shimmer hints | every camera |
| 2 | `UNSEEN` | Veil platforms, eldritch watchers, Veil glyphs | cameras whose character has Veil sight |
| 3 | `STORYBOOK_VEILABLE` | Illusions that vanish under Veil sight | cameras whose character lacks Veil sight |
| 4 | `PRIVATE_A` | Wren's reticle, Wren's hallucinations, Wren-only hints | camera viewing Wren |
| 5 | `PRIVATE_B` | Sable's equivalents | camera viewing Sable |
| 6 | `DREAD_REVEAL` | Eldritch geometry exposed at Dread ≥ Tier 2 | cameras whose character is Tier ≥ 2 |
| 19 | `DEBUG` | Debug draw | when F3 overlay on |
| 20 | `EDITOR_ONLY` | Trigger/volume visualizers | never at runtime |

### 15.2 Physics layers

| # | Name | Typical owner |
|---|------|---------------|
| 1 | `TERRAIN` | Static level geometry |
| 2 | `PROPS_DYNAMIC` | Push blocks, physics props |
| 3 | `PROTAGONIST` | Wren, Sable bodies |
| 4 | `ENEMY` | Enemy bodies |
| 5 | `NPC` | NPC bodies |
| 6 | `HITBOX` | Damage dealers (Area3D) |
| 7 | `HURTBOX` | Damage receivers (Area3D) |
| 8 | `INTERACTABLE` | Interaction areas |
| 9 | `LOCK_ON` | Lock-on target areas |
| 10 | `VEIL_SOLID` | Stabilized Veil collision |
| 11 | `SPELL` | Spell entities |
| 12 | `TRIGGER` | Plates, zone transitions, corruption & camera-hint volumes |
| 13 | `PROJECTILE` | Physical projectiles |
| 14 | `CAMERA_BLOCKER` | Extra camera-only collision |
| 15 | `AI_BARRIER` | Invisible walls for AI only |

Protagonists do **not** collide with each other (no corridor blocking); a soft separation
steering term keeps them from overlapping.

### 15.3 Camera cull mask
```
mask = STORYBOOK | PRIVATE_<viewed character> | DEBUG?(F3)
     | (has_sight ? UNSEEN : STORYBOOK_VEILABLE)
     | (dread_tier >= 2 ? DREAD_REVEAL : 0)
```
Recomputed on `sight_changed`, `tier_changed`, and camera re-target. Lights keep the default
`light_cull_mask` (all layers) so Veil geometry is lit when visible.

### 15.4 Groups
`protagonists`, `enemies`, `npcs`, `lock_on_targets`, `interactables`, `spell_entities`,
`veil_objects`, `spawn_points`, `sanctuary_lanterns`, `hold_points`, `persistent`.

### 15.5 Execution order (`process_physics_priority`, lower runs first)

| Priority | Who | Why |
|----------|-----|-----|
| −100 | `InputManager` | Latch per-frame device state & look deltas |
| −50 | `PlayerController`s, `CompanionBrain`s | Write intents |
| 0 | Protagonists, enemies, props | Consume intents, move |
| 10 | Spell entities, `SynergyResolver` follow-ups | React to post-move positions |
| `_process` | `CameraRig`s, HUD, post-FX | Interpolated presentation |

---

## 16. Signal Contracts

### 16.1 Global `Events` bus

| Signal | Args | Emitted by | Typical listeners |
|--------|------|-----------|-------------------|
| `player_joined` | `slot: int, device: int` | Session | HUD, JoinToast, AudioDirector |
| `player_left` | `slot: int` | Session | HUD |
| `game_mode_changed` | `mode: int` | Session | ViewportManager, HUD |
| `active_character_swapped` | `slot: int, character: Node3D` | Session | CameraRig, HUD, post-FX |
| `split_orientation_changed` | `orientation: int` | Settings→ViewportManager | camera profiles |
| `dread_tier_changed` | `character: Node3D, old: int, new: int` | DreadComponent | AudioDirector, HallucinationDirector, NPCs |
| `veil_sight_changed` | `character: Node3D, has_sight: bool` | VeilVision | CameraRig, HUD |
| `synergy_triggered` | `recipe_id: StringName, position: Vector3, casters: Array[Node3D]` | SynergyResolver | barriers, boss, HUD, stats |
| `enemy_defeated` | `enemy_id: StringName, position: Vector3` | EnemyBase | EncounterController |
| `boss_defeated` | `boss_id: StringName` | Hollow Verger | Zone script, WorldState |
| `checkpoint_activated` | `lantern_id: StringName` | SanctuaryLantern | Session, WorldState |
| `party_wiped` | — | Session | SceneManager (respawn) |
| `slice_completed` | — | Rune gate | GlobalUI end card |

### 16.2 Component & system signals

| Emitter | Signal | Args |
|---------|--------|------|
| `HealthComponent` | `health_changed` | `current: int, max: int` |
| | `damaged` | `info: DamageInfo` |
| | `died` | — |
| `DreadComponent` | `dread_changed` | `value: float, tier: int` |
| | `tier_changed` | `old: int, new: int` |
| | `cleansed` | — |
| `LumenComponent` | `lumen_changed` | `value: float, max: float` |
| `Hurtbox` | `hit_received` | `info: DamageInfo` |
| `Hitbox` | `hit_landed` | `hurtbox: Hurtbox, info: DamageInfo` |
| `LockOnComponent` | `target_changed` | `target: LockOnTarget` (null = released) |
| `InteractionSensor` | `focus_changed` | `interactable: Interactable` (null = none) |
| `Interactable` | `interacted` | `actor: Node3D` |
| `SpellCaster` | `spell_cast` | `spell: SpellData, entity: SpellEntity` |
| | `cast_failed` | `spell: SpellData, reason: StringName` |
| | `selection_changed` | `spell: SpellData` |
| `SpellEntity` | `expired` / `consumed` | — / `recipe_id: StringName` |
| `VeilVision` | `sight_changed` | `has_sight: bool` |
| `VeilObject` | `state_changed` | `state: int` |
| `PressurePlate` | `activated` / `deactivated` | — |
| `Protagonist` | `state_changed` | `state: StringName` |
| | `downed` / `revived` | — |
| `VisualRoot` | `hook_finished` | `hook: StringName` |
| `InputManager` | `join_requested` | `device: int` |
| | `binding_changed` | `slot: int` |
| | `slot_disconnected` | `slot: int` |
| `Session` | `mode_changed` | `mode: int` |
| | `control_changed` | `slot: int, character: Node3D` |
| `SceneManager` | `zone_change_started` | `from_id: StringName, to_id: StringName` |
| | `zone_loaded` | `zone_id: StringName` |
| | `zone_change_finished` | `zone_id: StringName` |
| `WorldState` | `flag_changed` | `key: StringName, value: Variant` |
| | `item_changed` | `item_id: StringName, count: int` |
| | `quest_stage_changed` | `quest_id: StringName, stage: int` |
| | `loaded` / `saved` | `slot: int` |
| `DialogueManager` | `conversation_started` | `slot: int, conversation_id: StringName` |
| | `line_shown` | `slot: int, line: Dictionary` |
| | `choices_presented` | `slot: int, choices: Array[Dictionary]` |
| | `conversation_ended` | `slot: int, conversation_id: StringName` |
| `Settings` | `setting_changed` | `key: StringName, value: Variant` |

---

## 17. WorldState & Saves

```gdscript
# autoload/world_state.gd (sketch)
var flags: Dictionary[StringName, Variant]        # &"bramblewick.met_lamplighter": true
var items: Dictionary[StringName, int]            # party-shared inventory, counts
var quests: Dictionary[StringName, int]           # quest_id -> stage
var characters: Dictionary[StringName, Dictionary]# &"wren": {max_hp, hp, dread, lumen, quick_slots, spells}
var objects: Dictionary[StringName, Dictionary]   # persist_id -> state (chests, doors, plates)
var checkpoint: Dictionary                        # {zone_id, spawn_id}

func set_flag(key: StringName, value: Variant = true) -> void
func get_flag(key: StringName, default: Variant = false) -> Variant
func add_item(id: StringName, count: int = 1) -> void
func has_item(id: StringName) -> bool
func set_quest_stage(id: StringName, stage: int) -> void
func save_game(slot: int) -> void
func load_game(slot: int) -> bool
```

- **Flag naming:** `<zone_or_system>.<snake_case_fact>` — `root_chapel.nave_bridge_fixed`,
  `story.met_lamplighter`. Unknown flag reads in debug builds log a warning (typo guard).
- **`PersistentObject`** component (group `persistent`): `persist_id` (defaults to
  `<zone_id>/<node path>`), `save_state() -> Dictionary`, `load_state(d)`. Zones restore on load.
- **Save file:** `user://saves/slot_<n>.json`, human-readable, `{ "version": 1, ... }` with a
  migration function per version bump. Autosave on zone change and lantern use.

---

## 18. SceneManager & Zones

- **`ZoneData`** (Resource in `data/zones/`): `id`, `display_name`, `scene_path`, `music`,
  `ambient_dread_per_s`, `default_spawn`.
- **`change_zone(zone_id, spawn_id)`**:
  1. `zone_change_started`; Session enters transition lock (no swap, AI idle, input muted).
  2. Fade out both panes (0.4 s); `ResourceLoader.load_threaded_request`.
  3. Persist outgoing zone's `PersistentObject`s → WorldState.
  4. Free old zone; instance new under `WorldHost/ZoneSlot`; restore persistent objects.
  5. Find `SpawnPoint` (group `spawn_points`) with `spawn_id`; it has `MarkerA`/`MarkerB` —
     place both protagonists, reset velocities, snap cameras behind them.
  6. `zone_loaded`; fade in; `zone_change_finished`; unlock.
- **`ZoneTransition`** (Area3D, `PHYS_TRIGGER`): `target_zone`, `target_spawn`, optional
  `requirement` (Condition). Triggered by either *human-controlled* protagonist; the partner is
  brought along.

```
Zone (Node3D)                         world/zone.gd — exports zone_data: ZoneData
├── Environment                       WorldEnvironment + DirectionalLight3D
├── Geometry
│   ├── Storybook                     RENDER_STORYBOOK, StaticBody3D (TERRAIN)
│   ├── Unseen                        VeilObjects
│   └── DreadReveal                   RENDER_DREAD_REVEAL decor
├── NavigationRegion3D                baked navmesh (companion & enemies)
├── SpawnPoints                       SpawnPoint (id, MarkerA, MarkerB)
├── Transitions                       ZoneTransition areas
├── Props                             chests, gates, lanterns, plates, blocks
├── Actors                            NPCs, EncounterControllers + enemies
├── Volumes                           CorruptionVolume, CameraHintVolume, KillPlane
└── Audio                             ambience emitters
```

---

## 19. Dialogue

JSON in `data/dialogue/<conversation_id>.json`, parsed once into a cached `DialogueGraph`.

```json
{
  "id": "lamplighter",
  "speaker": "Marnie Wickwhistle",
  "entries": [
    { "when": { "flag": "story.got_veil_lantern" }, "node": "after_gift" },
    { "node": "first_meeting" }
  ],
  "nodes": {
    "first_meeting": {
      "text": "Well butter my wicks — two little lights, out past supper!",
      "dread_text": "Two little lights. The lantern counted you before you arrived.",
      "next": "offer"
    },
    "offer": {
      "text": "Take this lantern, dears. It shows what the dark is shy about.",
      "dread_text": "Take it. Look through it. Don't let it look back for long.",
      "actions": [
        { "type": "give_item", "id": "veil_lantern" },
        { "type": "set_flag", "key": "story.got_veil_lantern", "value": true },
        { "type": "set_quest_stage", "id": "q_root_chapel", "stage": 10 }
      ],
      "choices": [
        { "text": "What's in the Root-Chapel?", "next": "chapel_lore" },
        { "text": "Thanks, Marnie!", "next": null }
      ]
    }
  }
}
```

- **Line selection:** `dread_text` is used when the *speaking-to* character's Dread tier ≥ 2
  (configurable per node via `"dread_tier": 3`). Missing `dread_text` → falls back to `text`.
  Extension point: `"variants": [{ "when": {...}, "text": "..." }]` evaluated before `text`.
- **Conditions** (`when`, choice `requires`): shared `Conditions` evaluator (§20.3).
- **Actions:** `set_flag`, `give_item`, `take_item`, `set_quest_stage`, `heal`, `cleanse_dread`,
  `emit_event`. Unknown action types are content errors (`push_error`).
- **Co-op:** a conversation runs per slot. The dialogue box shows in the initiating player's
  pane; the other player keeps playing. In solo, the AI partner idles and faces the speaker.
- **Validation:** a GUT test loads every JSON file and checks node links, condition keys, action
  types and that every NPC root node has a `dread_text`.

---

## 20. Inventory, Items & Conditions

### 20.1 Items
```gdscript
class_name ItemData extends Resource
@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var icon: Texture2D
@export var kind: Kind                 # KEY_ITEM, TOOL, RELIC, CONSUMABLE, UPGRADE
@export var quick_equippable: bool
@export var usable_by: Array[StringName] = [&"wren", &"sable"]
@export var use_ability: PackedScene   # e.g. VeilLanternAbility
```

- Inventory is **party-shared** (WorldState.items). Each character has its own **quick slot
  list** (cycled with D-pad ↑/↓, used with `use_item`).
- Slice items: **Veil Lantern** (tool, Wren), **Rootheart Sigil** (relic — opens rune gates),
  **Chapel Key** (small key), **Heart Vessel** (upgrade: +1 heart), **Lumen Shard** (upgrade).

### 20.2 Gates
`RuneGate`, `LockedDoor`, `ZoneTransition`, NPC dialogue entries and AI commands all use the
same requirement format, so "what unlocks what" is pure data.

### 20.3 Conditions (`core/conditions.gd`)
```json
{ "flag": "story.got_veil_lantern" }
{ "not_flag": "root_chapel.shortcut_open" }
{ "item": "rootheart_sigil" }
{ "quest_stage_gte": ["q_root_chapel", 50] }
{ "dread_tier_gte": 2 }
{ "all": [ ... ] }  { "any": [ ... ] }
```
`Conditions.evaluate(cond: Dictionary, context: Dictionary) -> bool` — pure function, unit tested.

---

## 21. UI & HUD

**Per pane (`PlayerHUD`)** — sized to its pane, never distorted by post-FX:
hearts · Dread jar (ink level wobbles with tier) · Lumen bar (Wren) · selected spell & cooldown ·
selected quick item · contextual prompt (`[A] Open`) with device-correct glyphs · lock-on
letterbox bars · dialogue box (when that slot is talking) · solo: partner portrait with HP and
current AI command.

**Global (`GlobalUI`)** — pause menu (Resume · Split: Side-by-side/Stacked · Settings ·
Leave Game (P2) · Quit to Title), join toast, reconnect prompt, transition fader, slice end card.

Pause is global (both players). Menus use `ui_*` actions from any device.

---

## 22. Vertical Slice Content Map

**Quest `q_root_chapel`:** 0 not started → 10 got Veil Lantern → 20 entered chapel →
30 crossed the Nave → 40 broke the Choir barrier → 50 defeated the Verger →
60 opened the rune gate (slice complete).

### Zone 1 — Bramblewick Clearing (hub, ~80 × 80 m)
- Golden-hour sun, mossy stone, three cottages, beehives, a well.
- **Sanctuary Lantern** in the plaza (save, cleanse, respawn).
- **Marnie Wickwhistle, the Lamplighter** — gives the Veil Lantern. High-Dread lines hint that
  the lantern is *watching*.
- **Tobble Fenwright, the beekeeper** — comic relief; high-Dread: "The bees stopped humming the
  hymn. Now they hum the *other* one."
- **Rune Gate** (north cliff) — sealed; needs Rootheart Sigil → slice end card.
- **Path east** to the chapel: the chapel door is hidden behind a `STORYBOOK_VEILABLE` bramble
  illusion — first Veil Lantern lesson. A small CorruptionVolume near the door teaches Dread.
- Wrongness leaking through: at Tier 2, the well has an eye in it (`DREAD_REVEAL`).

### Zone 2 — The Root-Chapel (mini-dungeon)
1. **The Nave of Hidden Steps** — Veil Shift puzzle. A chasm spanned by `HIDDEN` Veil platforms.
   Plate A (near side) stabilizes span 1 while held; a sighted player can see spans 2–3 and must
   guide/hold the lantern beam while the crosser reaches Plate B mid-chasm, which locks the
   whole bridge (`root_chapel.nave_bridge_fixed`). Solo: companion on Plate A (Hold), you cross.
2. **The Choir of Thorns** — Synergy barrier. A `VoidBarrier` (thorny ink membrane) blocks the
   exit; only **Banishing Nova** breaks it. Optional: a **Reality Bridge** across a gap to a
   chest (Heart Vessel). A Sanctuary Lantern sits at the exit.
3. **The Root Crypt** — Combat. Doors lock; 1 Bramble Wretch + 1 Gloomwisp. On clear, the
   inner crypt opens: **The Hollow Verger**. Reward chest: **Rootheart Sigil**. The root-sealed
   **shortcut** opens (`root_chapel.shortcut_open`) → exits beside the Bramblewick rune gate.

**Win condition:** use the Sigil on the Rune Gate → "End of the Vertical Slice" card with
stats (time, synergies triggered, peak Dread, revives).

---

## 23. Risks & Open Questions

| Risk | Mitigation |
|------|-----------|
| Two Forward+ viewports at 1080p on mid-range PCs | Per-pane `scaling_3d_scale` (FSR) setting, disabled pane B in solo, modest greybox; profile in P1. |
| Veil secrets leaking via shadows / GI / reflections | Leak rules in §14 enforced by `VisualRoot.apply_render_layers()` + a GUT test scanning zone scenes. |
| AI companion feels dumb or blocks the player | Same intent API as players, no body collision between heroes, Regroup teleport, `AI_BARRIER` volumes, command wheel. |
| Device IDs reshuffle on reconnect | Bind by device ID + GUID (`Input.get_joy_guid`); reconnect prompt offers re-claim. |
| Tripo3D models vary in scale/orientation/clip names | `ModelOffset` + `VisualProfile` mapping + validator (ASSET_SWAP_GUIDE). |
| Split-screen audio from two listeners | Acceptable for slice; revisit with a custom mixer if it sounds muddy. |

**Open questions for you** are listed in `docs/ROADMAP.md` § "Phase 0 decisions".
