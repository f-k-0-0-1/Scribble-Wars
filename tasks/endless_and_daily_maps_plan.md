# Scribble Wars — Artistic Level Design Plan: Endless & Daily Doodle Maps

Drop this file into your `Scribble-Wars/` project root next to `AGENTS.md`. Work through Tasks M.1–M.7 in order (one fresh Antigravity chat per task, `git commit` after each verified step).

## Why Current Maps Feel Identical (Codebase Diagnosis)
- `scripts/dungeon_base.gd` expects a static `Wall/TileMapLayer` and uses hardcoded arena coordinates (`chest_spots = [Vector2(240.0, 1020.0), Vector2(1660.0, 240.0)]`), delegating visual variety only to `AtmosphereController.apply_floor_biome()`.
- **Daily Doodle (`daily_mode`)** currently has no dedicated map scene—it simply seeds `dungeon_01` with `seed(daily_seed + level_number)`.
- **Untapped assets already in your repo**: `assets/PNG/Hand-Drawn Village Battlefield Map.png`, `assets/PNG/Minimal Off-White Graph Paper.png`, `assets/PNG/Default (64px)/`, `assets/PNG/Double (128px)/`, `assets/PNG/other (64px)/`, `assets/PNG/other (128px)/`, and `assets/Tilesheet/tilesheet@2.png` + `spritesheet.png`.

## Artistic Vision for Both Flagship Maps

### Map 1: Endless Mode — "The Sketchbook Colosseum" (`scenes/dungeon_endless.tscn`)
Turn Endless from a flat box into a memorable, hand-illustrated arena built for long kiting runs and explosive combos:
- **4-Quadrant Tactical Layout + Central Showdown Ring**:
  - **Center Ring**: Open circular ink-drawn showdown arena (ideal for Wave 5/10 **The Ink Warlord** fights and Ink Burst ultimates) framed by 4 destructible corner pillars.
  - **North-West & South-East (Cover Groves)**: Broken walls, crates, and sketch piles that block `ArcherEnemy` and `GunnerEnemy` sightlines and create clean flank routes around `ShieldbearerEnemy`.
  - **North-East & South-West (Hazard Kill-Zones)**: Narrower choke lanes anchored by `spike_trap.tscn` strips, `explosive_barrel.tscn` clusters, and Dash Chevron Pads so melee/Axe players can bait squads into chain kills.
- **Wave-Driven Arena Evolution (Every 3 Waves)**:
  - Pair `AtmosphereController.apply_floor_biome()` with toggling dedicated arena prop/hazard layers on `wave_number % 3 == 0` (e.g., Wave 1–3 *Clean Sketch*, Wave 4–6 *Siege Barricades*, Wave 7–9 *Red-Ink Chaos* with extra explosive barrels and ink jars) so the battlefield physically evolves as mutators stack.
- **Environmental Storytelling (Zero `PointLight2D`)**:
  - Layer subtle margin doodles, ink splatters, crumpled notes, and edge props from `assets/PNG/` outside the playable walls so the arena feels drawn inside an open notebook.

### Map 2: Daily Doodle — "The Architect's Graph-Paper Gauntlet" (`scenes/dungeon_daily.tscn`)
Give Daily Doodle its own signature scene and make **every day's map layout genuinely different** while staying 100% deterministic for all players on that UTC date:
- **Artistic Identity**:
  - Uses `assets/PNG/Minimal Off-White Graph Paper.png` as the blueprint floor canvas with crisp cobalt/red-margin architectural framing and hand-sketched ruler/compass corner accents.
- **5 Hand-Crafted Seeded Layout Presets (Zero Broken Pathing)**:
  - Instead of noisy random tile placement that can trap enemies or break `_resolve_walkable_spawn()`, author **5 distinct `Node2D` obstacle/prop/hazard layouts** inside `scenes/dungeon_daily.tscn`:
    1. **The Crossroads** (4 symmetric cover bunkers + central explosive crossroads)
    2. **Twin Bridges** (two parallel choke lanes flanked by spike pits and Dash Pads)
    3. **Spiral Inkwell** (curved cover arcs forcing circular kiting and close-quarters parries)
    4. **Pillar Courtyard** (staggered destructible pillars favoring Bow piercing shots and Shieldbearer flanks)
    5. **Hazard Gauntlet** (dense barrel chains, Ink Jars, and high-risk Doodle Star alcoves)
  - On `_ready()`, `seed(daily_seed)` activates **1 layout deterministically** and populates seeded prop/collectable markers. Every player gets the exact same artistic map on that day, and tomorrow's map plays completely differently.

## New Interactive Props & Collectables (From Existing `assets/`)

All art must be selected from `assets/PNG/` (`Default (64px)`, `Double (128px)`, `other (64px)`, `other (128px)`) and `assets/Tilesheet/` (`spritesheet.png`, `tilesheet@2.png`) during Task M.1—no placeholder boxes and zero `PointLight2D`.

### New Props

| Prop | Gameplay Role | Where It Shines |
| :--- | :--- | :--- |
| **Destructible Cover Variants** (`breakable_prop.tscn`) | Absorbs 2–3 enemy bullets/arrows before shattering with paper-scrap VFX and small coin drops | Cover Groves in Endless & Pillar Courtyard in Daily |
| **Ink Jar** (`scenes/ink_jar_prop.tscn`) | Breaking it splashes a `4s` player-friendly ink pool that applies Ink Blot stacks to enemies and boosts Style Combo | Choke points & boss phases |
| **Sketch Dash Pad** (`scenes/dash_pad_prop.tscn`) | Stepping or dashing over a drawn chevron launches the player across lanes with a `1.2s` speed burst (`3s` cooldown) | Twin Bridges & Endless outer kiting ring |
| **Storytelling Edge Props** (Static `Sprite2D` layer) | Non-colliding notebook props (ink stains, torn corners, crates, foliage, banners) that frame the arena richly | Both maps' borders & safe alcoves |

### New Collectables

| Collectable | Effect | Visual & Audio Feel |
| :--- | :--- | :--- |
| **Golden Doodle Star** (`scenes/doodle_star_pickup.tscn`) | Spawns in risky alcoves or behind breakable cover; grants bonus Run Score (boosts S-rank progress) + bonus Ink Shards | Bobbing `HIGHLIGHT_GOLD` hand-drawn star + crisp chime |
| **Overdrive Ink Vial** (`scenes/ink_vial_pickup.tscn`) | Instantly reloads current ranged weapon with an overcharged mag + adds `+25%` Ink Burst charge | Cobalt ink bottle bobbing with rising ink dots |
| **Magnet Bookmark** (`scenes/magnet_pickup.tscn`) | Pulls all loose Gold and Ink Shards across the entire arena to the player for `8s` | Red/gold ribbon bookmark + sweeping collect SFX |
| **Shield Scrap (Aegis Page)** (`scenes/shield_scrap_pickup.tscn`) | Grants 1 temporary paper barrier absorbing the next hit without losing Style Combo | Crisp paper-ring orbit around `player.tscn` |

## Atomic Task Plan (Execute in Order)

### Task M.1 — Audit `assets/PNG/` & `assets/Tilesheet/` Sprite Inventory
- **Targets**: `docs/ASSET_MAP.md` (new)
- **Requirements**:
  - Inspect all filenames inside `assets/PNG/Default (64px)/`, `assets/PNG/Double (128px)/`, `assets/PNG/other (64px)/`, `assets/PNG/other (128px)/`, and `assets/Tilesheet/` via MCP/filesystem.
  - Produce a concise `docs/ASSET_MAP.md` mapping exact verified `res://assets/...` paths to each new prop (destructible cover, Ink Jar, Dash Pad, edge storytelling props), each collectable (Doodle Star, Ink Vial, Magnet Bookmark, Shield Scrap), and both map floors (`Hand-Drawn Village Battlefield Map.png`, `Minimal Off-White Graph Paper.png`, `tilesheet@2.png`).
- **Acceptance Criteria**:
  - Every asset path in `docs/ASSET_MAP.md` exists on disk and is ready for Tasks M.3–M.6.
- **Antigravity Command**:
  > `/godot-feature` Follow Task M.1 in `@ENDLESS_AND_DAILY_MAPS_PLAN.md`. List the exact files inside `assets/PNG/` subfolders and `assets/Tilesheet/`, then create `docs/ASSET_MAP.md` mapping real existing sprite paths to each prop, collectable, and map background—do not invent any filenames.

### Task M.2 — Marker-Driven Spawn System in `dungeon_base.gd`
- **Targets**: `scripts/dungeon_base.gd`
- **Requirements**:
  - Replace hardcoded `chest_spots` and barrel placement with optional `Marker2D` node groups (`ChestSpawn`, `BarrelSpawn`, `CollectableSpawn`, `PropSpawn`, `BossSpawn`) inside the dungeon scene, falling back cleanly to the existing hardcoded coordinates if a scene doesn't define markers yet (preserving `dungeon_01`–`03` with zero regressions).
  - Add a helper `_get_marker_positions(group_name: String) -> Array[Vector2]` that filters markers through `_resolve_walkable_spawn()` and respects `daily_mode` seeded RNG.
- **Acceptance Criteria**:
  - `dungeon_01.tscn`, `dungeon_02.tscn`, `dungeon_03.tscn`, and `dungeon_endless.tscn` all run with zero regressions.
  - Marker-based spawning works deterministically when `daily_mode == true`.
- **Antigravity Command**:
  > `/godot-feature` Follow Task M.2 in `@ENDLESS_AND_DAILY_MAPS_PLAN.md`. Inspect `scripts/dungeon_base.gd` around `chest_spots`, `_restock_endless_arena()`, and `_resolve_walkable_spawn()` via MCP first. Add backward-compatible `Marker2D` group spawn support (`ChestSpawn`, `BarrelSpawn`, `CollectableSpawn`, `BossSpawn`) and verify `dungeon_01.tscn` and `dungeon_endless.tscn`.

### Task M.3 — Build New Interactive Props (Cover, Ink Jar, Dash Pad)
- **Targets**: `scenes/breakable_prop.tscn`, `scripts/breakable_prop.gd`, `scenes/ink_jar_prop.tscn` (new), `scripts/ink_jar_prop.gd` (new), `scenes/dash_pad_prop.tscn` (new), `scripts/dash_pad_prop.gd` (new)
- **Requirements**:
  - Use verified sprites from `docs/ASSET_MAP.md`.
  - Add visual/HP variants to `breakable_prop.gd` (crate, sketch barrel, stone pillar) that block enemy projectiles and shatter with paper-scrap particles + small coin drop.
  - Build `scenes/ink_jar_prop.tscn` (breaks on hit -> spawns a `4s` player-friendly ink pool applying Ink Blot / bonus style to enemies inside, cleans up cleanly via `queue_free()`).
  - Build `scenes/dash_pad_prop.tscn` (`Area2D` chevron pad that gives the player a directional dash boost + brief speed burst with a `3s` cooldown indicator).
- **Acceptance Criteria**:
  - All props use proper 2D collision layers, zero `PointLight2D`, and clean up safely on floor reset/Quick Retry.
- **Antigravity Command**:
  > `/godot-feature` Follow Task M.3 in `@ENDLESS_AND_DAILY_MAPS_PLAN.md`. Read `docs/ASSET_MAP.md` and inspect `scenes/breakable_prop.tscn` and `scripts/breakable_prop.gd` via MCP first. Propose the node trees for `ink_jar_prop.tscn` and `dash_pad_prop.tscn`, then implement all three prop types and verify them in a test run.

### Task M.4 — Build New Collectables (Doodle Star, Ink Vial, Magnet, Shield Scrap)
- **Targets**: `scenes/doodle_star_pickup.tscn` (new), `scenes/ink_vial_pickup.tscn` (new), `scenes/magnet_pickup.tscn` (new), `scenes/shield_scrap_pickup.tscn` (new), `scripts/collectable_pickup.gd` (new), `scripts/player.gd` / `scenes/player.tscn`, `scripts/currency_pickup.gd`
- **Requirements**:
  - Create one clean, strictly typed shared script `scripts/collectable_pickup.gd` with an `@export var pickup_type: PickupType` enum (`DOODLE_STAR`, `INK_VIAL`, `MAGNET`, `SHIELD_SCRAP`) so all four collectables share crisp bobbing animation, magnet-pull radius, pickup VFX/SFX (`combat_vfx.gd`, `AudioManager`), and `floating_damage.gd` callout text.
  - Wire **Magnet Bookmark** to pull all active `currency_pickup.gd` nodes across the arena for `8s`, and **Shield Scrap** to absorb 1 hit cleanly without breaking the player's Style Combo Meter.
  - Wire **Doodle Star** into run score / S-rank tracking in `dungeon_base.gd` and `end_screen.gd`.
- **Acceptance Criteria**:
  - All 4 collectables trigger cleanly on player contact, play crisp feedback, and reset cleanly on Quick Retry.
- **Antigravity Command**:
  > `/godot-feature` Follow Task M.4 in `@ENDLESS_AND_DAILY_MAPS_PLAN.md`. Read `docs/ASSET_MAP.md` and inspect `scenes/health_pickup.tscn`, `scripts/currency_pickup.gd`, and `scenes/player.tscn` via MCP first. Build `scripts/collectable_pickup.gd` and the 4 collectable scenes using real assets, wire Magnet and Shield Scrap cleanly, and verify in `scenes/dungeon_endless.tscn`.

### Task M.5 — Redesign `scenes/dungeon_endless.tscn` ("The Sketchbook Colosseum")
- **Targets**: `scenes/dungeon_endless.tscn`, `scripts/dungeon_base.gd`, `scripts/atmosphere_controller.gd`
- **Requirements**:
  - Rebuild `scenes/dungeon_endless.tscn` using Godot MCP into the **4-Quadrant Colosseum + Central Showdown Ring** layout with `Wall/TileMapLayer` cover walls, corner Cover Groves, Hazard Kill-Zones (`spike_trap.tscn`, `explosive_barrel.tscn`, `dash_pad_prop.tscn`, `ink_jar_prop.tscn`), rich non-colliding edge storytelling props from `docs/ASSET_MAP.md`, and `Marker2D` spawn groups (`ChestSpawn`, `BarrelSpawn`, `CollectableSpawn`, `BossSpawn`).
  - Add 3 lightweight wave-phase prop overlays (`Phase1Props`, `Phase2Props`, `Phase3Props`) that cycle cleanly every 3 waves alongside `AtmosphereController.apply_floor_biome()` so the Colosseum physically evolves as mutators stack.
  - Between waves (`_restock_endless_arena()`), restock barrels/ink jars and spawn 1–2 collectables (Doodle Star, Magnet, Ink Vial, or Shield Scrap) on `CollectableSpawn` markers.
- **Acceptance Criteria**:
  - All enemies (including `ShieldbearerEnemy`, `InkBlotterEnemy`, and Wave 5 **The Ink Warlord**) navigate cleanly around cover with zero stuck spawns.
  - Maintains 60 FPS under `gl_compatibility` with zero `PointLight2D` nodes.
- **Antigravity Command**:
  > `/godot-feature` Follow Task M.5 in `@ENDLESS_AND_DAILY_MAPS_PLAN.md`. Read `docs/ASSET_MAP.md` and inspect `scenes/dungeon_endless.tscn` via MCP first. Propose the 4-Quadrant Colosseum layout, marker placements, and 3-wave prop evolution plan for approval, then rebuild `scenes/dungeon_endless.tscn` and verify wave transitions + boss wave via MCP.

### Task M.6 — Build `scenes/dungeon_daily.tscn` ("The Architect's Graph-Paper Gauntlet")
- **Targets**: `scenes/dungeon_daily.tscn` (new), `autoload/scenemanager.gd`, `scripts/dungeon_base.gd`, `scripts/atmosphere_controller.gd`
- **Requirements**:
  - Create `scenes/dungeon_daily.tscn` inheriting `scripts/dungeon_base.gd`, styled with `assets/PNG/Minimal Off-White Graph Paper.png`, crisp blueprint/red-margin borders, and hand-drawn architectural edge doodles.
  - Build **5 hand-crafted layout preset nodes** (`Layout_Crossroads`, `Layout_TwinBridges`, `Layout_SpiralInkwell`, `Layout_PillarCourtyard`, `Layout_HazardGauntlet`), each containing its own destructible cover, traps, Ink Jars, Dash Pads, and `CollectableSpawn` / `ChestSpawn` markers.
  - In `dungeon_base.gd`, when `daily_mode == true`, deterministically enable `layouts[daily_seed % 5]` (disabling and removing collision of the other 4 before enemies spawn) and spawn deterministic Doodle Stars + collectables.
  - Update `autoload/scenemanager.gd` so Daily Doodle launches `scenes/dungeon_daily.tscn` directly.
- **Acceptance Criteria**:
  - Launching Daily Doodle twice on the same date loads the exact same layout, props, and collectables; changing `daily_seed` cleanly switches across all 5 distinct layouts.
  - Zero phantom collisions from disabled layout presets.
- **Antigravity Command**:
  > `/godot-feature` Follow Task M.6 in `@ENDLESS_AND_DAILY_MAPS_PLAN.md`. Read `docs/ASSET_MAP.md` and inspect `autoload/scenemanager.gd` and `scenes/dungeon_01.tscn` via MCP first. Propose the node structure for `scenes/dungeon_daily.tscn` and its 5 seeded layout presets for approval, then build the scene, wire `SceneManager`, and test multiple seeds via MCP.

### Task M.7 — Navigation, Spawn & Android 60 FPS Verification Pass
- **Targets**: `scenes/dungeon_endless.tscn`, `scenes/dungeon_daily.tscn`, `scripts/dungeon_base.gd`
- **Requirements**:
  - Verify `_resolve_walkable_spawn()` never spawns enemies, chests, or collectables inside walls or overlapping props across all 5 Daily Doodle layouts and all 3 Endless Colosseum wave phases.
  - Confirm zero `PointLight2D` nodes, zero orphan timers/puddles on Quick Retry, and smooth 60 FPS frame pacing on Android (`gl_compatibility`, `canvas_items` + `expand`).
- **Acceptance Criteria**:
  - Stress-testing Endless Waves 1–6 and all 5 Daily Doodle seeds produces zero console errors, zero stuck enemies, and crisp visual readability on phone screens.
- **Antigravity Command**:
  > `/godot-debug` Follow Task M.7 in `@ENDLESS_AND_DAILY_MAPS_PLAN.md`. Test Endless Waves 1–6 in `scenes/dungeon_endless.tscn` and all 5 layout seeds in `scenes/dungeon_daily.tscn` via MCP, verify zero stuck spawns, phantom collisions, `PointLight2D` nodes, or console errors, and fix any issues found.

## Exit Checklist
- [ ] `docs/ASSET_MAP.md` maps real existing sprites from `assets/PNG/` and `assets/Tilesheet/` (zero placeholder art).
- [ ] `scenes/dungeon_endless.tscn` feels like an evolving, hand-illustrated Sketchbook Colosseum with distinct tactical zones.
- [ ] `scenes/dungeon_daily.tscn` has its own Graph-Paper Blueprint identity and rotates cleanly across 5 deterministic hand-crafted layouts by date seed.
- [ ] New props (destructible cover, Ink Jar, Dash Pad) and collectables (Doodle Star, Ink Vial, Magnet Bookmark, Shield Scrap) make both modes deeply replayable at 60 FPS on Android.
