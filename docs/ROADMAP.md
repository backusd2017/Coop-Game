# Roadmap — Phased Implementation Checklist

Strict phase gates: each phase ends with a manual test checklist, then **stops for approval**.
Every phase must satisfy the Definition of Done in `CLAUDE.md` §9.

---

## Phase 0 — Architecture & Plan ✅

- [x] `CLAUDE.md` — conventions, folder structure, input map, run/test instructions
- [x] `docs/ARCHITECTURE.md` — node trees, autoloads, signal contracts, layers
- [x] `docs/ASSET_SWAP_GUIDE.md` — Tripo3D scale/orientation/naming/VisualRoot contract
- [x] `docs/ROADMAP.md` — this checklist
- [x] `.gitignore` / `.gitattributes` for Godot 4

### Phase 0 decisions (defaults chosen — override any you disagree with)

| # | Question | Default I'll use |
|---|----------|------------------|
| 1 | Protagonist placeholder names | **Wren** (Astral Loom) and **Sable** (Void Ink) |
| 2 | Wren's spell fuel | **Lumen** (regenerating). Sable's fuel is Dread itself. |
| 3 | Gamepad layout | As in `CLAUDE.md` §6 (A jump · B context · X attack · Y spell · L3 item · LT lock-on · RT shield · LB command · RB swap) |
| 4 | Lock-on default | **Hold** (toggle available in settings) |
| 5 | Death in co-op | **Downed + partner revive**; both down → respawn at last Sanctuary Lantern |
| 6 | Unit-test framework | **GUT**, vendored in `addons/gut/` |
| 7 | Protagonist-vs-protagonist collision | **Off** (soft separation instead) |
| 8 | Split default | **Side-by-side** (vertical divider), stacked via pause menu |
| 9 | Hallucinations | Visible **only** to the afflicted character's viewer |
| 10 | Godot version floor | 4.7 stable; nothing that requires a dev snapshot |

---

## Phase 1 — Core Project, Viewports & Dual-Controller Input

**Goal:** a greybox room where one or two people can run around, with seamless solo ↔ co-op and
an instant character swap.

### Tasks
- [x] `project.godot`: Forward+, Jolt, 60 Hz, physics interpolation, layer names, canonical input
      actions (§6 of CLAUDE.md), autoload registrations, warnings-as-errors for untyped code
- [x] `core/layers.gd` (`Layers`), `core/state_machine/` (`StateMachine`, `State`)
- [x] Autoloads (P1 scope): `Settings`, `Events`, `InputManager`, `Session`, `SceneManager`
      (test-room boot + immediate zone load); stubs for `WorldState`, `DialogueManager`,
      `AudioDirector`
- [x] `InputManager`: joypad registry, `DeviceBinding`, per-slot `p0_*`/`p1_*` action generation,
      mouse-look delta, join requests on Start, disconnect detection, rumble helper
- [x] `CharacterIntent` + `PlayerController` (stick → world space via camera basis, input buffer)
- [x] `main.tscn` + `ViewportManager` + `PlayerPane`: shared World3D, SOLO / SIDE_BY_SIDE /
      STACKED layouts with tweened transitions, pane-B rendering disabled in solo,
      per-pane MSAA/scaling from Settings
- [x] `PlayerCamera`: orbit (stick + mouse), spring-arm collision, auto-recenter, `camera_reset`,
      interpolated follow, swap blend, per-layout camera profiles
- [x] Protagonist base scene + `VisualRoot` (procedural greybox animator) + Wren/Sable inherited
      scenes; states: Idle, Move, Roll, Fall, Jump (button), Slide (steep slopes)
- [x] `Session`: solo/co-op mode, drop-in on Start, drop-out (pause menu + disconnect prompt),
      instant swap with cooldown, companion placeholder (follow / hold toggle + regroup)
- [x] Minimal pause menu: Resume · Split orientation · Leave (P2) · Quit
- [x] Debug overlay (F3) + debug keys F1/F2
- [x] `tests/scenes/test_room_phase1.tscn`: flat ground, ramps, steps, a 1 m ledge, a gap for
      jumping, pillars for camera collision, a narrow corridor
- [x] GUT: `DeviceBinding` action generation, `CharacterIntent` buffering, layout rect math,
      layers; integration test that boots `main.tscn` and drives swap, join/leave, layouts,
      jumping, ramps/stairs/slopes and the companion with simulated input

### Manual test checklist (handed over at end of phase)
- Solo with keyboard/mouse: move, orbit, jump (Space), roll (Ctrl), camera collision on pillars,
  jump the 2 m gap, drop into the 4.5 m gap, running off a ledge never jumps by itself,
  ramps / stairs / 30° slope climbable, 50° slope lets you up a little then slides you back down
- Solo with a gamepad: same, analog walk ↔ run feels smooth
- RB / Tab swaps character instantly; camera blends; the other character follows
- LB / G toggles the companion between follow and hold
- Press Start on the 2nd pad → split screen appears, P2 controls the other character
- Each pad only moves its own character; keyboard still controls P1
- Pause → toggle side-by-side ↔ stacked; both cameras reframe sensibly
- Pause → Leave game (P2) → fullscreen, AI takes over
- Unplug P2's pad → reconnect prompt → continue solo → fullscreen, AI takes over
- Frame-rate stays smooth at 144 Hz and 60 Hz (physics interpolation)

---

## Phase 2 — Lock-On, Combat & AI Companion

**Goal:** the core action loop and a partner that pulls its weight.

### Tasks
- [x] Components: `HealthComponent`, `Hurtbox`, `Hitbox`, `DamageInfo`, factions, hit-stop, rumble
- [x] `LockOnTarget` + `LockOnComponent` (scoring, hold/toggle, cycling, break rules),
      PARALLEL targeting, per-character private-layer reticle, letterbox bars
- [x] Camera `LOCK_ON` mode (framing, separation-based distance)
- [x] Strafing; SideHop / Backflip / forward roll with i-frames
- [x] `MeleeComboData` / `AttackStep`; 3-hit combo with buffer; ChargeSpin (spin + full spin)
- [x] Shield block (frontal arc) + parry window + stagger
- [x] Hurt / knockback / Downed / revive; solo auto-swap on down; both down → room reset
- [x] `Interactable` + `InteractionSensor` + HUD prompt with device glyphs; demo sign & chest
- [x] `EnemyBase` + training dummy (takes hits, telegraphed swing, parryable) + `PerceptionComponent`
- [x] `CompanionBrain`: Follow, AssistCombat, HoldPosition, Regroup, RevivePartner, Idle;
      command wheel (hold LB) with time slow; NavigationAgent3D on a baked navmesh
- [x] Minimal `PlayerHUD`: hearts, prompt, partner status (solo)
- [x] `tests/scenes/test_room_phase2.tscn`: arena with 3 dummies, pillars, a chest, a sign,
      a pressure-plate stand-in (`HoldPoint`)
- [x] GUT: lock-on scoring, combo timing windows, damage/i-frame/parry resolution

### Manual test checklist
- Lock onto a dummy, strafe around it, cycle targets, release; letterbox appears per pane only
- Lock with no target → parallel strafe
- Combo ×3 timing, charge spin, full spin; shield blocks from the front only; parry staggers
- Side-hop & backflip dodge a dummy swing (i-frames)
- Solo: companion follows, fights, holds position on command, revives you
- Go down in solo: the partner revives you, or control swaps after 4 s; both down → room resets
- Co-op: each player's reticle only shows in their own pane; LB / G drops a ping both can see

---

## Phase 3 — Eldritch Magic, Dread, Synergies & the Veil

**Goal:** the signature systems — two spell kits that combine, a meter that bends the world,
and a hidden realm only some eyes can see.

### Tasks
- [x] `SpellData`, `SpellCaster`, `SpellEntity` variants; Lumen component; aim point from camera ray
- [x] Six spells (Light Anchor, Kinetic Ward, Tether Beam, Rift Well, Spectral Flame, Gravity Pull)
- [x] `SynergyRecipe` data + `SynergyResolver`; Reality Bridge, Banishing Nova, Comet Sling
- [x] Companion `PrimeSynergy` / `DetonateSynergy` + "Synergy!" tap command
- [x] `DreadComponent` + `DreadConfig` (tiers, decay floors, Unmoored), `CorruptionVolume`,
      `SanctuaryLantern` (cleanse + checkpoint)
- [x] `dread_post.gdshader` on each pane; FX intensity + reduce-distortion settings; swap blend
- [x] `HallucinationDirector` + private-layer hallucination hazard; `DREAD_REVEAL` decor
- [x] `VeilVision` + camera cull-mask recompute; Veil Lantern (item ability, beam stabilizes)
- [x] `VeilObject` / `VeilPlatform` (HIDDEN ↔ STABILIZED, flicker, shimmer hint), `PressurePlate`,
      `VoidBarrier`; `STORYBOOK_VEILABLE` illusion wall
- [x] Render-layer leak rules enforced in `VisualRoot.apply_render_layers()`
- [x] HUD: Dread jar, Lumen bar, spell selector + cooldown
- [x] `tests/scenes/test_room_phase3.tscn`: veil gap + plates, void barrier, corruption pool,
      lantern, target dummies
- [x] GUT: synergy lookup (order-independent), Dread tiers/decay floors, cull-mask computation,
      leak-rule scan of test scenes

### Manual test checklist
- Cast all six spells; Lumen/Dread costs behave; Sable's power visibly grows with Dread
- Ward + Flame → Banishing Nova breaks the barrier; Anchor + Rift → bridge you can walk on
- Tether a crate or the sparring dummy + Gravity Pull → Comet Sling hurls it where Wren aims
- Solo: "Synergy!" makes the AI prime / detonate correctly
- Corruption pool raises Dread; FX ramp per tier; decay stops at tier floor; lantern cleanses
- Co-op: P1 raises the Veil Lantern → only P1's pane shows hidden platforms; P2 sees shimmer only
  when stabilized and can walk on them
- No hidden platform casts a visible shadow in the non-sighted pane
- Raise the lantern, swap to Sable: Wren keeps holding it up while Sable crosses on the shimmer
- Rest at the lantern, then let both heroes fall → the party returns there with Dread at 0

---

## Phase 4 — WorldState, Zones, Dialogue & Inventory

**Goal:** the reusable RPG backbone.

### Tasks
- [ ] `WorldState`: flags, items, quests, character stats, persistent objects, JSON save/load
      with versioning; autosave hooks
- [ ] `Conditions` evaluator shared by gates, dialogue, transitions
- [ ] `SceneManager`: `ZoneData` registry, threaded load, fades, `SpawnPoint` (A/B markers),
      `ZoneTransition`, partner pull-along, transition lock
- [ ] `PersistentObject` on chests/doors/plates/gates
- [ ] `DialogueManager` + JSON parser → `DialogueGraph`; Dread variants; actions; per-pane
      dialogue box with typewriter text and choices; NPC base scene; cinematic camera shot
- [ ] `ItemData`, party inventory, per-character quick slots, `use_item`, item-get sequence,
      inventory screen; `RuneGate` / `LockedDoor` with requirements
- [ ] Two tiny test zones linked by transitions to prove state persists across loads
- [ ] GUT: conditions, save/load round-trip + migration stub, dialogue JSON validation
      (links, actions, every NPC root has `dread_text`)

### Manual test checklist
- Walk between test zones; both characters arrive at the right spawn; opened chest stays open
- Talk to an NPC at low vs. high Dread → different lines; choices set flags; item received
- Locked gate refuses without the key, opens with it, stays open after reload
- Save at a lantern, quit, load → position, items, flags, Dread restored
- Co-op: P1 talks to an NPC while P2 keeps playing in their pane

---

## Phase 5 — Vertical Slice Assembly

**Goal:** Bramblewick Clearing + the Root-Chapel as one complete, playable loop.

### Tasks
- [ ] **Bramblewick Clearing** greybox: plaza, cottages, hives, well, Sanctuary Lantern,
      Marnie & Tobble (full dialogue incl. Dread variants), rune gate, veiled chapel path,
      corruption patch, `DREAD_REVEAL` well eye, golden-hour lighting
- [ ] **Root-Chapel Chamber 1** — Nave of Hidden Steps (Veil bridge + 2 plates)
- [ ] **Chamber 2** — Choir of Thorns (Banishing Nova barrier, optional Reality Bridge chest,
      lantern)
- [ ] **Chamber 3** — Root Crypt: Bramble Wretch + Gloomwisp encounter, then The Hollow Verger
      (2 phases, mask requires Banishing Nova); Rootheart Sigil reward; shortcut to hub
- [ ] Quest `q_root_chapel` stages 0 → 60 wired through flags
- [ ] Rune gate + Sigil → end card with stats
- [ ] Full HUD pass, pause/settings menu (all settings from §3 of ARCHITECTURE), title screen
      (Solo / Co-op / Continue)
- [ ] `AudioDirector`: placeholder music per zone, Dread layer, key SFX
- [ ] Performance pass in split-screen (target 60 fps at 1080p on mid-range GPU)
- [ ] Full playthrough checklists for solo and co-op

### Manual test checklist
- Solo playthrough start → end card, using swap and companion commands for every puzzle
- Co-op playthrough start → end card, with drop-in mid-dungeon and drop-out before the boss
- Every NPC line checked at low and high Dread
- Party wipe at the boss → respawn at the chapel lantern with the room reset
- Settings persist across restarts

---

## Beyond the Slice (not scheduled)
More zones behind rune gates · the six remaining synergy pairings · a lantern-hymn traversal
mechanic · controller rebinding UI · online co-op investigation · real art
pass with Tripo3D models · music & VO.
