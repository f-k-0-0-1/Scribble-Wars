# Scribble Wars — Phase 3 Plan: Encounter Depth, Biomes, Boss & Endless Mutators

Drop this file into your `Scribble-Wars/` project root next to `AGENTS.md`. Execute one atomic task per Antigravity chat and `git commit` after each verified milestone.

## Phase 3 Objective
Eliminate mid-run repetition by decoupling dungeon floor logic, adding tactical enemy archetypes that force weapon swaps, sharpening mobile attack telegraphs, and escalating both **The Ink Warlord** and **Endless Mode**.

## Enemy & Encounter Expansion Matrix

| Addition | Tactical Role | Counterplay | Target Files |
| :--- | :--- | :--- | :--- |
| **Eraser Shieldbearer** | Blocks frontal bullets/arrows; advances steadily | Dash-flank behind, heavy Axe/melee cleave, or piercing Bow power-shot | `scenes/ShieldbearerEnemy.tscn`, `enemy_base.gd`, `squad_tactics.gd` |
| **Ink Blotter** | Medium-range caster that paints temporary damaging/slowing ink puddles | High-priority ranged target; punishes standing still | `scenes/InkBlotterEnemy.tscn`, `enemy_base.gd`, `squad_tactics.gd` |
| **Chest Mimic** | Rare ambush variant of `treasure_chest.gd` with subtle idle wiggle telegraph | Watch for chest twitch before opening; rewards bonus Ink Shards on kill | `scripts/treasure_chest.gd`, `enemy_manager.gd` |
| **Ink Ambush / Mini-Boss** | Mid-run intensity spike on Floors 1 & 2 | Survive 25s arena lock-in or defeat an armored Elite captain for a guaranteed Rare/Epic perk | `scripts/dungeon_base.gd`, `scenes/dungeon_01.tscn`, `scenes/dungeon_02.tscn` |

## Atomic Task Plan (Execute in Order)

### Task 3.1 — Extract `dungeon_base.gd` & Per-Floor Paper Biomes
- **Targets**: `scripts/dungeon_01.gd`, `scripts/atmosphere_controller.gd`, `scenes/dungeon_01.tscn`, `scenes/dungeon_02.tscn`, `scenes/dungeon_03.tscn`, `scenes/dungeon_endless.tscn`
- **Requirements**:
  - Extract shared wave spawning, room clearing, door activation, and camera/atmosphere setup from `scripts/dungeon_01.gd` into a clean base class `scripts/dungeon_base.gd` (`class_name DungeonBase`).
  - Give each floor a distinct notebook visual identity via `atmosphere_controller.gd` (zero `PointLight2D`):
    - **Floor 1**: Clean ruled notebook paper.
    - **Floor 2**: Graph-paper / blueprint tint with denser spike traps.
    - **Floor 3**: Aged parchment / heavy ink-smudged boss sanctum.
    - **Endless**: Dynamic palette shift every 3 floors.
- **Acceptance Criteria**:
  - All 4 dungeon scenes inherit cleanly from `DungeonBase` with zero broken node paths or signal regressions.
  - Floor transitions preserve player loadout, perks, and currency.
- **Antigravity Command**:
  > `/godot-feature` Follow Task 3.1 in `@PHASE_3.md`. Inspect `scripts/dungeon_01.gd`, `scripts/atmosphere_controller.gd`, and all four `dungeon_*.tscn` scenes via MCP first. Propose the `DungeonBase` refactor plan for approval, then implement per-floor biome styling and verify every floor loads cleanly.

### Task 3.2 — New Enemy: Eraser Shieldbearer
- **Targets**: `scenes/ShieldbearerEnemy.tscn`, `scripts/shieldbearer_enemy.gd`, `scripts/enemy_base.gd`, `scripts/enemy_manager.gd`, `scripts/squad_tactics.gd`
- **Requirements**:
  - Create `scenes/ShieldbearerEnemy.tscn` inheriting from `enemy_base.gd` and integrating with `squad_tactics.gd` attack tokens.
  - Frontal shield arc deflects standard `PlayerBullet.tscn` and non-piercing `PlayerArrow.tscn` with a metallic/rubber clink SFX and spark VFX; vulnerable from behind, to Bow piercing charge shots, and to heavy melee guard-breaks.
  - Register it in `enemy_manager.gd` starting from Floor 2 and Endless Mode.
- **Acceptance Criteria**:
  - Shield direction accurately tracks facing; flanking and piercing shots deal full damage.
  - Respects `squad_tactics.gd` so multiple shieldbearers do not overlap or trap the player unfairly.
- **Antigravity Command**:
  > `/godot-feature` Follow Task 3.2 in `@PHASE_3.md`. Inspect `scenes/SpearEnemy.tscn`, `scripts/enemy_base.gd`, `scripts/enemy_manager.gd`, and `scripts/squad_tactics.gd` via MCP first, then create `scenes/ShieldbearerEnemy.tscn` and `scripts/shieldbearer_enemy.gd` using MCP scene tools and verify deflection and flanking in `scenes/dungeon_02.tscn`.

### Task 3.3 — New Enemy: Ink Blotter (Area-Denial Caster)
- **Targets**: `scenes/InkBlotterEnemy.tscn`, `scripts/ink_blotter_enemy.gd`, `scripts/enemy_base.gd`, `scripts/enemy_manager.gd`, `scripts/squad_tactics.gd`
- **Requirements**:
  - Create `scenes/InkBlotterEnemy.tscn` that keeps medium distance and lobs an ink glob that creates a timed `Area2D` ink puddle (brief warning circle -> active slowing/DoT zone -> fades after `4.5s`).
  - Cap simultaneous active puddles per Ink Blotter (`max 2`) so Android screens never become unreadable or laggy.
- **Acceptance Criteria**:
  - Puddles clean up reliably via `queue_free()` even if the Ink Blotter dies mid-cast.
  - Zero `is_instance_valid` errors on enemy death or floor reset.
- **Antigravity Command**:
  > `/godot-feature` Follow Task 3.3 in `@PHASE_3.md`. Inspect `scenes/ArcherEnemy.tscn`, `scripts/enemy_base.gd`, and `scripts/enemy_manager.gd` via MCP first, then build `scenes/InkBlotterEnemy.tscn` with capped timed ink puddles and verify clean cleanup in `scenes/dungeon_02.tscn`.

### Task 3.4 — Chest Mimics & Floor 1–2 Mid-Run Spikes
- **Targets**: `scripts/treasure_chest.gd`, `scripts/enemy_manager.gd`, `scenes/dungeon_01.tscn`, `scenes/dungeon_02.tscn`
- **Requirements**:
  - Add a configurable Mimic chance (e.g., 15% on Floor 2+) to `scripts/treasure_chest.gd` with a subtle idle pencil-twitch telegraph; if attacked first, the Mimic takes stun bonus damage, and defeating it drops extra Ink Shards.
  - Add a Floor 1/2 mid-run **Ink Ambush** event (25-second survival wave or Elite Captain mini-boss) that drops a guaranteed Rare/Epic perk or bonus chest.
- **Acceptance Criteria**:
  - Mimic telegraph is fair and readable; opening or attacking it transitions cleanly into combat.
  - Ambush events unlock exits reliably when cleared.
- **Antigravity Command**:
  > `/godot-feature` Follow Task 3.4 in `@PHASE_3.md`. Inspect `scripts/treasure_chest.gd` and `scripts/enemy_manager.gd` via MCP first, then add the telegraphed Chest Mimic variant and a Floor 1–2 Ink Ambush / Elite Captain encounter.

### Task 3.5 — Mobile-Readable Telegraphs & Audio Pitch Variance
- **Targets**: `scripts/enemy_base.gd`, `scripts/archer_enemy.gd`, `scripts/dual_axe_enemy.gd`, `scripts/gunner_enemy.gd`, `scripts/spear_enemy.gd`, `autoload/audiomanager.gd`
- **Requirements**:
  - Standardize a crisp pre-attack telegraph on `enemy_base.gd` (brief thick `RED_MARGIN` outline/exclamation flash + short wind-up cue) calibrated to your Parry window so mobile players can reliably time Parry Counter-Empower.
  - Add optional pitch-randomization (`0.92–1.08`) and basic voice-limiting in `autoload/audiomanager.gd` so rapid SMG fire, multi-hits, and barrel chains stay punchy without audio clipping on Android.
- **Acceptance Criteria**:
  - Every enemy attack has a clear visual + audio wind-up before active damage frames.
  - Audio stays clean during heavy Endless waves with zero distortion or clipping.
- **Antigravity Command**:
  > `/godot-feature` Follow Task 3.5 in `@PHASE_3.md`. Inspect `scripts/enemy_base.gd`, the enemy scripts, and `autoload/audiomanager.gd` via MCP first, then standardize mobile-readable red-ink attack telegraphs and add pitch randomization + voice limiting to `AudioManager`.

### Task 3.6 — Ink Warlord Phase Polish & Endless Mode Mutators
- **Targets**: `scripts/boss_warlord.gd`, `scenes/dungeon_03.tscn`, `scenes/dungeon_endless.tscn`
- **Requirements**:
  - Enhance **The Ink Warlord** (`scripts/boss_warlord.gd`) with unmistakable phase-shift choreography (brief invulnerable roar + ink shockwave that pushes the player back + new arena hazard pattern in Phase 2/3, plus a clean top-screen notebook boss HP bar).
  - Add **Endless Mode Mutators** to `scenes/dungeon_endless.tscn` that stack a new rule every 3 floors (e.g., *Explosive Ink* — 2x barrels; *Swift Sketch* — +20% enemy projectile speed; *Elite Surge* — more Elites + 1.5x Ink Shards), displayed as compact tags in the HUD.
- **Acceptance Criteria**:
  - Boss phase transitions never soft-lock or overlap attacks unfairly, and the 0.25s slow-mo Kill-Cam triggers cleanly on the Warlord's final hit.
  - Endless mutators display clearly and reset properly between runs.
- **Antigravity Command**:
  > `/godot-feature` Follow Task 3.6 in `@PHASE_3.md`. Inspect `scripts/boss_warlord.gd`, `scenes/dungeon_03.tscn`, and `scenes/dungeon_endless.tscn` via MCP first. Plan and implement the Ink Warlord phase-transition polish + boss bar and the 3-floor Endless Mode mutator system, then test both scenes via MCP.

## Phase 3 Exit Checklist
- [ ] All 4 dungeon scenes share `DungeonBase` with distinct notebook biome aesthetics.
- [ ] Eraser Shieldbearer, Ink Blotter, and Chest Mimics integrate smoothly with `squad_tactics.gd`.
- [ ] Enemy telegraphs make timed Parries fair and satisfying on phone screens, with pitch-varied non-clipping SFX.
- [ ] Floor 3 Ink Warlord and Endless Mode mutators run cleanly with zero console warnings.
