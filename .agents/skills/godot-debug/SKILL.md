---
name: godot-debug
description: "Root-cause debugging workflow for Scribble Wars runtime errors, null nodes, UID/scene mismatches, broken signals, or Android rendering issues via Godot MCP. Do not use for new features (use godot-feature instead)."
---
# Scribble Wars — Root-Cause Debug Workflow

1. **Capture exact error evidence**
   - Read the exact Godot console error, stack trace, or reproduction steps via Godot MCP (or the user's report).

2. **Inspect live scene & wiring**
   - Use Godot MCP to inspect the failing scene tree, node names, `@onready` paths, autoload calls (`SceneManager`, `AudioManager`, `NetworkClient`, `SaveManager`, `ModMenu`), and 2D collision bitmasks.
   - Verify whether any broken reference is caused by a mismatched `res://` path, `uid://` reference, or signal signature.

3. **State root cause before patching**
   - Explain the exact cause in 1-2 sentences before modifying any file.

4. **Apply minimal fix & verify**
   - Make the smallest targeted fix without refactoring unrelated code.
   - Re-run the scene via Godot MCP and verify zero console errors or warnings.
   - If the bug reflects a recurring project gotcha, record a one-line entry under `Known Issues & Gotchas` in `TASKS.md`.
