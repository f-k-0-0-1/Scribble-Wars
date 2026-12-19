# Scribble Wars — Android Touch Optimization & Shop UI Redesign Plan

Drop this file into your `Scribble-Wars/` project root next to `AGENTS.md`. Work through Tasks T.1–T.6 in order (one fresh Antigravity chat per task, `git commit` after each verified step).

## Objective
Fix broken touch scrolling in the Shop and across every scrollable list in Scribble Wars, redesign the cramped **Shop UI tabs (`Weapons`, `Upgrades`, `Black Market`)** into bold, high-craft notebook folder tabs, and apply consistent AAA Android touch ergonomics across every menu, slider, button, and overlay in Godot 4.7 (`canvas_items` + `expand`, `gl_compatibility`).

## Root-Cause Engineering Spec (Godot 4.7 Android Touch)

### Why `ScrollContainer` Fails to Scroll on Android
Fix all four root causes rather than patching only one:
1. **Mouse-from-touch emulation**: Verify `input_devices/pointing/emulate_mouse_from_touch=true` in `project.godot` so `ScrollContainer` receives drag gestures natively.
2. **Child `mouse_filter` swallowing drags**: Every `PanelContainer`, `MarginContainer`, `VBoxContainer`, `HBoxContainer`, `Label`, `TextureRect`, and non-interactive card wrapper inside a `ScrollContainer` **must** use `Control.MOUSE_FILTER_IGNORE` (labels/icons) or `Control.MOUSE_FILTER_PASS` (interactive cards/buttons)—never `MOUSE_FILTER_STOP`.
3. **Deadzone too small (`scroll_deadzone`)**: Set `scroll.scroll_deadzone = 20` (18–24px) on every `ScrollContainer`. Too low causes taps to become accidental micro-scrolls; too high makes scrolling feel sticky.
4. **Accidental purchases while scrolling**: Buy buttons inside a `ScrollContainer` must trigger only on `pressed` (release) with `action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE` and ignore the tap if the pointer moved further than `scroll_deadzone`.

### Whole-Game Android Touch Standards
- **Minimum Touch Target**: Every interactive button, tab, checkbox, and close icon must be at least `56x56` logical pixels (`custom_minimum_size`) with at least `10–12px` spacing between adjacent clickable elements.
- **Sliders & Toggles**: Give `HSlider` grabbers generous touch hitboxes (`custom_minimum_size.y >= 48`) so thumbs don't miss thin bars in `pause_menu.tscn`.
- **No Click-Through**: Every modal/overlay backdrop (`shop_overlay`, `perk_draft_overlay`, `pause_menu`, `end_screen`) must use `MOUSE_FILTER_STOP` on its dimmed background `ColorRect` so touches never bleed into `joystick_controls.tscn` or `player.tscn`.
- **Release Stuck Inputs on Overlay Open**: Whenever Shop, Perk Draft, or Pause opens, immediately reset `virtual_joystick.gd` and release held gameplay actions (`attack`, `block`, `dash`) so the player never resumes stuck running or firing.
- **Android Back Gesture (`NOTIFICATION_WM_GO_BACK_REQUEST`)**: Handle system Back consistently across every screen (close active overlay -> unpause -> confirm quit on Main Menu).

## Shop UI Tabs & Ledger Redesign Spec

Upgrade the **Weapons**, **Upgrades**, and **Black Market** tabs in `scripts/shop_overlay.gd` from small flat buttons into bold **Notebook Folder Index Tabs**:

| Tab | Accent Token (`ui_theme.gd`) | Visual Identity | Sizing & Layout |
| :--- | :--- | :--- | :--- |
| **Weapons** | `COBALT_INK` (`#2D6CDF`) | Ink weapon silhouette + bold label | `min_height: 60–64px`, `SIZE_EXPAND_FILL` (equal 1/3 width) |
| **Upgrades** | `HIGHLIGHT_GOLD` (`#F4D03F`) | Upward ink chevron/star + bold label | `min_height: 60–64px`, `SIZE_EXPAND_FILL` (equal 1/3 width) |
| **Black Market** | `RED_MARGIN` (`#D9383A`) | Red-ink stamp / skull accent + bold label | `min_height: 60–64px`, `SIZE_EXPAND_FILL` (equal 1/3 width) |

### Tab & Card Craft Rules
- **Active Tab**: Bright `PAPER_CARD` (`#F4F1EA`) fill, thick `3px` `INK_PRIMARY` border on top/left/right with **0px bottom border** so it visually merges into the ledger body below, colored top accent strip (`5px`), `INK_PRIMARY` bold text (`>= 20px`), and a subtle `4px` upward pop + pencil-tap SFX on switch.
- **Inactive Tabs**: Slightly recessed (`4px` top margin), muted paper fill (`#DAD6CC`), `2px` `INK_PRIMARY` border, `INK_MUTED` text, cleanly separated by `6–8px` horizontal gap.
- **Shop Item Cards**:
  - Full-width horizontal notebook ledger rows (`min_height: 92–104px`) with `12px` internal padding and `10px` vertical separation.
  - Left: Crisp item icon (`56x56` ink frame). Middle: Bold title + concise 1-line stat effect (no wall of text). Right: Large thumb-friendly Buy button (`min_size: 116x56`) showing exact Gold/Ink Shard cost—highlighted when affordable, cleanly dimmed/struck-through when unaffordable, and stamped `"OWNED"` / `"MAX"` when complete.
- **Scroll Affordance**: Keep a sleek thin ink scrollbar visible while scrolling (`scroll_vertical_custom_step`) plus a subtle bottom paper-fade gradient whenever more items exist below the fold so players immediately know they can swipe up.

## Atomic Task Plan (Execute in Order)

### Task T.1 — Touch Input Foundation & Reusable Scroll Helpers
- **Targets**: `project.godot`, `scripts/ui_theme.gd`, `scripts/virtual_joystick.gd`
- **Requirements**:
  - Inspect `project.godot` via MCP and confirm `input_devices/pointing/emulate_mouse_from_touch=true` (add if missing).
  - Add `configure_touch_scroll(scroll: ScrollContainer, deadzone: int = 20)` to `scripts/ui_theme.gd` that sets `scroll_deadzone`, `follow_focus = false`, `horizontal_scroll_mode = SCROLL_MODE_DISABLED` (for vertical lists), and recursively ensures non-interactive children use `MOUSE_FILTER_IGNORE` while interactive cards/buttons use `MOUSE_FILTER_PASS` + `ACTION_MODE_BUTTON_RELEASE`.
  - Add a `reset_touch_state()` helper on `scripts/virtual_joystick.gd` (and `scenes/joystick_controls.tscn`) that clears active touch indices and releases held gameplay actions when any modal opens.
- **Acceptance Criteria**:
  - Helper functions are strictly typed GDScript 4.7 and ready for all UI scripts.
  - Opening an overlay never leaves the player stuck moving or firing.
- **Antigravity Command**:
  > `/godot-feature` Follow Task T.1 in `@ANDROID_TOUCH_UI_PLAN.md`. Inspect `project.godot`, `scripts/ui_theme.gd`, and `scripts/virtual_joystick.gd` via MCP first, then verify `emulate_mouse_from_touch`, add `configure_touch_scroll()` to `ui_theme.gd`, and add `reset_touch_state()` to the touch controls.

### Task T.2 — Fix Shop Touch Scrolling & Accidental-Buy Protection
- **Targets**: `scripts/shop_overlay.gd`
- **Requirements**:
  - Apply `ui_theme.configure_touch_scroll()` to the Shop item `ScrollContainer` and audit every dynamically spawned item card so no child `Panel`, `Label`, `TextureRect`, or `Button` blocks vertical swipe gestures (`MOUSE_FILTER_STOP` removed from list internals).
  - Add smooth vertical touch-drag momentum (lightweight inertial decay on release if Godot's default touch drag feels abrupt) and a bottom scroll-hint gradient that hides automatically when scrolled to the bottom.
  - Ensure dragging over a Buy button scrolls the list cleanly without accidentally purchasing the item.
- **Acceptance Criteria**:
  - Swiping anywhere on the Shop item list (including directly over cards and Buy buttons) scrolls smoothly with touch.
  - Clean single taps on Buy buttons purchase reliably; drags never trigger accidental purchases.
- **Antigravity Command**:
  > `/godot-feature` Follow Task T.2 in `@ANDROID_TOUCH_UI_PLAN.md`. Inspect `scripts/shop_overlay.gd` via MCP first, diagnose every `mouse_filter` and `ScrollContainer` property blocking touch scrolling, apply `configure_touch_scroll()` + drag-safe Buy buttons + bottom scroll-fade hint, and verify scrolling and purchasing via MCP.

### Task T.3 — Redesign Shop Tabs (`Weapons`, `Upgrades`, `Black Market`) & Ledger Cards
- **Targets**: `scripts/shop_overlay.gd`, `scripts/ui_theme.gd`
- **Requirements**:
  - Rebuild the **Weapons**, **Upgrades**, and **Black Market** tab bar using the Notebook Folder Index Tab spec above (`min_height >= 60px`, equal `SIZE_EXPAND_FILL` widths, `COBALT_INK` / `HIGHLIGHT_GOLD` / `RED_MARGIN` top accent strips, seamless merge into the ledger body, bold readable font, and pencil-tap SFX via `AudioManager`).
  - Upgrade the Shop item cards inside each tab to roomy `92–104px` ledger rows with crisp icon frames, clear stat deltas, large `116x56` Buy buttons, and distinct Affordable / Unaffordable / Owned / Maxed states.
  - Ensure the Shop header displays Gold, Ink Shards, and a thumb-sized (`56x56`) Close (`X`) button cleanly inside Android safe-area margins.
- **Acceptance Criteria**:
  - All three tabs look sharp, balanced, and easy to tap on both 16:9 and 20:9 phone screens without text clipping.
  - Switching tabs resets scroll position to top (`scroll_vertical = 0`) and animates cleanly while paused (`PROCESS_MODE_ALWAYS`).
- **Antigravity Command**:
  > `/godot-feature` Follow Task T.3 in `@ANDROID_TOUCH_UI_PLAN.md`. Inspect `scripts/shop_overlay.gd` and `scripts/ui_theme.gd` via MCP first, propose the updated tab bar and item card hierarchy for approval, then implement the Notebook Folder Tabs (`Weapons`, `Upgrades`, `Black Market`) and upgraded ledger item cards.

### Task T.4 — Whole-Game Android Touch & Scroll Audit (All Menus & Overlays)
- **Targets**: `scripts/perk_draft_overlay.gd`, `scenes/pause_menu.tscn`, `scripts/pause_menu.gd`, `scenes/main_menu.tscn`, `scripts/main_menu.gd`, `scenes/end_screen.tscn`, `scenes/server_list.tscn`, `scripts/server_list.gd`
- **Requirements**:
  - Audit every `ScrollContainer`, `HSlider`, `CheckButton`, `OptionButton`, and `Button` across all menus and overlays via MCP.
  - Apply `configure_touch_scroll()` to every scrollable list (including `server_list.tscn`, `pause_menu.tscn` settings/comfort lists, and `main_menu.tscn` selectors).
  - Enforce `min_size >= 56px` height on all interactive buttons, widen slider touch height (`>= 48px`), add `>= 10px` spacing between stacked buttons, and set `MOUSE_FILTER_STOP` on every modal dim backdrop to prevent click-through.
- **Acceptance Criteria**:
  - Every scrollable list in the game scrolls smoothly with touch.
  - Zero tiny buttons, overlapping sliders, or click-through leaks on any screen.
- **Antigravity Command**:
  > `/godot-feature` Follow Task T.4 in `@ANDROID_TOUCH_UI_PLAN.md`. Audit all UI scenes (`pause_menu`, `main_menu`, `end_screen`, `server_list`, `perk_draft_overlay`) via MCP first, list every undersized touch target, unconfigured `ScrollContainer`, or missing backdrop `MOUSE_FILTER_STOP`, then apply the fixes cleanly after my approval.

### Task T.5 — Android Back Gesture & Overlay State Hygiene
- **Targets**: `scenes/main_menu.tscn`, `scripts/main_menu.gd`, `scenes/pause_menu.tscn`, `scripts/pause_menu.gd`, `scripts/shop_overlay.gd`, `scripts/perk_draft_overlay.gd`
- **Requirements**:
  - Handle `NOTIFICATION_WM_GO_BACK_REQUEST` (Android system Back button/swipe) and the `back` input action consistently:
    - Shop open -> closes Shop cleanly (never leaves game stuck paused).
    - Pause Menu open -> resumes gameplay cleanly (or closes sub-modal like HUD Customizer first).
    - Main Menu -> shows a compact notebook "Quit Game?" confirmation instead of instantly killing the app.
  - Call `reset_touch_state()` on `joystick_controls.tscn` whenever Shop, Perk Draft, or Pause opens.
- **Acceptance Criteria**:
  - Pressing Android Back in any state performs the intuitive action with zero stuck pause states or stuck movement inputs.
- **Antigravity Command**:
  > `/godot-feature` Follow Task T.5 in `@ANDROID_TOUCH_UI_PLAN.md`. Inspect how `back` and pause state are currently handled across `main_menu.gd`, `pause_menu.gd`, `shop_overlay.gd`, and `perk_draft_overlay.gd` via MCP first, then standardize `NOTIFICATION_WM_GO_BACK_REQUEST` handling and call `reset_touch_state()` whenever an overlay opens.

### Task T.6 — On-Device Android Touch QA Checklist
Verify these on a real Android phone (or touch-emulated 16:9 + 20:9 viewports):
- [ ] **Shop scrolling**: Swipe up/down starting on item text, icons, AND directly over Buy buttons—scrolls smoothly with zero accidental purchases.
- [ ] **Shop tabs**: `Weapons`, `Upgrades`, and `Black Market` tabs are large, crisp, distinct, and comfortable to tap with either thumb.
- [ ] **Pause & Comfort/Touch**: Sliders, toggles, and scroll areas respond cleanly on first touch without fighting each other.
- [ ] **No stuck inputs**: Opening Shop or Pause mid-sprint/mid-fire and closing it never leaves the player stuck moving or shooting.
- [ ] **Notch & gesture safety**: No buttons clip into camera cutouts or Android bottom gesture bars across 16:9 and 20:9 screens.
