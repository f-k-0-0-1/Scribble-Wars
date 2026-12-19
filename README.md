# Scribble Wars

A fast-paced 2D hand-drawn notebook action-roguelike built with **Godot 4.7** for **Android (`gl_compatibility`)** and Desktop.

## Features
- **Living Spiral Notebook UI**: Unified paper/ink theme (`scripts/ui_theme.gd`), safe-area HUD insets, thumb-arc mobile controls, tilted perk index cards, and rubber-stamp grade results.
- **6 Unlockable Weapons & Overclocks**: Sword, Spear, Pistol, Bow, SMG, and Battle Axe with Dash-Attacks, Bow Hold-Charge, Active Reload Overcharge, and Tier 2+ Overclocks.
- **Synergy Builds & Risk-Reward**: Ink Bleed, Parry Riposte, Hazard Master perks, Red-Ink Cursed Deals, branching exit doors, and the Ink Burst (`[F]` / `BURST`) ultimate.
- **3 Dungeon Biomes + Endless Arena**: Distinct floor aesthetics, Eraser Shieldbearer, Ink Blotter, Chest Mimics, Floor 3 **The Ink Warlord** boss, and stacking Endless Mode mutators.
- **Meta-Progression**: The Sketchbook compendium & unlock milestones, Daily Doodle seeded runs, and Armory upgrades persisted via `SaveManager` (`user://save.cfg`).

## Controls
- **Move**: `W A S D` / Virtual Joystick
- **Attack / Hold Bow Charge**: `J` / `Enter` / Touch Attack
- **Block / Timed Parry**: `Shift` / Touch Shield
- **Dash**: `Space` / Touch Dash
- **Swap Weapon**: `Q` or `1`–`6` / Touch Swap
- **Reload**: `R` (guns) | **Heal Flask**: `H` | **Ink Burst Ultimate**: `F` / Touch Burst

## Setup & Android Export
1. Open the project in **Godot 4.7+** (`project.godot`).
2. Mobile renderer is configured to `gl_compatibility` with `ETC2/ASTC` VRAM compression and zero dynamic `PointLight2D` nodes.
3. Developer `ModMenu` (`autoload/mod_menu.gd`) is gated behind `OS.is_debug_build()`, and unfinished co-op networking is gated by `NetworkClient.ENABLE_MULTIPLAYER = false`.
