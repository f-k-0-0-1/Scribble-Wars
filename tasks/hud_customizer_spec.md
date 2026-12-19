# Scribble Wars — AAA HUD Control Customizer Spec & Build Plan

Drop this file into your `Scribble-Wars/` project root next to `AGENTS.md`. Work through Tasks H.1–H.5 in order (one fresh Antigravity chat per task, `git commit` after each verified step).

## Feature Objective
Add a **Customize HUD Layout** button inside `scenes/pause_menu.tscn` under the **Comfort & Touch** section that launches a full-featured, zero-lag, AAA-style mobile HUD editor (inspired by *COD Mobile* / *Dead Cells Mobile*), styled in Scribble Wars' **Living Spiral Notebook** aesthetic and engineered for Godot 4.7 (`gl_compatibility`, `stretch/mode="canvas_items"`, `stretch/aspect="expand"`).

## Core Architecture & Optimization Rules

### 1. Resolution-Independent Safe-Area Coordinates (Zero Drift Across Phones)
Never save raw pixel coordinates. Store every customizable HUD element relative to the Android safe area (`DisplayServer.get_display_safe_area()`):
- `pos_norm: Vector2` (`0.0..1.0` inside the safe-area rectangle, anchored to the element's center)
- `scale: float` (`0.65..1.60`, default `1.0`)
- `opacity: float` (`0.25..1.0`, default `0.85`)
- `visible: bool` (allowed to toggle for optional widgets like `minimap`; locked `true` for core controls like `joystick` and `attack`)

When applying a layout at runtime or on viewport resize (`get_viewport().size_changed`), convert `pos_norm` back into safe-area coordinates and clamp so no button can ever clip under a camera notch or fall off-screen.

### 2. Customizable Elements Registry
Every HUD element registers a stable string ID so future buttons (like Phase 2's `ink_burst`) inherit defaults automatically without breaking older saves:

| Control ID | Target Node / Function | Scale Range | Can Hide? |
| :--- | :--- | :--- | :--- |
| `move_joystick` | Virtual movement stick (`virtual_joystick.gd`) | `0.75..1.50` | No |
| `btn_attack` | Primary attack button | `0.75..1.60` | No |
| `btn_dash` | Dash / dodge button | `0.65..1.50` | No |
| `btn_block` | Shield block / timed parry button | `0.65..1.50` | No |
| `btn_swap` | Swap weapon button | `0.65..1.40` | No |
| `btn_heal` | Heal Flask button | `0.65..1.40` | No |
| `btn_ink_burst` | Ink Burst ultimate (Phase 2 ready; auto-skipped if absent) | `0.65..1.50` | Yes |
| `btn_pause` | In-game pause button | `0.70..1.30` | No |
| `minimap` | Corner minimap widget (`minimap_hud.gd`) | `0.65..1.40` | Yes |

### 3. AAA Editor UX & Visual Polish
- **Live Dimmed Backdrop**: Opens as a `CanvasLayer` (`layer = 100`, `process_mode = Node.PROCESS_MODE_ALWAYS`) directly over the paused dungeon so players position controls against real gameplay framing.
- **Notebook Graph Grid & Snap Guides**: Draw a faint `RULED_LINE` (`#A8C0D6`) graph-paper grid and dashed `COBALT_INK` (`#2D6CDF`) center-alignment snap lines inside a single lightweight `Control._draw()` call—only invoke `queue_redraw()` while dragging (zero per-frame allocations).
- **Selection & Overlap Feedback**:
  - Selected control shows a crisp `COBALT_INK` dashed frame + subtle scale pulse.
  - If two touch hitboxes overlap, outline both in `RED_MARGIN` (`#D9383A`) with a compact `"Overlap"` warning badge (non-blocking, so claw players can still place buttons close if intentional).
- **Auto-Docking Inspector Bar**:
  - Compact notebook-styled floating bar showing controls for the selected button: **Scale slider**, **Opacity slider**, **4-way 2px Micro-Nudge pad** (`↑ ↓ ← →`), and **Reset Button**.
  - Automatically glides to the top edge if the player drags a button into the bottom half (and vice versa), so the inspector never blocks the button being moved.
- **Presets, 3 Save Slots & Undo/Redo**:
  - **3 Player Slots**: `Layout 1`, `Layout 2`, `Layout 3` switchable with one tap.
  - **Built-in Archetypes**: `2-Thumb Default`, `3-Finger Claw`, and `Left-Handed` (mirrored).
  - **Undo / Redo**: 15-step lightweight dictionary snapshot stack.
  - **Save & Apply / Discard / Reset All**: Saving writes to `SaveManager` and immediately updates the live `joystick_controls.tscn` HUD without reloading the dungeon.

### 4. Performance & Input Safety (`gl_compatibility`)
- **Strict Input Isolation**: Consume `InputEventScreenTouch` and `InputEventScreenDrag` in the customizer (`get_viewport().set_input_as_handled()`) so drags never trigger weapon attacks or joystick movement underneath.
- **Single-Finger Drag Lock**: Track active `touch_index: int` so resting a second finger on the screen never teleports the selected button.
- **Zero `PointLight2D` or Heavy Blur Shaders**: Use flat dark-ink scrim (`Color(0.11, 0.12, 0.15, 0.55)`) and crisp `ui_theme.gd` paper cards.

### 5. `SaveManager` Schema (Backward-Compatible)
Store under a dedicated `"hud_customization"` key inside `autoload/save_manager.gd`:

```json
{
  "schema_version": 1,
  "active_slot": 1,
  "grid_snap": true,
  "slots": {
    "1": {
      "move_joystick": { "x": 0.14, "y": 0.78, "scale": 1.0, "opacity": 0.85, "visible": true },
      "btn_attack": { "x": 0.86, "y": 0.78, "scale": 1.15, "opacity": 0.90, "visible": true }
    }
  }
}
```

## Atomic Task Plan (Execute in Order)

### Task H.1 — Layout Data Model, Built-In Presets & `SaveManager` Persistence
- **Targets**: `scripts/hud_layout_data.gd` (new), `autoload/save_manager.gd`
- **Requirements**:
  - Create `scripts/hud_layout_data.gd` (`class_name HudLayoutData`) defining the Control ID registry, safe-area normalized conversion helpers (`norm_to_screen`, `screen_to_norm`, `clamp_to_safe_area`), and 3 built-in presets (`2-Thumb Default`, `3-Finger Claw`, `Left-Handed`).
  - Add `get_hud_layout(slot: int)`, `save_hud_layout(slot: int, data: Dictionary)`, `get_active_hud_slot()`, and `set_active_hud_slot(slot: int)` to `autoload/save_manager.gd` with automatic merging of missing control IDs so future buttons never crash old saves.
- **Acceptance Criteria**:
  - Saving, reloading, and switching slots persists cleanly across app restarts without touching existing run stats or unlocks.
  - Invalid or out-of-bounds values clamp safely to valid ranges.
- **Antigravity Command**:
  > `/godot-feature` Follow Task H.1 in `@HUD_CUSTOMIZER_SPEC.md`. Inspect `autoload/save_manager.gd` via MCP first, then create `scripts/hud_layout_data.gd` with normalized safe-area coordinate math + 3 built-in presets and add backward-compatible 3-slot HUD persistence to `SaveManager`.

### Task H.2 — Live Runtime Layout Applicator on `joystick_controls.tscn`
- **Targets**: `scenes/joystick_controls.tscn`, `scripts/virtual_joystick.gd`, `scripts/minimap_hud.gd`
- **Requirements**:
  - Expose a clean `apply_hud_layout(layout: Dictionary)` method on the root script of `scenes/joystick_controls.tscn` (and hook into `minimap_hud.gd` if separate) that maps each Control ID to its actual node, applies normalized safe-area position, scale (around center pivot), opacity (`modulate.a`), and visibility.
  - Auto-apply the active saved layout in `_ready()` and re-apply cleanly on `get_viewport().size_changed`.
  - Ensure `virtual_joystick.gd` recalculates its resting center and touch deadzone correctly after being repositioned or scaled.
- **Acceptance Criteria**:
  - Changing scale or position updates hitboxes and joystick drag origin accurately with zero offset bugs.
  - Works seamlessly across 16:9, 20:9, and notched viewports.
- **Antigravity Command**:
  > `/godot-feature` Follow Task H.2 in `@HUD_CUSTOMIZER_SPEC.md`. Inspect `scenes/joystick_controls.tscn`, `scripts/virtual_joystick.gd`, and `scripts/minimap_hud.gd` via MCP first, then implement `apply_hud_layout()` with safe-area positioning, centered pivot scaling, viewport-resize handling, and joystick origin recalibration.

### Task H.3 — Full-Screen Drag-and-Drop HUD Customizer Overlay & Smart Guides
- **Targets**: `scenes/hud_customizer_overlay.tscn` (new), `scripts/hud_customizer_overlay.gd` (new)
- **Requirements**:
  - Build `scenes/hud_customizer_overlay.tscn` (`CanvasLayer`, `layer = 100`, `PROCESS_MODE_ALWAYS`) using Godot MCP tools.
  - Spawn lightweight interactive proxy widgets matching every registered Control ID's real icon/size, supporting single-finger `touch_index` drag locking, safe-area clamping, optional 24px grid snap, dashed `COBALT_INK` center-alignment guides, and `RED_MARGIN` overlap detection.
  - Render grid and alignment guides via a single `_draw()` layer redrawn only on drag/selection changes.
- **Acceptance Criteria**:
  - Dragging feels buttery smooth at 60 FPS while the game is paused; zero input leaks to `player.tscn` or `virtual_joystick.gd`.
  - No button can be dragged outside the safe area.
- **Antigravity Command**:
  > `/godot-feature` Follow Task H.3 in `@HUD_CUSTOMIZER_SPEC.md`. Propose the node tree for `scenes/hud_customizer_overlay.tscn` for approval, then build the pause-safe drag-and-drop overlay with single-finger touch locking, single-`_draw()` graph grid + alignment snap guides, and overlap highlights.

### Task H.4 — Auto-Docking Inspector Bar, Nudge Pad, Presets & Undo/Redo
- **Targets**: `scenes/hud_customizer_overlay.tscn`, `scripts/hud_customizer_overlay.gd`, `scripts/ui_theme.gd`
- **Requirements**:
  - Add the notebook-styled **Inspector Bar** (`ui_theme.gd` card style + `attach_button_juice`) with Scale slider (`65%–160%`), Opacity slider (`25%–100%`), 4-way 2px Micro-Nudge buttons, Grid Snap toggle, and Reset Selected button.
  - Auto-dock the Inspector Bar to the top or bottom edge away from the currently dragged control (`Tween` `0.15s` slide).
  - Add Top Action Strip: Slot selector (`1 / 2 / 3`), Preset dropdown (`2-Thumb Default`, `3-Finger Claw`, `Left-Handed`), **Undo / Redo** (15-step stack), **Reset All** (confirm modal), **Cancel** (confirm if dirty), and **Save & Apply** (`HIGHLIGHT_GOLD`).
- **Acceptance Criteria**:
  - Every edit pushes cleanly onto the Undo/Redo stack; Save & Apply persists to `SaveManager` and updates the live HUD immediately.
  - Unsaved changes prompt confirmation before discarding.
- **Antigravity Command**:
  > `/godot-feature` Follow Task H.4 in `@HUD_CUSTOMIZER_SPEC.md`. Inspect `scenes/hud_customizer_overlay.tscn`, `scripts/hud_customizer_overlay.gd`, and `scripts/ui_theme.gd` via MCP first, then add the auto-docking inspector bar, 2px micro-nudge pad, 3-slot + preset switcher, 15-step undo/redo stack, and Save/Discard confirmation dialogs.

### Task H.5 — Wire into Pause Menu ("Comfort & Touch") & Verification
- **Targets**: `scenes/pause_menu.tscn`, `scripts/pause_menu.gd`
- **Requirements**:
  - Locate the **Comfort & Touch** section in `scenes/pause_menu.tscn` / `scripts/pause_menu.gd` and add a prominent **Customize HUD Layout** button (`ui_theme.gd` highlighted style + button juice).
  - Tapping it hides the pause panel cleanly, opens `scenes/hud_customizer_overlay.tscn`, and restores the pause menu smoothly when the player saves or cancels—keeping the dungeon paused throughout and never leaving `get_tree().paused` stuck.
  - Also reflect the live applied layout immediately when resuming gameplay.
- **Acceptance Criteria**:
  - Opening from Pause Menu -> customizing -> Save & Apply -> Resuming gameplay immediately reflects all positions, scales, and opacities with zero console errors.
  - Back button (`back` / Android Escape) inside the customizer triggers Cancel/Discard safely instead of unpausing the game mid-edit.
- **Antigravity Command**:
  > `/godot-feature` Follow Task H.5 in `@HUD_CUSTOMIZER_SPEC.md`. Inspect `scenes/pause_menu.tscn` and `scripts/pause_menu.gd` via MCP first, add the **Customize HUD Layout** button under Comfort & Touch, wire open/close/back-key handling safely, and test a full pause -> customize -> save -> resume loop in `scenes/dungeon_01.tscn`.

## Feature Exit Checklist
- [ ] Accessible under **Pause Menu -> Comfort & Touch -> Customize HUD Layout**.
- [ ] Drag, scale (`65%–160%`), opacity (`25%–100%`), 2px micro-nudge, grid snap, alignment guides, and overlap warnings all work at 60 FPS while paused.
- [ ] 3 player layout slots + 3 built-in presets (`2-Thumb`, `3-Finger Claw`, `Left-Handed`) + Undo/Redo persist cleanly in `SaveManager`.
- [ ] Zero input leaks to gameplay, zero notch clipping on Android, and live HUD updates immediately on Save & Apply.
