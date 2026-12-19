# Scribble Wars — Project Architecture

Grounded in `f-k-0-0-1/Scribble-Wars` (`main` branch, Godot 4.7).

## Top-Level Directory Layout
- `res://autoload/` *(singular)* — 5 global singletons (`scenemanager.gd`, `audiomanager.gd`, `network_client.gd`, `save_manager.gd`, `mod_menu.gd`)
- `res://scenes/` — Flat directory containing all 33 `.tscn` scenes (no subdirectories)
- `res://scripts/` — 50 core `.gd` scripts + `scripts/states/` for state-machine logic
- `res://resources/` — `animations/`, `button_style.tres`, `player_damage.gdshader`
- `res://assets/` — `PNG/`, `Tilesheet/`, `VirtualJoystickPack/`, app icons and previews
- `res://audio/` — Music stems and SFX
- `res://fonts/` — Typography assets

## Core Systems & File Ownership

### 1. Player, Heroes & Combat
- **Player scene & visuals**: `scenes/player.tscn`, `scripts/player_animator.gd`, `resources/player_damage.gdshader`
- **Equipment & weapons**: `scripts/equipment.gd`, `scripts/weapon_catalog.gd`, `scripts/melee_weapon.gd`, `scripts/sword.gd`, `scripts/bow_weapon.gd`, `scripts/gun_weapon.gd`, `scripts/smg_weapon.gd`, `scripts/shield.gd`
- **Weapon & projectile scenes**: `Sword.tscn`, `SpearWeapon.tscn`, `AxeWeapon.tscn`, `BowWeapon.tscn`, `GunWeapon.tscn`, `SmgWeapon.tscn`, `Shield.tscn`, `PlayerArrow.tscn`, `PlayerBullet.tscn`
- **Combat feedback**: `scripts/combat_vfx.gd`, `scripts/floating_damage.gd`
- **Progression & economy**: `scripts/hero_catalog.gd`, `scripts/perk_catalog.gd`, `scripts/upgrade_catalog.gd`, `scripts/perk_draft_overlay.gd`, `scripts/shop_overlay.gd`, `scripts/field_merchant.gd`, `scripts/treasure_chest.gd`, `scripts/currency_pickup.gd`, `scenes/health_pickup.tscn`

### 2. Enemies, Squad AI & Boss
- **Base & orchestration**: `scripts/enemy_base.gd`, `scripts/enemy_manager.gd`, `scripts/squad_tactics.gd` (attack-token limiter so enemies flank instead of dogpiling)
- **Enemy variants**: `ArcherEnemy.tscn` (`archer_enemy.gd`, `Arrow.tscn`), `DualAxeEnemy.tscn` (`dual_axe_enemy.gd`), `GunnerEnemy.tscn` (`gunner_enemy.gd`, `GunnerBullet.tscn`), `SpearEnemy.tscn` (`spear_enemy.gd`)
- **Boss**: `scripts/boss_warlord.gd` (Floor 3 multi-phase boss, The Ink Warlord)

### 3. Dungeons & Interactive Hazards
- **Floors**: `dungeon_01.tscn` (`dungeon_01.gd`), `dungeon_02.tscn`, `dungeon_03.tscn`, `dungeon_endless.tscn`
- **Environment & props**: `scripts/atmosphere_controller.gd`, `breakable_prop.tscn`, `explosive_barrel.tscn`, `spike_trap.tscn`, `level_exit.tscn`

### 4. UI, Menus & Android Touch
- **Screens**: `Splash_Screen.tscn`, `main_menu.tscn`, `loading_screen.tscn`, `pause_menu.tscn`, `end_screen.tscn`, `server_list.tscn`
- **HUD & theming**: `scripts/minimap_hud.gd`, `scripts/onboarding_hints.gd`, `scripts/ui_theme.gd`, `resources/button_style.tres`
- **Touch controls**: `scenes/joystick_controls.tscn`, `scripts/virtual_joystick.gd`

### 5. Multiplayer / Remote Sync
- **Networking**: `autoload/network_client.gd`, `scenes/remote_player.tscn` (`remote_player.gd`), `scripts/remote_equipment_visual.gd`, `scenes/server_list.tscn` (`server_list.gd`)

## Architectural Rules
- **Catalog-first data**: Register new weapons, heroes, perks, or upgrades in their respective `*_catalog.gd` files instead of hardcoding definitions in UI or player scripts.
- **Call down, signal up**: Child nodes emit signals; parents or managers (`enemy_manager.gd`, `dungeon_01.gd`) coordinate cross-entity reactions.
- **Android-first UI**: Every new HUD panel or overlay must respect `canvas_items` + `expand` scaling, use `ui_theme.gd` styling, and never overlap `joystick_controls.tscn` touch zones.
