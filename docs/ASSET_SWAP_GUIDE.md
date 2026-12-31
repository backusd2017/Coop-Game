# Asset Swap Guide — Greybox → Tripo3D `.glb` / `.fbx`

Every character, enemy, NPC, weapon and major prop ships first as a color-coded greybox. Each one
wraps its visuals in a **`VisualRoot`**, so you can replace the greybox with a Tripo3D model
**without touching gameplay code**. This guide is the contract that makes that work.

---

## 1. The Contract in One Picture

```
Actor (CharacterBody3D / StaticBody3D / …)   ← gameplay: script, collision, hitboxes, state
├── CollisionShape3D                          ← gameplay-owned. NEVER derived from the model.
├── Markers/                                  ← gameplay-owned: LockOnPoint, CastOrigin, …
├── VisualRoot (Node3D)  visual_root.gd       ← THE SWAP POINT. Presentation only.
│   │   @export profile: VisualProfile        ← hook → clip map, sockets, speeds
│   │   @export render_layers                 ← re-applied to every mesh in the model
│   └── ModelOffset (Node3D)                  ← the ONLY place you fix rotation/scale/offset
│       └── <your_model>.glb instance         ← drop-in (replaces GreyboxModel)
└── …components…
```

**Rules**
1. Gameplay code talks to `VisualRoot` only through its API (§6). It never reaches into the model.
2. You never move, rotate or scale `VisualRoot` itself — only `ModelOffset`.
3. Collision, hitboxes and gameplay markers live **outside** `VisualRoot`. A new model can't
   change how the game plays.
4. Gameplay timing (attack windows, i-frames) comes from data (`AttackStep`). Animations are
   stretched to fit the gameplay duration, never the other way around.
5. Animations are **in-place** (no root motion). Gameplay moves the body.

---

## 2. Units, Scale & Orientation

| Property | Standard |
|----------|----------|
| Units | **1 Godot unit = 1 meter** |
| Up axis | **+Y** |
| Forward (the way the character faces) | **−Z** (Godot convention: `look_at` points −Z at the target) |
| Right | **+X** |
| Pivot / origin | **Bottom-center**: between the feet for characters, base center for props |
| Rest pose (rigged) | T-pose or A-pose, facing forward, feet on Y = 0 |

> ⚠️ **The 180° gotcha.** The glTF standard says a model's *front faces +Z*. Godot's forward is
> *−Z*. So a correctly authored `.glb` will usually face **backwards** in our game. That's
> expected: set `ModelOffset.rotation_degrees.y = 180`. Do **not** rotate the actor, the
> `VisualRoot`, or touch movement code.

### 2.1 Reference sizes

Each greybox scene contains an editor-only `ScaleRef` gizmo (translucent capsule/box of the target
size) and a `ForwardArrow` pointing −Z. Match your model to them.

| Category | Asset | Target size (H × W × D, m) |
|----------|-------|----------------------------|
| Protagonist | Wren, Sable | 1.65 tall (capsule 1.7 × r 0.35) |
| NPC | Marnie, Tobble | 1.3 – 1.9 tall |
| Enemy | Bramble Wretch | 2.1 tall, ~1.2 wide |
| Enemy | Gloomwisp | 1.0 body, 2.0 wingspan, hovers at 1.5 |
| Mini-boss | The Hollow Verger | 3.4 tall |
| Weapon | Wren's sword | 0.9 long, grip at origin (§2.2) |
| Weapon | Sable's hooked staff | 1.6 long |
| Prop | Treasure chest | 1.0 × 0.8 × 0.7 |
| Prop | Door | 2.4 × 1.6 × 0.2, pivot at **hinge-bottom** |
| Prop | Rune gate | 4.0 × 3.5 × 0.6 |
| Prop | Sanctuary Lantern | 2.6 tall on pedestal |
| Prop | Push block | 1.0 cube (grid-aligned) |
| Prop | Pressure plate | 1.6 × 0.15 × 1.6 |
| Prop | Veil platform | 2.0 × 0.3 × 2.0 |

### 2.2 Weapons & held items
- Origin at the **grip center**; blade/shaft extends along **−Z** (so it lines up with the
  socket's −Z). Fine-tune per model with the socket offset in the `VisualProfile`.
- Attached to sockets at runtime by `VisualRoot`; they carry no collision (gameplay hitboxes are
  separate shapes sized by `AttackStep`).

---

## 3. Naming & Folders

```
res://assets/models/<category>/<asset_id>/
    <asset_id>.glb                 # or .fbx
    <asset_id>_*.png               # textures if not embedded
    <asset_id>_profile.tres        # VisualProfile for this model
```

| Prefix | Category folder | Example `asset_id` |
|--------|-----------------|--------------------|
| `char_` | `characters/` | `char_wren`, `char_sable` |
| `npc_` | `npcs/` | `npc_marnie`, `npc_tobble` |
| `enemy_` | `enemies/` | `enemy_bramble_wretch`, `enemy_gloomwisp` |
| `boss_` | `bosses/` | `boss_hollow_verger` |
| `weapon_` | `weapons/` | `weapon_wren_sword`, `weapon_sable_staff` |
| `item_` | `items/` | `item_veil_lantern`, `item_rootheart_sigil` |
| `prop_` | `props/` | `prop_chest`, `prop_rune_gate`, `prop_sanctuary_lantern` |
| `env_` | `environment/` | `env_cottage_a`, `env_root_arch` |
| `fx_` | `fx/` | `fx_rift_well_core` |

- All lowercase `snake_case`, no spaces. Re-exports **overwrite the same filename** so every
  scene that uses it updates on reimport.
- Mesh/node names inside the file don't matter to gameplay (we never path into the model), but
  bones named for sockets must match the `VisualProfile` (§5.2).

---

## 4. Exporting from Tripo3D

Tripo3D's export options change between versions, so treat this as a checklist, not exact
menu paths.

1. **Format:** prefer **GLB** (single file, embedded PBR textures, cleanest Godot import).
   FBX works too (Godot 4 imports FBX natively), but check scale (FBX is often in centimeters).
2. **Textures:** PBR on; 2048² for heroes/boss, 1024² for enemies/NPCs/props.
3. **Poly budget (triangles):** heroes ≤ 20k · boss ≤ 25k · enemies/NPCs ≤ 12k · props ≤ 5k ·
   weapons ≤ 3k. Use a face-limit / decimation option if offered, else decimate in Blender.
   (Godot auto-generates LODs on import.)
4. **Pivot / size:** if offered, enable "pivot to bottom center" and real-world sizing.
   Otherwise fix with `ModelOffset` (position/scale) — never in gameplay nodes.
5. **Rigging & animation (characters/enemies):** use Tripo's rig + animation presets or rig
   externally (e.g. Mixamo/Blender). Animations must be **in-place**. Clip names don't matter —
   you'll map them in the profile.
6. **Moving parts (props):** Tripo usually outputs one fused mesh. For a chest lid, door panel,
   lever or gate bars, generate the moving part separately (or split it in Blender) so it can
   rotate around its own pivot. Fused props still work; they just use fade/swap hooks instead.

---

## 5. Swap Procedure (step by step)

Example: replacing Wren's greybox with `char_wren.glb`.

### 5.1 Import
1. Copy the file to `res://assets/models/characters/char_wren/char_wren.glb`.
2. Select it in the FileSystem dock → **Import** tab:
   - *Root Type:* `Node3D` · *Root Scale:* `1.0` (use this to fix a 100× FBX)
   - *Meshes → Generate LODs:* on · *Create Shadow Meshes:* on
   - *Meshes → Light Baking:* `Static` for `env_`/`prop_`, `Disabled` for anything that moves
   - *Animation → Import:* on · *FPS:* 30
   - Optional: *Skeleton → Retarget* with `SkeletonProfileHumanoid` if you want all humanoids
     to share one animation library.
3. Open **Advanced Import Settings** (double-click the file): set **Loop Mode = Linear** on
   looping clips (idle, walk, run, strafe, charge_loop, shield_hold, cast_channel, fall,
   downed). Reimport.

### 5.2 Wire it into the VisualRoot
1. Open the actor's visual scene, e.g. `res://actors/protagonist/wren/wren.tscn`, select
   `VisualRoot/ModelOffset`.
2. **Hide or delete `GreyboxModel`** (keep it around hidden until you're happy).
3. Instance `char_wren.glb` as a child of `ModelOffset` (drag it in — *instance*, do not make it
   local or editable).
4. **Align** against `ScaleRef` and `ForwardArrow`:
   - Facing backwards → `ModelOffset.rotation_degrees.y = 180`.
   - Wrong size → adjust `ModelOffset.scale` uniformly (or fix *Root Scale* on import).
   - Floating/sinking → adjust `ModelOffset.position.y` so the feet sit on Y = 0.
5. Create `char_wren_profile.tres` (*New Resource → VisualProfile*) and assign it to
   `VisualRoot.profile`:
   - `animation_player_path`: path to the `AnimationPlayer` **inside the model instance**
     (relative to `ModelOffset`), e.g. `char_wren/AnimationPlayer`.
   - `hook_map`: standard hook → your clip name (table in §7). Unmapped hooks use fallbacks.
   - `socket_bones`: socket → bone name, e.g. `hand_r → "mixamorig:RightHand"`.
   - `socket_offsets` (optional): per-socket `Transform3D` nudge (e.g. weapon grip alignment).
   - `hook_speed` (optional): per-hook playback multiplier.
   - `default_blend`: crossfade seconds (default 0.15).
6. Leave `VisualRoot.render_layers` as it was — VisualRoot re-applies it (plus shadow/GI leak
   rules) to every mesh of the new model at runtime.

### 5.3 Validate
1. Select `VisualRoot`: the editor shows **configuration warnings** for missing required hooks,
   unresolved sockets, or a missing AnimationPlayer.
2. Run `res://tests/scenes/visual_profile_check.tscn` (Phase 2+): it loads every actor and prints
   a table of hooks/sockets → ✅ / fallback / ❌.
3. Play the actor's test room and walk through the hook list (debug overlay **F3** shows the
   current hook).

That's it — no script changes.

---

## 6. VisualRoot API (what gameplay calls)

```gdscript
class_name VisualRoot extends Node3D

signal hook_finished(hook: StringName)

@export var profile: VisualProfile
@export_flags_3d_render var render_layers: int = Layers.RENDER_STORYBOOK

## Play a standardized animation hook. duration > 0 time-stretches the clip to fit gameplay timing.
func play_hook(hook: StringName, blend_s: float = -1.0, duration_s: float = -1.0) -> void
## Locomotion blend (idle/walk/run/strafe) from planar speed and strafe direction.
func set_locomotion(speed_mps: float, max_speed_mps: float, strafe: Vector2 = Vector2.ZERO) -> void
func has_hook(hook: StringName) -> bool
## Returns a Node3D that follows the socket (BoneAttachment3D, or a Marker3D on greybox).
func get_socket(socket: StringName) -> Node3D
## Hit flash / dread tint / veil shimmer overlay.
func set_flash(color: Color, strength: float) -> void
func set_dread_visual(amount_0_1: float) -> void
## Re-apply render layers + leak rules to all VisualInstance3D descendants.
func apply_render_layers(mask: int) -> void
```

- **No AnimationPlayer?** (greybox) → `VisualRoot` uses `ProceduralAnimator`: bob for walk/run,
  spin for roll, lunge for attacks, squash for land, wobble for hurt. Gameplay feel is testable
  from day one.
- **Missing hook?** → fallback chain (below), one `push_warning` per hook per model in debug.

---

## 7. Standard Animation Hooks

**Bold** = required (validator error if neither mapped nor reachable by fallback).
Loop = set Loop Mode in import.

### 7.1 Protagonists (Wren, Sable)

| Hook | Loop | Fallback | Used by |
|------|------|----------|---------|
| **`idle`** | ✓ | — | Idle |
| `idle_dread` | ✓ | `idle` | Idle at Dread ≥ Tier 2 (hunched, glancing) |
| **`walk`** | ✓ | `run` | Move |
| **`run`** | ✓ | `walk` | Move |
| `strafe_l` / `strafe_r` | ✓ | `walk` | Locked-on movement |
| `strafe_back` | ✓ | `walk` | Locked-on movement |
| **`roll`** | | — | Roll |
| `sidehop_l` / `sidehop_r` | | `roll` | SideHop |
| `backflip` | | `roll` | Backflip |
| **`attack_1`** | | — | Combo 1 |
| `attack_2` / `attack_3` | | `attack_1` | Combo 2 / 3 |
| `charge_loop` | ✓ | `shield_hold` | ChargeSpin (charging) |
| `spin_attack` | | `attack_3` | Spin release |
| `shield_raise` | | `shield_hold` | Shield enter |
| **`shield_hold`** | ✓ | — | Shield |
| `shield_impact` | | `hurt` | Blocked hit |
| `parry` | | `shield_impact` | Parry |
| `cast_point` | | `attack_1` | Instant spells (Flame, Anchor) |
| `cast_channel` | ✓ | `cast_point` | Tether Beam, Veil Lantern |
| `cast_release` | | `cast_point` | Ward, Rift, Gravity |
| `item_use` | | `cast_point` | Quick items |
| `item_get` | | `idle` | Chest / reward pose |
| `interact` | | `idle` | Open chest, pull lever |
| `push` | ✓ | `walk` | Push block |
| `jump` | | `fall` | Jump |
| `slide` | ✓ | `fall` | Sliding on a steep slope |
| `climb_up` | | `idle` | Climb |
| **`fall`** | ✓ | — | Fall |
| `land` | | `idle` | Landing |
| **`hurt`** | | — | Hurt |
| `knockback` | | `hurt` | Heavy hit |
| `downed` | ✓ | `hurt` | Downed |
| `revive` | | `idle` | Revived |
| `talk` | ✓ | `idle` | Dialogue |

### 7.2 Enemies & mini-boss

| Hook | Loop | Fallback |
|------|------|----------|
| **`idle`** | ✓ | — |
| **`move`** | ✓ | `idle` |
| `alert` | | `idle` |
| **`telegraph`** | ✓ | `idle` |
| **`attack`** | | — |
| `attack_2`, `attack_3` (boss phases) | | `attack` |
| `recover` | ✓ | `idle` |
| `stagger` | | `hurt` |
| **`hurt`** | | — |
| **`death`** | | `hurt` |
| `spawn` | | `idle` |
| `phase_shift` (boss) | | `stagger` |

### 7.3 NPCs
`idle` (req) · `talk` → `idle` · `idle_dread` → `idle` · `react` → `talk` · `walk` → `idle`.

### 7.4 Props
| Prop | Hooks |
|------|-------|
| Chest | `closed` · `opening` · `open` |
| Door / rune gate | `closed` · `unlocking` · `opening` · `open` · `locked_jiggle` |
| Pressure plate | `up` · `down` |
| Lever | `off` · `pulling` · `on` |
| Sanctuary Lantern | `dim` · `lit` · `cleanse_pulse` |
| Veil platform | `hidden` · `stabilizing` · `stable` · `flicker` |

Props without animation clips fall back to procedural tweens on named child nodes
(`VisualProfile.procedural_parts`, e.g. `lid` rotates −110° on X for `opening`).

---

## 8. Standard Sockets

| Socket | Typical bone | Used for |
|--------|--------------|----------|
| `hand_r` | right hand | Main weapon |
| `hand_l` | left hand | Shield, Veil Lantern, held items |
| `back` | upper spine | Sheathed weapon / shield |
| `head` | head | Dialogue camera focus, Dread FX (eyes, halo) |
| `chest` | upper spine | Hit sparks, spell charge FX |
| `cast_fx` | right/left hand | Spell charge particles (visual only) |
| `feet` | root | Footstep dust, landing FX |
| `overhead` | head (+0.4 m) | Emotes, AI-command icon |

Greybox models provide the same sockets as `Marker3D`s, so attachments work before any rig exists.

> Gameplay never uses sockets. `LockOnPoint`, `CastOrigin` and `ReticleAnchor` are fixed markers
> on the actor root. Swapping a model with a longer arm cannot change spell spawn points or
> targeting.

---

## 9. Materials, Layers & the Veil

- Tripo PBR materials import as `StandardMaterial3D` — fine as-is. Optional stylization (toon
  ramp, ink outline) will be a shared `ShaderMaterial` applied via `VisualProfile.material_override`.
- **Veil/Dread/private-layer actors** (Veil platforms, eldritch watchers, hallucinations):
  keep `VisualRoot.render_layers` set to that layer. `apply_render_layers()` forces
  `cast_shadow = OFF` and `gi_mode = DISABLED` on every mesh so the model can't leak through
  shadows or bounce light. Translucent cyan shimmer comes from the `VeilObject`, not the model.
- **Hit flash / Dread tint** use `VisualRoot.set_flash()` via a `next_pass` overlay material —
  works on any imported material without editing it.

---

## 10. Collision for Imported Props & Environment

- **Characters/enemies:** always the gameplay capsule. Never mesh collision.
- **Props:** hand-placed primitive `CollisionShape3D`s on the actor root (box/capsule/convex).
- **Environment kits (`env_`)**: either hand-placed primitives, or in Advanced Import Settings
  set the mesh's *Physics → Body Type: Static* with a *Shape: Simplified Convex / Trimesh*
  (trimesh only for static ground/walls). Collision layer must be `TERRAIN`.
- Keep the greybox collision as the source of truth for layout; art must fit the collision,
  not the other way around (protects jump distances and puzzle tuning).

---

## 11. Large Files & Git LFS (recommended once real art arrives)

`.glb`/`.fbx`/textures/audio bloat Git history. When you start committing real models:

```bash
git lfs install
git lfs track "*.glb" "*.fbx" "*.png" "*.jpg" "*.exr" "*.wav" "*.ogg"
git add .gitattributes
```

GitHub's free LFS quota is limited, so keep source/WIP files (`.blend`, raw Tripo downloads)
outside the repo.

---

## 12. Swap Checklist (copy into your PR / notes)

- [ ] File at `assets/models/<category>/<asset_id>/<asset_id>.glb`
- [ ] Import: root scale correct, LODs on, loops set on looping clips
- [ ] Instanced under `VisualRoot/ModelOffset`; `GreyboxModel` hidden
- [ ] Faces −Z (matches `ForwardArrow`); feet on Y = 0; size matches `ScaleRef`
- [ ] `<asset_id>_profile.tres` created; AnimationPlayer path set
- [ ] All **required** hooks mapped (no ❌ in `visual_profile_check`)
- [ ] Sockets resolved; weapon/lantern attach correctly
- [ ] `render_layers` unchanged from greybox
- [ ] Played the test room: idle → run → roll → combo → shield → cast → hurt look right
- [ ] No gameplay scripts edited
