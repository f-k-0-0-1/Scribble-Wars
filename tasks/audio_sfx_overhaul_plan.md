# Scribble Wars — Whole-Game Audio, SFX & Haptic Feedback Overhaul Plan

Drop this file into your `Scribble-Wars/` project root next to `AGENTS.md`. Work through Tasks A.1–A.7 in order (one fresh Antigravity chat per task, `git commit` after each verified step).

## Objective
Integrate your newly added SFX library in `res://assets/` and a full-game **Android Haptic Feedback System** through a clean, voice-limited, non-clipping `AudioManager` architecture—giving every weapon, enemy telegraph, hazard, pickup, and notebook UI interaction crisp audio-tactile identity, with special priority on making the **Player Axe** feel heavy, punchy, and unmistakable.

## Audio Engineering Standards (Godot 4.7 Android)

1. **Centralized Event Registry (`autoload/audiomanager.gd`)**:
   - Store all SFX mappings inside `AudioManager` by semantic event key (e.g., `"axe_swing"`, `"axe_hit_heavy"`, `"parry_clang"`, `"ui_stamp_slam"`), supporting an `Array[AudioStream]` of variants per key so repeated hits pick a random variation automatically.
   - Never scatter hardcoded `preload("res://assets/...")` audio paths across individual weapon or enemy scripts.
2. **Pooled Voices & Anti-Clipping Cooldowns**:
   - Pre-allocate a fixed pool of `AudioStreamPlayer` nodes (12–16 combat voices + 4 pause-safe UI voices with `PROCESS_MODE_ALWAYS`) instead of spawning/freeing audio nodes per shot.
   - Enforce per-event minimum intervals (`min_interval_ms`, e.g., `45ms` for SMG fire, `35ms` for coin/shard pickups, `80ms` for multi-hit cleaves) and pitch randomization (`0.93..1.07`) so Endless Mode waves never distort or clip on phone speakers.
3. **Clean Mix & Loudness Hierarchy**:
   - Keep `Master` -> `Music`, `SFX_Combat`, `SFX_UI` buses balanced (with a gentle `AudioEffectLimiter` on `Master` or `SFX_Combat` to prevent 0 dB clipping during chained barrel explosions).
   - Ensure `pause_menu.tscn` audio sliders persist cleanly via `SaveManager`.

## Android Haptic Feedback Standards (Godot 4.7)

1. **Centralized, Throttled Haptics API (`AudioManager.play_haptic(pattern_id)`)**:
   - Keep haptics inside `AudioManager` (or a dedicated `Haptics` helper invoked by `AudioManager`) so audio and vibration fire in frame-exact sync via `Input.vibrate_handheld(duration_ms, amplitude)`.
   - **Never spam vibration**: Enforce per-pattern cooldowns and a global `min_gap_ms` (`35ms`) so rapid SMG fire or coin vacuums feel crisp rather than turning the phone into a numbing buzzer.
   - **Priority override**: Heavy combat events (Parry, Player Hurt, Barrel Blast, Kill-Cam, Axe Cleave) always take precedence over light ticks (SMG, coins, UI taps).
2. **Player Comfort Controls (`pause_menu.tscn` -> Comfort & Touch)**:
   - Add a **Haptics On/Off** toggle and **Haptic Strength** selector (`Low` = `0.5x`, `Medium` = `0.8x`, `High` = `1.0x`) under **Comfort & Touch**, saved in `SaveManager`.
   - Disable haptics cleanly on non-mobile platforms (`OS.has_feature("android")` or `OS.has_feature("mobile")`) without throwing desktop warnings.
3. **Android Export Permission**:
   - Confirm `permissions/vibrate=true` in `export_presets.cfg` so Android devices actually execute `Input.vibrate_handheld()`.

## Priority Spotlight: Player Axe SFX & Haptics Profile

The Axe (`scenes/AxeWeapon.tscn` / `scripts/melee_weapon.gd`) must sound and feel distinctly heavier and more brutal than the Sword and Spear. Map 5 distinct cues from your new SFX library paired with weighted haptic pulses:

| Event Key | Trigger Moment | SFX Mix & Pitch Target | Haptic Pulse (`ms` / `amp`) | Feel Goal |
| :--- | :--- | :--- | :--- | :--- |
| `axe_windup` | Heavy swing telegraph / lift starts | `-8 dB`, pitch `0.95..1.02` | None (or `8ms` / `0.25` on High) | Sells weight right before the arc releases |
| `axe_swing` | Active cleave arc | `-2 dB`, pitch `0.85..0.95` | `12ms` / `0.35` | Deep low-mid whoosh (noticeably lower than Sword/Spear) |
| `axe_hit` | Standard enemy impact | `0 dB`, pitch `0.92..1.04` | `28ms` / `0.75` | Chunky thud + sharp cut layered cleanly with hitstop |
| `axe_cleave_heavy` | Hitting 2+ enemies, crit, or Tier 2 Overclock | `+1 dB`, pitch `0.86..0.94` | Double-pulse `22ms` + `38ms` (`1.0`) | Heavy resonant crunch/slam that rewards multi-kills |
| `axe_guard_break` | Hitting `ShieldbearerEnemy` frontal shield | `0 dB`, pitch `0.90..1.00` | `36ms` / `0.95` | Heavy metallic/rubber smash communicating shield stagger |

## Whole-Game SFX & Haptics Coverage Map

| Domain | Required SFX Events | Haptic Pattern (`ms` / `amp` / cooldown) | Primary Target Files |
| :--- | :--- | :--- | :--- |
| **Weapons & Player** | `axe_*` (5 cues), `sword_swing/hit`, `spear_thrust/hit`, `pistol_shot/reload/active_reload_ok/overcharge`, `smg_shot/overdrive`, `bow_draw/release/power_shot`, `dash_whoosh`, `shield_block`, `parry_clang`, `heal_flask`, `ink_burst`, `player_hurt/death`, `weapon_swap` | Sword/Spear hit: `16ms/0.55`; Pistol: `14ms/0.50` (`28ms/0.85` overcharge); Active Reload OK: crisp double-tap `10ms + 18ms/0.80`; SMG: `8ms/0.30` (`>=90ms` cooldown); Bow full-charge lock: `8ms/0.35`, release: `22ms/0.70`; **Parry Clang**: `16ms + 30ms/1.0`; Dash: `10ms/0.35`; **Ink Burst**: `50ms/1.0`; Player Hurt: `40ms/0.95`; Kill-Cam hit: `45ms/1.0` | `AxeWeapon.tscn`, `melee_weapon.gd`, `sword.gd`, `gun_weapon.gd`, `smg_weapon.gd`, `bow_weapon.gd`, `shield.gd`, `equipment.gd`, `player.tscn` |
| **Enemies & Boss** | `enemy_telegraph_ping` (synced to Parry timing), `enemy_hit`, `enemy_death`, `shieldbearer_deflect`, `ink_blotter_cast/puddle`, `archer_shoot`, `gunner_shoot`, `warlord_roar/phase_shift/slam`, `mimic_ambush` | Shieldbearer deflect: `20ms/0.60`; **Ink Warlord** roar/phase shift/heavy slam: `45–55ms/1.0`; Mimic ambush: `30ms/0.85` (skip haptics on distant enemy shots to avoid noise) | `enemy_base.gd`, `shieldbearer_enemy.gd`, `ink_blotter_enemy.gd`, `archer_enemy.gd`, `gunner_enemy.gd`, `dual_axe_enemy.gd`, `spear_enemy.gd`, `boss_warlord.gd`, `treasure_chest.gd` |
| **World & Pickups** | `barrel_explode`, `spike_trigger`, `prop_break`, `chest_open`, `coin_pickup` (combo-escalating pitch), `shard_pickup`, `health_pickup`, `door_unlock` | Barrel blast: `45ms/1.0` (distance-attenuated); Spike trap kill: `22ms/0.65`; Prop break: `12ms/0.35`; Chest open: `20ms/0.55`; Special collectables/Health: `16ms/0.50`; Coins/Shards: `6ms/0.20` (`>=120ms` cooldown, off on Low) | `explosive_barrel.gd`, `spike_trap.gd`, `breakable_prop.gd`, `treasure_chest.gd`, `currency_pickup.gd`, `health_pickup.gd`, `level_exit.gd` |
| **Notebook UI Foley** | `ui_tap` (pencil tap), `ui_tab_switch`, `ui_shop_buy`, `ui_shop_denied`, `ui_card_deal`, `ui_perk_pick`, `ui_page_turn`, `ui_stat_tick`, `ui_stamp_slam` (S/A/B/C grade), `ui_hud_snap` | Button/Tab tap: `8ms/0.25`; Shop buy / Perk pick: `16ms/0.55`; Shop denied: `10ms + 10ms/0.50`; HUD Customizer snap: `8ms/0.30`; **S/A/B/C Stamp Slam**: `38ms/0.95` synced to shake | `ui_theme.gd`, `shop_overlay.gd`, `perk_draft_overlay.gd`, `end_screen.gd`, `loading_screen.gd`, `hud_customizer_overlay.gd`, `pause_menu.gd` |

## Atomic Task Plan (Execute in Order)

### Task A.1 — Scan New SFX Library in `assets/` & Create `docs/SFX_MAP.md`
- **Targets**: `docs/SFX_MAP.md` (new)
- **Requirements**:
  - Scan all audio files (`.wav`, `.ogg`, `.mp3`, `.flac`) inside `res://assets/` and `res://audio/` via MCP/filesystem.
  - Create `docs/SFX_MAP.md` mapping every event key in the tables above (starting with the 5 **Player Axe** cues) to exact verified `res://...` file paths from your new SFX library, listing multiple variants where available and flagging any missing cue that needs a fallback.
- **Acceptance Criteria**:
  - 100% of file paths in `docs/SFX_MAP.md` exist on disk—zero guessed or missing paths.
- **Antigravity Command**:
  > `/godot-feature` Follow Task A.1 in `@AUDIO_SFX_OVERHAUL_PLAN.md`. Scan all audio files in `res://assets/` and `res://audio/` via MCP first, then create `docs/SFX_MAP.md` mapping exact existing file paths to every event key (prioritizing the 5 Player Axe SFX cues). Do not invent any filenames.

### Task A.2 — Upgrade `autoload/audiomanager.gd` (Voice Pool, Variants, Cooldowns & Haptics Core)
- **Targets**: `autoload/audiomanager.gd`, `autoload/save_manager.gd`
- **Requirements**:
  - Implement a centralized `SFX_REGISTRY` dictionary populated from `docs/SFX_MAP.md` (supporting `streams: Array[AudioStream]`, `volume_db: float`, `pitch_min: float`, `pitch_max: float`, `min_interval_ms: int`, `bus: StringName`, and optional linked `haptic_id: StringName`).
  - Add pooled `play_sfx(event_id: StringName, volume_offset_db: float = 0.0, pitch_override: float = -1.0)` and pause-safe `play_ui_sfx(event_id: StringName)` methods that enforce per-event cooldowns and never break existing `AudioManager` callers.
  - Add `play_haptic(pattern_id: StringName, priority: int = 1)` and `play_haptic_pattern(pulses: Array)` inside `AudioManager` using `Input.vibrate_handheld(duration_ms, amplitude)`, with global cooldown throttling (`35ms`), priority override, mobile-platform gating, and `haptics_enabled` + `haptics_intensity` (`0.5 / 0.8 / 1.0`) persistence in `SaveManager`.
  - Verify `SFX_Combat` / `SFX_UI` / `Music` bus routing and add a gentle limiter safeguard if clipping occurs.
- **Acceptance Criteria**:
  - Existing calls to `AudioManager` continue working with zero errors.
  - Rapid-fire test calls respect `min_interval_ms` and haptic cooldowns without allocating nodes per frame.
- **Antigravity Command**:
  > `/godot-feature` Follow Task A.2 in `@AUDIO_SFX_OVERHAUL_PLAN.md`. Read `docs/SFX_MAP.md` and inspect `autoload/audiomanager.gd` and `autoload/save_manager.gd` via MCP first. Propose the pooled `SFX_REGISTRY` and throttled Android `play_haptic()` API for approval, then implement and verify zero errors on launch.

### Task A.3 — Player Axe (Priority) & Full 6-Weapon Combat SFX + Haptics Pass
- **Targets**: `scenes/AxeWeapon.tscn`, `scripts/melee_weapon.gd`, `scripts/sword.gd`, `scripts/gun_weapon.gd`, `scripts/smg_weapon.gd`, `scripts/bow_weapon.gd`, `scripts/shield.gd`, `scripts/equipment.gd`, `scenes/player.tscn`
- **Requirements**:
  - **Player Axe first**: Wire all 5 Axe cues (`axe_windup`, `axe_swing`, `axe_hit`, `axe_cleave_heavy`, `axe_guard_break`) and their weighted haptic pulses into `AxeWeapon.tscn` / `melee_weapon.gd` synced cleanly with hitstop.
  - Wire distinct SFX + haptics across Sword, Spear, Pistol (shot, reload, active reload double-tap, overcharged shot), SMG (rate-limited rapid fire + light throttled kick), Bow (full-charge lock tick + release), Shield (block + timed Parry surge), Dash, Weapon Swap, Heal Flask, Ink Burst, Player Hurt, and Kill-Cam final hit.
- **Acceptance Criteria**:
  - Switching between Sword, Spear, and Axe produces immediately recognizable, weighty audio and tactile differences.
  - Active reload and timed Parry audio + haptic cues are crisp and unmistakable even during busy fights.
- **Antigravity Command**:
  > `/godot-feature` Follow Task A.3 in `@AUDIO_SFX_OVERHAUL_PLAN.md`. Read `docs/SFX_MAP.md` and inspect `scenes/AxeWeapon.tscn`, `scripts/melee_weapon.gd`, and the weapon/shield scripts via MCP first. Wire all 5 Player Axe SFX + haptic cues with priority, then update all remaining weapon and player combat cues and verify in `scenes/dungeon_01.tscn`.

### Task A.4 — Enemy, Attack Telegraph & Ink Warlord Boss SFX + Haptics Pass
- **Targets**: `scripts/enemy_base.gd`, `scripts/shieldbearer_enemy.gd`, `scripts/ink_blotter_enemy.gd`, `scripts/archer_enemy.gd`, `scripts/gunner_enemy.gd`, `scripts/dual_axe_enemy.gd`, `scripts/spear_enemy.gd`, `scripts/boss_warlord.gd`
- **Requirements**:
  - Wire `enemy_telegraph_ping` on pre-attack wind-up so players can react to Parries by ear as well as sight.
  - Wire distinct SFX + targeted haptics for `ShieldbearerEnemy` frontal deflections, `InkBlotterEnemy` casts/puddles, ranged enemy shots (SFX only—no noisy haptics for distant shots), enemy hits/deaths, and **The Ink Warlord** (`boss_warlord.gd`) roars, phase transitions, and heavy slams (`45–55ms` impact pulses).
- **Acceptance Criteria**:
  - Multiple enemies attacking simultaneously respect `min_interval_ms` and never produce harsh audio stacking or chaotic vibration.
  - Boss phase shifts sound and feel dramatic.
- **Antigravity Command**:
  > `/godot-feature` Follow Task A.4 in `@AUDIO_SFX_OVERHAUL_PLAN.md`. Read `docs/SFX_MAP.md` and inspect `scripts/enemy_base.gd`, the enemy variants, and `scripts/boss_warlord.gd` via MCP first, then wire all enemy, telegraph, and Ink Warlord boss SFX + haptics through `AudioManager` and verify via MCP.

### Task A.5 — World Hazards, Props, Pickups & Notebook UI Foley + Tactile Feedback
- **Targets**: `scripts/explosive_barrel.gd`, `scripts/spike_trap.gd`, `scripts/breakable_prop.gd`, `scripts/treasure_chest.gd`, `scripts/currency_pickup.gd`, `scripts/health_pickup.gd`, `scripts/level_exit.gd`, `scripts/ui_theme.gd`, `scripts/shop_overlay.gd`, `scripts/perk_draft_overlay.gd`, `scripts/end_screen.gd`, `scripts/loading_screen.gd`, `scripts/hud_customizer_overlay.gd`
- **Requirements**:
  - Wire barrel detonations (distance-attenuated heavy haptic), spike triggers, prop shatters, chest opens, health pickups, and escalating-pitch coin/shard pickups (resets pitch after `0.6s` idle; heavily throttled micro-haptic disabled on Low).
  - Wire pause-safe UI foley + micro-haptics via `AudioManager.play_ui_sfx()`: pencil button taps (`ui_theme.gd`), Shop tab switches + buy/denied double-buzz (`shop_overlay.gd`), Perk card deals (`perk_draft_overlay.gd`), page-wipe turns (`loading_screen.gd`), HUD customizer grid-snap tick (`hud_customizer_overlay.gd`), and `end_screen.tscn` stat ticks + S/A/B/C rubber-stamp slam (`38ms` synced thud).
- **Acceptance Criteria**:
  - Every UI sound and micro-haptic fires cleanly even when `get_tree().paused == true`.
  - Rapidly vacuuming coins/shards sounds musical and never spams vibration.
- **Antigravity Command**:
  > `/godot-feature` Follow Task A.5 in `@AUDIO_SFX_OVERHAUL_PLAN.md`. Read `docs/SFX_MAP.md` and inspect the world hazard/pickup scripts and UI overlays via MCP first, then wire all world and pause-safe notebook UI foley + haptic cues via `AudioManager` and verify in-game.

### Task A.6 — Comfort & Touch Haptics Settings + Android `VIBRATE` Permission
- **Targets**: `scenes/pause_menu.tscn`, `scripts/pause_menu.gd`, `export_presets.cfg`, `autoload/save_manager.gd`
- **Requirements**:
  - Under **Comfort & Touch** in `scenes/pause_menu.tscn` / `scripts/pause_menu.gd`, add a **Haptic Feedback** toggle (`CheckButton`) and a **Haptic Intensity** selector (`Low` / `Medium` / `High`) styled via `ui_theme.gd` with `>= 56px` Android touch targets.
  - Play a short confirmation preview pulse when the player toggles Haptics on or changes intensity so they feel the difference immediately.
  - Inspect `export_presets.cfg` and ensure `permissions/vibrate=true` is enabled for the Android export preset.
- **Acceptance Criteria**:
  - Disabling Haptics immediately silences every `Input.vibrate_handheld()` call across combat and UI; intensity scales amplitudes cleanly and persists across restarts.
  - Android export preset includes the `VIBRATE` permission.
- **Antigravity Command**:
  > `/godot-feature` Follow Task A.6 in `@AUDIO_SFX_OVERHAUL_PLAN.md`. Inspect `scenes/pause_menu.tscn`, `scripts/pause_menu.gd`, and `export_presets.cfg` via MCP first, then add the Haptic Feedback toggle + Low/Medium/High intensity control under Comfort & Touch (with live preview pulse and `SaveManager` persistence) and verify `permissions/vibrate=true` in `export_presets.cfg`.

### Task A.7 — Mix Balance, Haptic Feel & Android Device Stress Test
- **Targets**: `autoload/audiomanager.gd`, `scenes/dungeon_endless.tscn`, `scenes/pause_menu.tscn`
- **Requirements**:
  - Stress-test a heavy Endless Mode wave (SMG fire + Axe cleaves + chained explosive barrels + multiple enemies) and tune `volume_db` offsets and haptic cooldowns so Player Axe, Parry clang, Active Reload, and Boss cues cut clearly through the mix without audio clipping or hand fatigue.
  - Verify `pause_menu.tscn` Music, SFX, and Haptics controls scale/mute cleanly and persist via `SaveManager`.
- **Acceptance Criteria**:
  - Zero missing-stream errors, zero audio clipping/crackling on phone speakers, and crisp, non-fatiguing haptic feel on an Android device.
- **Antigravity Command**:
  > `/godot-debug` Follow Task A.7 in `@AUDIO_SFX_OVERHAUL_PLAN.md`. Stress-test `scenes/dungeon_endless.tscn` and `scenes/pause_menu.tscn` via MCP, verify every registered SFX stream and haptic pattern runs with zero missing paths, clipping, or desktop warnings, and balance any overpowering entries in `AudioManager`.

## Exit Checklist
- [ ] `docs/SFX_MAP.md` maps every event key to verified audio files from your new `assets/` SFX library.
- [ ] Player Axe has a distinct, weighty 5-cue audio + haptic profile (`windup`, `swing`, `hit`, `cleave_heavy`, `guard_break`).
- [ ] All weapons, enemy telegraphs, Ink Warlord phases, hazards, pickups, and pause-safe UI interactions route through pooled, rate-limited `AudioManager` calls with synced Android haptics.
- [ ] **Pause Menu -> Comfort & Touch** exposes Haptic Feedback On/Off + Low/Medium/High intensity persisted in `SaveManager`, and `export_presets.cfg` has `permissions/vibrate=true`.