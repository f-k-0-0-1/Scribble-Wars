---
trigger: glob
globs: "*.gd, **/*.gd"
description: "Godot 4.7 GDScript typing, naming, lifecycle, UID sidecar, and Android performance standards for Scribble Wars."
---
# Scribble Wars — GDScript 4.7 Rules

## Static Typing
- Type all variables, parameters, and return values (`-> void`, `-> float`, `Array[Node2D]`).
- Avoid `:=` on untyped `Variant` expressions (such as dictionary lookups or `get_node()`).

## Script Structure & Naming
- `PascalCase` for `class_name` and node names; `snake_case` for variables, functions, parameters, and signals; `UPPER_SNAKE_CASE` for constants and enums; `_leading_underscore` for private helpers.
- Keep section order consistent: `class_name` / `extends` -> `signal` -> `enum` / `const` -> `@export` -> public vars -> private vars -> `@onready` -> `_ready` / `_process` / `_physics_process` -> public methods -> private methods.

## Lifecycle & Mobile Performance
- Keep physics and `move_and_slide()` inside `_physics_process(delta: float)` (`max_physics_steps_per_frame=4`).
- Cache child nodes with `@onready` instead of querying `$` or `get_node()` inside frame loops.
- Guard cached references to enemies, projectiles, or pickups with `is_instance_valid(obj)` before calling methods on them.
- Avoid per-frame array/dictionary allocations or heavy string formatting in `_process` / `_physics_process` to prevent GC stutters on Android.

## Sidecar & Autoload Safety
- Never manually create, edit, or delete `.gd.uid` files—let Godot manage UIDs.
- Access singletons via their registered autoload names (`SceneManager`, `AudioManager`, `NetworkClient`, `SaveManager`, `ModMenu`) rather than `get_node("/root/...")`.
