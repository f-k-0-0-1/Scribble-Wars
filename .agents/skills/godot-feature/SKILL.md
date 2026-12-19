---
name: godot-feature
description: "End-to-end workflow for building a new feature, weapon, enemy, perk, dungeon element, or UI panel in Scribble Wars using Godot MCP. Do not use for pure bug fixing (use godot-debug instead)."
---
# Scribble Wars — Feature Implementation Workflow

1. **Inspect context via MCP**
   - Read `ARCHITECTURE.md` and `TASKS.md`.
   - Inspect target `.tscn` scenes and related scripts (`weapon_catalog.gd`, `enemy_base.gd`, `equipment.gd`, `ui_theme.gd`, etc.) via Godot MCP.
   - Check existing 2D collision layers/masks on neighboring nodes before configuring new physics bodies or areas.

2. **Plan before editing (required if >2 files or any autoload/catalog changes)**
   - List exact scenes, nodes, scripts, signals, catalog entries, and Android touch/UI impacts.
   - Wait for user approval before editing.

3. **Implement cleanly**
   - Apply scene/node changes via Godot MCP tools (never hand-edit `.gd.uid` or `uid://` strings).
   - Write strictly typed Godot 4.7 GDScript following `.agents/rules/gdscript.md`.
   - Ensure any new control or HUD element works with `joystick_controls.tscn` and `canvas_items` + `expand` scaling, without adding `PointLight2D` overhead.

4. **Verify and update tracker**
   - Run the affected scene (`dungeon_01.tscn`, `dungeon_endless.tscn`, `main_menu.tscn`, etc.) via Godot MCP.
   - Check console/debugger logs and resolve every error or warning.
   - Update `TASKS.md` and summarize exact files, nodes, and signals changed.
