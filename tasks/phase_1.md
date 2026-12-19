# Scribble Wars — Phase 1 Plan: Tech Cleanup & Notebook UI Overhaul

Drop this file into your `Scribble-Wars/` project root next to `AGENTS.md` and `TASKS.md`. Work through the tasks in order (one fresh Antigravity chat per task, `git commit` after each verified task).

## Phase 1 Objective
Establish rock-solid project hygiene (`project.godot` 2D collision layer names and release-safe `ModMenu`) and upgrade every screen and HUD element into a cohesive **Living Spiral Notebook** UI designed for Android (`gl_compatibility`, `stretch/mode="canvas_items"`, `stretch/aspect="expand"`).

## Notebook UI Design Spec

### Color Tokens
Define these constants inside `scripts/ui_theme.gd` so every screen and overlay shares one source of truth.

| Token | Hex | Role |
| :--- | :--- | :--- |
| `PAPER_BG` | `#E2E5E8` | Base notebook canvas (matches `project.godot` default background) |
| `PAPER_CARD` | `#F4F1EA` | Index cards, modals, sticky notes, button fills |
| `INK_PRIMARY` | `#1C1E26` | Primary text, hand-drawn borders, icons, hard drop shadows |
| `INK_MUTED` | `#555B6E` | Secondary labels, descriptions, inactive tabs |
| `RULED_LINE` | `#A8C0D6` | Subtle notebook horizontal lines and dividers |
| `RED_MARGIN` | `#D9383A` | HP bars, damage/danger states, Cursed perks, boss headers |
| `HIGHLIGHT_GOLD` | `#F4D03F` | Gold currency, selected focus, combo peaks, Primary Play CTA |
| `COBALT_INK` | `#2D6CDF` | Ink Shards, Parry/Shield indicator, Active Reload sweet spot |
| `PURPLE_MARKER` | `#7B4AE2` | Epic perk rarity and weapon overclock highlights |

### Visual & Motion Standards
- **Borders & Shadows**: Use 2–3px dark ink borders (`INK_PRIMARY`) and hard 3–4px offset shadows (`Color(0.11, 0.12, 0.15, 0.85)`) instead of soft blurry glows—crisper on Android and cheaper under `gl_compatibility`.
- **Button Juice**: Every interactive button animates on press (`scale: 1.0 -> 0.94 -> 1.03 -> 1.0` over `0.12s`) and plays a dry pencil-tap SFX via `AudioManager`.
- **Card Presentation**: Perk and shop cards appear like dealt index cards with slight tilt (`-2°`, `0°`, `+2°`), staggered slide-in (`0.06s` delay between cards), and top highlighter-streak rarity bars.
- **Zero `PointLight2D` in UI/HUD**: Use flat ink textures, CanvasItem modulation, or lightweight shaders only.
- **Android Safe Area**: Wrap HUD and menu root containers in a safe-area margin helper using `DisplayServer.get_display_safe_area()` so notches and rounded corners never clip buttons or HP bars.

## Atomic Task Plan (Execute in Order)

### Task 1.1 — Name 2D Collision Layers & Gate `ModMenu` for Release
- **Targets**: `project.godot`, `autoload/mod_menu.gd`
- **Requirements**:
  - Inspect existing `collision_layer` and `collision_mask` bitmasks on `scenes/player.tscn`, `scenes/ArcherEnemy.tscn`, `scenes/PlayerBullet.tscn`, `scenes/spike_trap.tscn`, and `scenes/dungeon_01.tscn` via Godot MCP.
  - Add matching human-readable `[layer_names]` entries under `2d_physics/` in `project.godot` without changing any existing numeric bitmask assignments.
  - Guard `autoload/mod_menu.gd` behind `OS.is_debug_build()` (disable input listeners, UI visibility, and cheat hotkeys in release builds).
- **Acceptance Criteria**:
  - `project.godot` shows named 2D physics layers matching actual scene bitmasks.
  - `ModMenu` still works in editor/debug runs and is completely inactive in release builds.
  - Zero console errors when launching `scenes/dungeon_01.tscn`.
- **Antigravity Command**:
  > `/godot-feature` Follow Task 1.1 in `@PHASE_1.md`. Inspect existing 2D collision layers on player, enemy, projectile, and hazard scenes via Godot MCP first, list the exact bitmask mapping for my approval, then add the matching `2d_physics` layer names in `project.godot` and gate `autoload/mod_menu.gd` with `OS.is_debug_build()`.

### Task 1.2 — Rebuild `ui_theme.gd` & Hand-Inked Button Styles
- **Targets**: `scripts/ui_theme.gd`, `resources/button_style.tres`
- **Requirements**:
  - Centralize all Color Tokens from this spec in `scripts/ui_theme.gd`.
  - Add helper builders for reusable `StyleBoxFlat` / `StyleBoxTexture` presets: Primary Highlighted Button (`HIGHLIGHT_GOLD`), Secondary Paper Button (`PAPER_CARD`), Danger/Cursed Button (`RED_MARGIN`), Index Card Panel, and Sticky Note Panel—all with 2–3px `INK_PRIMARY` borders and crisp offset shadows.
  - Add a reusable `attach_button_juice(button: BaseButton)` utility (press squash-and-stretch via `Tween` + `AudioManager` tap SFX) and a `apply_safe_area_margins(control: Control)` helper.
- **Acceptance Criteria**:
  - No breaking changes to existing callers of `ui_theme.gd`.
  - Reusable style and button-juice helpers work cleanly across all UI scenes.
- **Antigravity Command**:
  > `/godot-feature` Follow Task 1.2 in `@PHASE_1.md`. Inspect `scripts/ui_theme.gd` and `resources/button_style.tres` via MCP first, then implement the centralized notebook palette constants, reusable panel/button styles, `attach_button_juice()`, and `apply_safe_area_margins()` without breaking existing references.

### Task 1.3 — Android Safe-Area HUD & Thumb-Arc Touch Controls
- **Targets**: `scenes/joystick_controls.tscn`, `scripts/virtual_joystick.gd`, `scripts/minimap_hud.gd`
- **Requirements**:
  - Apply `apply_safe_area_margins()` to the HUD root so Android camera cutouts never overlap health, minimap, or touch buttons.
  - Organize right-hand touch buttons in `scenes/joystick_controls.tscn` into a natural thumb arc: largest button = **Attack**, outer arc = **Dash**, **Block/Parry**, **Swap Weapon**, **Heal Flask** (minimum 48dp touch size, clear ink icons, no accidental overlap).
  - Style `scripts/minimap_hud.gd` as a clean pinned corner sketch with a thin ink frame and toggle/collapse support so the center 70% of the screen stays unobstructed.
- **Acceptance Criteria**:
  - HUD adapts cleanly across 16:9, 20:9, and notched Android aspect ratios (`canvas_items` + `expand`).
  - All touch actions (`attack`, `dash`, `block`, `swap_weapon`, heal) fire reliably without blocking joystick movement.
- **Antigravity Command**:
  > `/godot-feature` Follow Task 1.3 in `@PHASE_1.md`. Inspect `scenes/joystick_controls.tscn`, `scripts/virtual_joystick.gd`, and `scripts/minimap_hud.gd` via MCP first. Apply safe-area margins, refine the right-hand thumb-arc button layout and notebook styling, and verify zero overlaps or console errors in `scenes/dungeon_01.tscn`.

### Task 1.4 — Diegetic World-Space Reload & Bow Charge Bars
- **Targets**: `scenes/player.tscn`, `scripts/gun_weapon.gd`, `scripts/smg_weapon.gd`, `scripts/bow_weapon.gd`
- **Requirements**:
  - Add a lightweight world-space indicator node above `player.tscn` (pure `Control` or `_draw()` ink bar, no `PointLight2D`) that appears only while reloading Pistol/SMG or charging the Bow.
  - Highlight the **Active Reload** sweet spot in `COBALT_INK` (and flash `HIGHLIGHT_GOLD` on a successful active reload / overcharge).
  - Show a crisp ink tension arc/bar for Bow hold-charge that pulses when piercing power-shot is ready.
- **Acceptance Criteria**:
  - Indicator automatically hides when idle or using melee weapons.
  - Player can time active reloads and bow charges without looking away from combat.
- **Antigravity Command**:
  > `/godot-feature` Follow Task 1.4 in `@PHASE_1.md`. Inspect `scenes/player.tscn`, `scripts/gun_weapon.gd`, `scripts/smg_weapon.gd`, and `scripts/bow_weapon.gd` via MCP first. Plan and implement a lightweight world-space ink bar above the player for active reload timing and bow charge state, then verify in `scenes/dungeon_01.tscn`.

### Task 1.5 — Main Menu "Notebook Cover" Redesign
- **Targets**: `scenes/main_menu.tscn`, `scripts/main_menu.gd`
- **Requirements**:
  - Restyle `scenes/main_menu.tscn` as a crisp spiral-notebook cover (lined paper background, red vertical margin line, bold inked title with subtle idle float/tilt).
  - Establish clear 3-tier button hierarchy: oversized **PLAY** button (`HIGHLIGHT_GOLD`), secondary row for **HERO / DIFFICULTY** selection (Knight, Outlaw, Rogue + 3 difficulty tiers), and compact icons/buttons for **SETTINGS** and **MULTIPLAYER** (keep `server_list.tscn` accessible but visually secondary).
  - Attach `ui_theme.gd` button juice to every interactive control and display personal best / highest grade from `SaveManager`.
- **Acceptance Criteria**:
  - Scales cleanly across narrow and wide Android screens with safe-area padding.
  - Hero selection, difficulty selection, and Play launch work with zero errors.
- **Antigravity Command**:
  > `/godot-feature` Follow Task 1.5 in `@PHASE_1.md`. Inspect `scenes/main_menu.tscn` and `scripts/main_menu.gd` via MCP first, propose the layout tree changes for approval, then redesign the main menu into the notebook-cover layout using `ui_theme.gd` styles and button juice.

### Task 1.6 — Perk Draft & Shop Index-Card Overlays
- **Targets**: `scripts/perk_draft_overlay.gd`, `scripts/shop_overlay.gd`, `scripts/perk_catalog.gd`
- **Requirements**:
  - Restyle `perk_draft_overlay.gd` so the 3 perk choices deal onto the screen as tilted index cards (`-2°`, `0°`, `+2°`) with staggered slide-in animations and highlighter-colored rarity bands.
  - Make stat impacts scannable at a glance (short bold headline + 1-line effect, no dense paragraphs).
  - Restyle `shop_overlay.gd` as a torn notebook ledger showing current Gold / Ink Shards clearly, with crisp affordance states (dimmed/crossed-out when unaffordable, ink stamp on purchase).
- **Acceptance Criteria**:
  - Touch targets are comfortable on phone screens; animations stay smooth even when the game tree is paused (`PROCESS_MODE_ALWAYS`).
  - Purchasing and drafting perks apply cleanly with zero signal or null errors.
- **Antigravity Command**:
  > `/godot-feature` Follow Task 1.6 in `@PHASE_1.md`. Inspect `scripts/perk_draft_overlay.gd` and `scripts/shop_overlay.gd` via MCP first, then upgrade both overlays to the tilted index-card and notebook-ledger design with pause-safe `Tween` animations and clear affordability states.

### Task 1.7 — End Screen Ink-Stamp Grade & 1.5s Quick Retry
- **Targets**: `scenes/end_screen.tscn`, `scripts/end_screen.gd`, `autoload/scenemanager.gd`
- **Requirements**:
  - Restyle `scenes/end_screen.tscn` as a graded test/report sheet: animate Floors Cleared, Enemies Defeated, Peak Style Combo, and Ink Shards Earned ticking up rapidly.
  - Slam the final **S / A / B / C** grade onto the sheet as a rotated red/gold rubber ink stamp (`scale: 2.4 -> 0.95 -> 1.0` + subtle container shake + stamp SFX via `AudioManager`).
  - Add a prominent **QUICK RETRY** button (`HIGHLIGHT_GOLD`) right next to **MAIN MENU** that resets run state cleanly and loads Floor 1 immediately via `SceneManager`.
- **Acceptance Criteria**:
  - Quick Retry resets player HP, weapons, perks, combo, and enemies cleanly with no leaked state from the previous run.
  - Run stats and personal bests persist properly in `SaveManager`.
- **Antigravity Command**:
  > `/godot-feature` Follow Task 1.7 in `@PHASE_1.md`. Inspect `scenes/end_screen.tscn`, `scripts/end_screen.gd`, and `autoload/scenemanager.gd` via MCP first. Add the animated report-sheet stat roll-up, S/A/B/C ink-stamp slam, and a clean Quick Retry flow, then test back-to-back retries in MCP.

### Task 1.8 — Page-Wipe Transitions, Pause Sheet & Sticky-Note Onboarding
- **Targets**: `scenes/loading_screen.tscn`, `scripts/loading_screen.gd`, `scenes/pause_menu.tscn`, `scripts/pause_menu.gd`, `scripts/onboarding_hints.gd`
- **Requirements**:
  - Upgrade `scenes/loading_screen.tscn` / `SceneManager` transitions to a crisp `0.25s` paper-wipe transition instead of a plain black fade.
  - Apply the unified `ui_theme.gd` notebook modal style and button juice to `scenes/pause_menu.tscn`.
  - Style `scripts/onboarding_hints.gd` as compact yellow sticky notes (`HIGHLIGHT_GOLD` tint, slight rotation) that show one concise control hint at a time and peel away once performed.
- **Acceptance Criteria**:
  - Scene transitions between Main Menu, Dungeon floors, and End Screen feel snappy and match the notebook aesthetic.
  - Pause menu and onboarding hints never leave input locked or overlap touch controls.
- **Antigravity Command**:
  > `/godot-feature` Follow Task 1.8 in `@PHASE_1.md`. Inspect `scenes/loading_screen.tscn`, `scenes/pause_menu.tscn`, and `scripts/onboarding_hints.gd` via MCP first, then implement the paper-wipe transition, notebook pause modal styling, and sticky-note onboarding hints.

## Phase 1 Exit Checklist
- [ ] All 2D physics collision layers are named in `project.godot` and `ModMenu` is disabled in release builds.
- [ ] Every screen (`main_menu`, HUD, `perk_draft_overlay`, `shop_overlay`, `pause_menu`, `end_screen`, `loading_screen`) uses `ui_theme.gd` notebook tokens and safe-area margins.
- [ ] Quick Retry works cleanly across 3 consecutive runs with zero state leaks or console errors.
- [ ] Exported Android APK tested on device at 60 FPS with zero clipped buttons or overlapping touch controls.
