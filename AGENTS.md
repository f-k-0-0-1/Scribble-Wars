# Scribble Wars — Agent Rules (Google Antigravity)

## Project Identity
- **Game**: Scribble Wars (`project.godot` name: `"Scribble Dungeon Android"`)
- **Genre & Style**: 2D action-roguelike with a hand-drawn notebook aesthetic (paper background `#E2E5E8`)
- **Engine**: Godot 4.7 (`Forward Plus` on desktop, `gl_compatibility` on Android mobile, ETC2/ASTC VRAM compression)
- **Viewport**: `stretch/mode="canvas_items"`, `stretch/aspect="expand"` (must scale cleanly across Android aspect ratios)
- **Architecture Map**: @ARCHITECTURE.md
- **Active Task Board**: @TASKS.md

## Registered Autoloads (Singletons)
Use these exact global names—never duplicate their responsibilities in scene scripts:
- `SceneManager` (`res://autoload/scenemanager.gd`)
- `AudioManager` (`res://autoload/audiomanager.gd`)
- `NetworkClient` (`res://autoload/network_client.gd`)
- `SaveManager` (`res://autoload/save_manager.gd`)
- `ModMenu` (`res://autoload/mod_menu.gd`)

## Registered Input Actions
All gameplay input must use these Input Map actions (plus `scenes/joystick_controls.tscn` for Android touch):
`up`, `down`, `left`, `right`, `back`, `attack`, `block`, `dash`, `swap_weapon`.
Never hardcode raw keycodes.

## Mandatory Execution Loop
1. **Inspect first**: Query the live scene tree, node paths, exported properties, and attached scripts via Godot MCP before editing.
2. **Plan multi-file changes**: If a task touches more than 2 scripts or scenes (or modifies an autoload/catalog), outline the exact files, nodes, and signals first and wait for approval.
3. **Keep changes atomic**: Touch only files required for the active task. Do not rename existing scenes, refactor unrelated systems, or modify `export_presets.cfg` unless explicitly asked.
4. **Verify via MCP**: Run the affected scene via Godot MCP and inspect console/debugger output. Fix all parser errors, null-node references, and warnings before reporting done.

## Hard Guardrails
- **Protect `.uid` & `uid://` references**: Godot 4.7 tracks `.gd.uid` sidecar files and `uid://` paths in `project.godot` and `.tscn` files. Never invent, hand-edit, or delete `.uid` files or `ext_resource` IDs.
- **Mobile GPU budget**: Target Android (`gl_compatibility`). Do not add dynamic `PointLight2D` nodes for glows or traps—use baked sprites, modulate/additive blends, or lightweight shaders instead.
- **Preserve flat `scenes/` naming**: Existing scenes live directly in `res://scenes/` (no subdirectories) with established filenames (`PascalCase` for weapons/enemies/projectiles, `snake_case` for dungeons/UI/props). Do not move or rename them.
- **Check 2D collision bitmasks live**: 2D physics layer names are not declared in `project.godot`. Always inspect existing nodes via MCP before setting `collision_layer` or `collision_mask`.
- **Sync task state**: Update `TASKS.md` after every verified change.
