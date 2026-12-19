# Scribble Wars — Phase 2 Plan: Addiction Loops, Build Synergies & Weapon Depth

Drop this file into your `Scribble-Wars/` project root next to `AGENTS.md` and `PHASE_1.md`. Run one fresh Antigravity chat per task and `git commit` after each verified step.

## Phase 2 Objective
Transform single runs from "stat-number upgrades" into high-agency, build-defining roguelike runs where every combo streak, door choice, weapon overclock, and cursed deal creates a distinct "one more run" hook.

## Synergy Archetypes Spec

| Archetype | Core Trigger | Payoff Mechanic | Key Files |
| :--- | :--- | :--- | :--- |
| **Ink Bleed** | Ranged hits (`PlayerArrow`, `PlayerBullet`) apply Ink Blot stacks | Melee finishers detonate all stacks in an AoE ink burst | `perk_catalog.gd`, `enemy_base.gd`, `melee_weapon.gd` |
| **Parry Riposte** | Timed block via `shield.gd` | Fires a piercing counter-wave + triggers instant active reload | `shield.gd`, `gun_weapon.gd`, `smg_weapon.gd` |
| **Hazard Master** | Knockback attacks & dash-lunges | Enemies killed by `spike_trap.tscn` or `explosive_barrel.tscn` drop 3x Ink Shards and chain explosions | `spike_trap.gd`, `explosive_barrel.gd`, `currency_pickup.gd` |
| **Red-Ink Glass Cannon** | Cursed deals at `field_merchant.gd` | Huge damage/crit multiplier in exchange for a strict handicap (e.g., -1 Heal Flask charge or higher damage taken) | `field_merchant.gd`, `shop_overlay.gd`, `perk_catalog.gd` |

## Atomic Task Plan (Execute in Order)

### Task 2.1 — Style-to-Reward Loop & Ink Burst Ultimate
- **Targets**: `scenes/player.tscn`, `scripts/combat_vfx.gd`, `scripts/currency_pickup.gd`, `autoload/audiomanager.gd`, `scenes/joystick_controls.tscn`
- **Requirements**:
  - Tie the existing Style Combo Meter (`2x -> 5x -> UNSTOPPABLE`) to concrete rewards: +20% Ink Shard drops at `3x`, slightly wider parry grace window at `5x`, and charging an **Ink Burst** meter from stylish kills/parries.
  - When Ink Burst reaches 100%, highlight a dedicated button in `joystick_controls.tscn` (and a keyboard binding) that unleashes a short-duration calligraphy shockwave clearing nearby projectiles and damaging enemies with hitstop + screen shake.
- **Acceptance Criteria**:
  - Ink Burst charges smoothly, triggers cleanly without breaking enemy states, and resets cleanly on Quick Retry.
  - Zero `PointLight2D` nodes used for the shockwave VFX (use animated ink rings/particles/shaders).
- **Antigravity Command**:
  > `/godot-feature` Follow Task 2.1 in `@PHASE_2.md`. Inspect how the Style Combo Meter and player combat HUD work via MCP first, propose the Ink Burst meter and shockwave integration plan for approval, then implement and verify in `scenes/dungeon_01.tscn`.

### Task 2.2 — Branching Risk-Reward Doors at `level_exit.tscn`
- **Targets**: `scenes/level_exit.tscn`, `scripts/level_exit.gd`, `scripts/dungeon_01.gd`
- **Requirements**:
  - Replace the single linear floor exit with 2–3 sketched doorway choices once a room/floor clears, each displaying a clear hand-drawn icon: **Gold Room**, **Elite Bounty**, **Cursed Red-Ink Shrine**, or **Field Merchant**.
  - Pass the selected room modifier to the next floor/room setup so the reward and encounter composition actually change.
- **Acceptance Criteria**:
  - Choosing a door reliably applies its modifier on the next room and never soft-locks floor progression.
  - Door icons are legible on mobile screens and match `ui_theme.gd`.
- **Antigravity Command**:
  > `/godot-feature` Follow Task 2.2 in `@PHASE_2.md`. Inspect `scenes/level_exit.tscn`, `scripts/level_exit.gd`, and `scripts/dungeon_01.gd` via MCP first. Plan and build 2–3 branching room-type doors with clear icons and working room modifiers, then test floor transitions via MCP.

### Task 2.3 — Build-Defining Synergy Perks in `perk_catalog.gd`
- **Targets**: `scripts/perk_catalog.gd`, `scripts/enemy_base.gd`, `scripts/melee_weapon.gd`, `scripts/shield.gd`, `scripts/explosive_barrel.gd`, `scripts/spike_trap.gd`
- **Requirements**:
  - Add at least 9 synergy perks across the 3 core archetypes (**Ink Bleed**, **Parry Riposte**, **Hazard Master**) inside `scripts/perk_catalog.gd`, including rarity tiers (`Common`, `Rare`, `Epic`) and short scannable descriptions.
  - Implement clean status/hook support on `enemy_base.gd` (e.g., `ink_blot_stacks: int` with visual ink-splatter tint) so weapons and hazards interact through signals rather than tight coupling.
- **Acceptance Criteria**:
  - Every new perk appears properly in `perk_draft_overlay.gd` and visibly changes gameplay when drafted.
  - Zero null errors when enemies die from Ink Blot detonations or chained barrel explosions.
- **Antigravity Command**:
  > `/godot-feature` Follow Task 2.3 in `@PHASE_2.md`. Inspect `scripts/perk_catalog.gd`, `scripts/enemy_base.gd`, `scripts/melee_weapon.gd`, and `scripts/shield.gd` via MCP first. Propose the modular status/synergy hook design, then implement the Ink Bleed, Parry Riposte, and Hazard Master perks and verify via MCP.

### Task 2.4 — Red-Ink Deals (Cursed Perks) in `field_merchant.gd`
- **Targets**: `scripts/field_merchant.gd`, `scripts/shop_overlay.gd`, `scripts/perk_catalog.gd`
- **Requirements**:
  - Add a **Red-Ink Deal** slot to `field_merchant.gd` / `shop_overlay.gd` offering 1 optional high-risk cursed perk per visit (styled with `RED_MARGIN` borders and a clear upside/downside split).
  - Examples: *Blood Ink* (+45% damage, -1 max Heal Flask charge), *Paper Thin* (+35% attack speed and move speed, +25% damage taken), *Greed Stamp* (2x Gold & Ink Shards, elites spawn more often).
- **Acceptance Criteria**:
  - Upsides and downsides both apply accurately and reset cleanly on a new run.
  - Players can freely skip Red-Ink Deals without blocking normal shop purchases.
- **Antigravity Command**:
  > `/godot-feature` Follow Task 2.4 in `@PHASE_2.md`. Inspect `scripts/field_merchant.gd`, `scripts/shop_overlay.gd`, and `scripts/perk_catalog.gd` via MCP first, then add the Red-Ink Cursed Deal slot with clear red-ink card styling and verified stat modifiers.

### Task 2.5 — Full `AxeWeapon.tscn` Integration
- **Targets**: `scenes/AxeWeapon.tscn`, `scripts/weapon_catalog.gd`, `scripts/melee_weapon.gd`, `scripts/equipment.gd`, `scripts/remote_equipment_visual.gd`
- **Requirements**:
  - Inspect `scenes/AxeWeapon.tscn` and fully integrate it as the 6th weapon in `scripts/weapon_catalog.gd` with a distinct identity: slower wind-up, wide heavy cleave arc, high knockback (great for `spike_trap.tscn` and `explosive_barrel.tscn` kills), and heavy hitstop.
  - Wire its visual sync into `scripts/remote_equipment_visual.gd` so multiplayer scaffolding stays consistent.
- **Acceptance Criteria**:
  - Axe can be equipped, swapped via `swap_weapon`, upgraded, and used with full hitstop, VFX, and SFX.
  - Zero broken `uid://` or missing script references.
- **Antigravity Command**:
  > `/godot-feature` Follow Task 2.5 in `@PHASE_2.md`. Inspect `scenes/AxeWeapon.tscn`, `scripts/weapon_catalog.gd`, `scripts/melee_weapon.gd`, and `scripts/equipment.gd` via MCP first, then integrate the Axe as a heavy high-knockback cleave weapon and verify combat in `scenes/dungeon_01.tscn`.

### Task 2.6 — Weapon Overclocks (Mid-Run Evolutions)
- **Targets**: `scripts/weapon_catalog.gd`, `scripts/upgrade_catalog.gd`, `scripts/gun_weapon.gd`, `scripts/smg_weapon.gd`, `scripts/bow_weapon.gd`, `scripts/sword.gd`, `scripts/melee_weapon.gd`
- **Requirements**:
  - When a weapon reaches upgrade Tier 2 (or pairs with its synergy tag), unlock a named **Overclock** with both a visual cue (`PURPLE_MARKER` trail/badge) and a mechanical twist:
    - **Pistol**: Active-reload shots ricochet once off walls.
    - **SMG**: Overdrive active reload shoots piercing ink bursts.
    - **Bow**: Full-charge arrows leave a brief damaging ink wake.
    - **Sword / Spear / Axe**: Third combo strike unleashes a short-range ink crescent or extended shockwave.
- **Acceptance Criteria**:
  - Upgrading a weapon to Tier 2 clearly announces the Overclock in UI/VFX and activates the new behavior immediately.
  - Overclocks reset properly on new runs.
- **Antigravity Command**:
  > `/godot-feature` Follow Task 2.6 in `@PHASE_2.md`. Inspect `scripts/weapon_catalog.gd`, `scripts/upgrade_catalog.gd`, and the weapon scripts via MCP first. Propose a clean Overclock flag architecture, then implement Tier 2 evolutions for all weapons and test in `scenes/dungeon_01.tscn`.

## Phase 2 Exit Checklist
- [ ] Style Combo Meter rewards skill mechanically and charges a working Ink Burst ultimate.
- [ ] `level_exit.tscn` offers branching room choices that visibly alter the next encounter.
- [ ] All 3 synergy archetypes, Red-Ink Cursed Deals, `AxeWeapon.tscn`, and Weapon Overclocks work with zero console errors.
- [ ] Two back-to-back runs feel noticeably different based on drafted builds.
