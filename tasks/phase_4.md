# Scribble Wars — Phase 4 Plan: Meta-Loop, Android 60 FPS Optimization & Launch

Drop this file into your `Scribble-Wars/` project root next to `AGENTS.md`. Execute one atomic task per Antigravity chat and `git commit` after each verified milestone.

## Phase 4 Objective
Lock in long-term player retention (unlockable Sketchbook Compendium + Daily Doodle seeded runs), guarantee rock-solid 60 FPS on mid-range Android devices under `gl_compatibility`, and prepare a clean, release-ready build.

## Meta-Progression & Launch Targets

| System | Goal | Persistence / Tech Basis | Target Files |
| :--- | :--- | :--- | :--- |
| **The Sketchbook** | Unlockable compendium for weapons, enemies, perks, and boss kills with milestone rewards | Stored in `SaveManager` JSON/ConfigFile with backward-compatible schema migration | `autoload/save_manager.gd`, `scenes/main_menu.tscn`, `*_catalog.gd` |
| **Daily Doodle Run** | One shared daily seeded run (fixed hero + seed from UTC date) with S-rank chase | Deterministic `RandomNumberGenerator.seed` from `YYYYMMDD` | `autoload/save_manager.gd`, `scripts/main_menu.gd`, `scripts/dungeon_base.gd` |
| **Object Pooling** | Zero GC/instantiation spikes during chaotic Endless waves on Android | Pre-warmed pools for bullets, arrows, floating damage, and hit VFX | `PlayerBullet.tscn`, `PlayerArrow.tscn`, `GunnerBullet.tscn`, `Arrow.tscn`, `floating_damage.gd` |
| **Release Hygiene** | Clean Play Store APK/AAB with debug tools gated and multiplayer intentionally scoped | `OS.is_debug_build()` gates + `export_presets.cfg` check + feature flag for `NetworkClient` | `project.godot`, `export_presets.cfg`, `autoload/network_client.gd`, `README.md` |

## Atomic Task Plan (Execute in Order)

### Task 4.1 — The Sketchbook (Compendium & Unlock Milestones)
- **Targets**: `autoload/save_manager.gd`, `scripts/weapon_catalog.gd`, `scripts/perk_catalog.gd`, `scripts/hero_catalog.gd`, `scenes/main_menu.tscn`
- **Requirements**:
  - Extend `autoload/save_manager.gd` (preserving existing save files safely) to track lifetime stats: discovered enemies, weapon kills, total parries, hazard kills, and boss clears per hero.
  - Add 6–8 concrete unlock milestones (e.g., *"Land 15 timed parries -> unlock Parry Riposte Epic perk"*, *"Defeat The Ink Warlord -> unlock Axe starter option"*, *"Reach Endless Floor 6 -> unlock Outlaw alternate ink tint"*).
  - Build a clean notebook-tabbed **Sketchbook** overlay accessible from `main_menu.tscn` showing discovered entries, silhouettes for locked items, and unlock progress bars.
- **Acceptance Criteria**:
  - Existing player save data loads without wiping personal bests or streaks.
  - Unlock notifications pop cleanly on `end_screen.tscn` when a milestone is reached.
- **Antigravity Command**:
  > `/godot-feature` Follow Task 4.1 in `@PHASE_4.md`. Inspect `autoload/save_manager.gd`, the catalog scripts, and `scenes/main_menu.tscn` via MCP first. Propose the backward-compatible save schema and Sketchbook UI plan for approval, then implement and verify unlock tracking.

### Task 4.2 — Daily Doodle Run (Seeded Daily Challenge)
- **Targets**: `autoload/save_manager.gd`, `scripts/main_menu.gd`, `scripts/dungeon_base.gd`, `scripts/end_screen.gd`
- **Requirements**:
  - Generate a deterministic integer seed from the current UTC date (`YYYYMMDD`) so room order, perk drafts, and enemy waves are identical for everyone on that day.
  - Add a **DAILY DOODLE** card on `main_menu.tscn` showing today's assigned Hero, difficulty, and the player's best grade/score for today (tracked per date in `SaveManager`).
- **Acceptance Criteria**:
  - Launching Daily Doodle twice on the same day produces the same hero, room sequence, and initial perk draft.
  - Normal runs remain fully randomized and unaffected by the daily seed.
- **Antigravity Command**:
  > `/godot-feature` Follow Task 4.2 in `@PHASE_4.md`. Inspect `scripts/main_menu.gd`, `scripts/dungeon_base.gd`, and `autoload/save_manager.gd` via MCP first, then implement the deterministic `YYYYMMDD` Daily Doodle Run mode and daily best tracking.

### Task 4.3 — Android Object Pooling (Projectiles, Damage Numbers & VFX)
- **Targets**: `scenes/PlayerBullet.tscn`, `scenes/PlayerArrow.tscn`, `scenes/GunnerBullet.tscn`, `scenes/Arrow.tscn`, `scripts/floating_damage.gd`, `scripts/combat_vfx.gd`
- **Requirements**:
  - Create a lightweight reusable `PoolManager` (or scene-level pool helper) that pre-warms and recycles `PlayerBullet`, `PlayerArrow`, `GunnerBullet`, `Arrow`, and `floating_damage` instances instead of calling `instantiate()` and `queue_free()` on every shot.
  - Reset velocity, collision state, timers, and modulate cleanly whenever an object is borrowed from or returned to the pool.
- **Acceptance Criteria**:
  - Sustained SMG fire + 10+ active enemies in `scenes/dungeon_endless.tscn` shows zero stale projectiles, zero double-hits, and smooth frame pacing.
  - Pools flush safely on floor transitions and Quick Retry.
- **Antigravity Command**:
  > `/godot-feature` Follow Task 4.3 in `@PHASE_4.md`. Inspect the projectile scenes, `scripts/floating_damage.gd`, and `scripts/combat_vfx.gd` via MCP first. Propose the pooling lifecycle and reset contract for approval, then implement object pooling and stress-test in `scenes/dungeon_endless.tscn`.

### Task 4.4 — Android GPU, Texture & Export Preset Audit
- **Targets**: `project.godot`, `export_presets.cfg`, `scenes/dungeon_endless.tscn`, `resources/player_damage.gdshader`
- **Requirements**:
  - Audit all 33 `.tscn` scenes via MCP/search to confirm zero accidental `PointLight2D` nodes or heavy unbatched shaders remain.
  - Verify `renderer/rendering_method.mobile="gl_compatibility"`, `import_etc2_astc=true`, and Android export settings in `export_presets.cfg` (architecture targets `arm64-v8a`, orientation lock, icon assets, clean version code/name).
  - Verify `player_damage.gdshader` compiles cleanly under `gl_compatibility` with zero warnings.
- **Acceptance Criteria**:
  - Zero shader warnings or mobile renderer incompatibilities.
  - Clean Android export configuration ready for release signing and device profiling.
- **Antigravity Command**:
  > `/godot-feature` Follow Task 4.4 in `@PHASE_4.md`. Audit all scenes for `PointLight2D` usage, inspect `project.godot`, `resources/player_damage.gdshader`, and `export_presets.cfg` via MCP, and report any Android `gl_compatibility` risks or fixes before applying approved changes.

### Task 4.5 — Multiplayer Feature Flag, Polish & Project `README.md`
- **Targets**: `autoload/network_client.gd`, `scenes/server_list.tscn`, `scenes/main_menu.tscn`, `README.md`
- **Requirements**:
  - Add a clean boolean feature flag (e.g., `ENABLE_MULTIPLAYER: bool = false` for v1.0 Play Store launch, toggleable to `true` for v1.1 co-op testing) so `server_list.tscn` / `NetworkClient` never exposes unfinished netcode to public players while keeping all your existing multiplayer code intact.
  - Create a crisp, well-structured `README.md` at the repo root documenting controls, Godot 4.7 setup, architecture overview, and Android export notes.
- **Acceptance Criteria**:
  - When `ENABLE_MULTIPLAYER` is `false`, the Multiplayer button is cleanly hidden/badged "Coming Soon" and `NetworkClient` stays idle.
  - `README.md` accurately reflects the project structure and setup.
- **Antigravity Command**:
  > `/godot-feature` Follow Task 4.5 in `@PHASE_4.md`. Inspect `autoload/network_client.gd`, `scenes/server_list.tscn`, and `scenes/main_menu.tscn` via MCP first, add a clean `ENABLE_MULTIPLAYER` feature flag without deleting multiplayer code, and create an accurate root `README.md`.

## Phase 4 Exit Checklist
- [ ] The Sketchbook tracks discoveries and unlocks milestones cleanly across app restarts.
- [ ] Daily Doodle Run generates deterministic daily dungeons and records daily best grades.
- [ ] Object pooling eliminates frame-time spikes during Endless Mode stress tests on Android.
- [ ] Release APK/AAB has `ModMenu` disabled, zero `PointLight2D` mobile bottlenecks, and multiplayer cleanly gated for v1.0 launch.
