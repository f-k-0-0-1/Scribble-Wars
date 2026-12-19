# Scribble Wars — Tasks & Session Tracker

Keep one atomic task under **Active Task** per Antigravity chat session.

## Active Task
- [ ] **[Task Title]**
  - **Target scenes/scripts**: `res://scenes/...`, `res://scripts/...`
  - **Acceptance criteria**:
    - [ ] [Exact gameplay or UI behavior]
    - [ ] Works with both desktop Input Map actions and Android touch controls (`joystick_controls.tscn`)
    - [ ] Zero Godot console errors or warnings via MCP run

## Up Next
- [ ] [Next feature, balance pass, or bug fix]

## Completed
- [x] Added Scribble Wars Antigravity rules, architecture map, and Godot MCP skills

## Known Issues & Gotchas
- **Godot 4.7 `.gd.uid` sidecars**: Every script has a `.gd.uid` file and `project.godot` uses `uid://` paths for `SceneManager`, `AudioManager`, `NetworkClient`, and the main scene. Never edit or delete `.uid` files manually.
- **Unnamed 2D collision layers**: `project.godot` does not define 2D layer names—inspect `player.tscn`, `enemy_base.gd`, and projectile scenes via MCP before editing collision layers or masks.
- **Mixed casing in `scenes/`**: Keep existing `PascalCase` (`ArcherEnemy.tscn`, `SmgWeapon.tscn`) and `snake_case` (`dungeon_01.tscn`, `spike_trap.tscn`) filenames intact so `uid://` and `res://` references never break.
- **Mobile GPU performance**: Avoid dynamic `PointLight2D` nodes (keep baked glows like `spike_trap.tscn`) to maintain smooth frame rates under `gl_compatibility` on Android.
