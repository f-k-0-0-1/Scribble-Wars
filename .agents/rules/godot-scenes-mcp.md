---
trigger: model_decision
description: "Apply whenever creating, inspecting, or modifying Scribble Wars scenes (.tscn), resources (.tres), shaders, nodes, signals, or project.godot using Godot MCP."
---
# Scribble Wars — Godot MCP & Scene Rules

1. **Inspect before editing**: Always inspect the live scene tree, node names, and collision bitmasks via Godot MCP before making changes.
2. **Use MCP for scene mutations**: Add nodes, attach scripts, set `@export` values, and wire signals through Godot MCP tools rather than raw `.tscn` text edits so `uid://` and `ext_resource` IDs stay valid in Godot 4.7.
3. **Respect flat `scenes/` layout**: Do not move existing `.tscn` files into new subdirectories or rename them; `dungeon_*.tscn`, `player.tscn`, and `*_catalog.gd` depend on current paths.
4. **Android viewport & rendering checks**:
   - UI nodes must anchor cleanly for `stretch/mode="canvas_items"` and `stretch/aspect="expand"`.
   - Do not add `PointLight2D` nodes for glows, projectiles, or traps; use baked textures, additive sprites, or lightweight shaders compatible with `gl_compatibility`.
5. **Verify runtime logs**: After every scene edit, run the target scene via MCP and confirm zero `Node not found`, `Invalid call`, shader compile, or parser errors.
