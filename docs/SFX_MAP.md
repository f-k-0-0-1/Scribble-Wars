# Scribble Wars — Verified SFX & Haptics Map

Every path below is verified on disk under `res://audio/`. Multi-variant sounds use `-1.ogg` through `-4.ogg` in `audio/sfx_library/` so `AudioManager` can rotate variants with pitch jitter (`0.93–1.07`) and anti-clipping cooldowns.

---

## 1. Player Axe (5 Distinct Cues)

| Event Key | Verified Stream(s) | Bus | Cooldown | Pitch Range | Haptic |
|---|---|---|---|---|---|
| `axe_windup` | `res://audio/sfx_library/world/swing-1.ogg` .. `-4.ogg` | `SFX` | 80 ms | 0.86 – 0.94 | — |
| `axe_swing` | `res://audio/spin_woosh_sfx.ogg`, `res://audio/sfx_library/world/whoosh-1.ogg` .. `-4.ogg` | `SFX` | 70 ms | 0.90 – 1.00 | Light (15 ms) |
| `axe_hit` | `res://audio/sfx_library/hit/hit-heavy-1.ogg` .. `-4.ogg` | `SFX` | 45 ms | 0.92 – 1.04 | Medium (32 ms) |
| `axe_cleave_heavy` | `res://audio/sfx_library/farm/axe-chop-1.ogg` .. `-4.ogg` | `SFX` | 120 ms | 0.88 – 0.98 | Heavy (55 ms) |
| `axe_guard_break` | `res://audio/sfx_library/world/rock-crumble-1.ogg` .. `-4.ogg` | `SFX` | 120 ms | 0.94 – 1.04 | Pattern `[45, 35, 70]` ms |

---

## 2. Player Weapons, Defense & Movement

| Event Key | Verified Stream(s) | Bus | Cooldown | Pitch Range | Haptic |
|---|---|---|---|---|---|
| `sword_slash` | `res://audio/swod_slash_sfx.ogg`, `res://audio/sfx_library/world/swing-1.ogg` .. `-4.ogg` | `SFX` | 50 ms | 0.95 – 1.08 | Light (12 ms on hit) |
| `sword_hit` | `res://audio/sfx_library/hit/sword-hit-1.ogg` .. `-4.ogg` | `SFX` | 40 ms | 0.94 – 1.06 | Light (20 ms) |
| `spear_thrust` | `res://audio/spear_thrust_sfx.ogg` | `SFX` | 55 ms | 0.94 – 1.06 | — |
| `spear_hit` | `res://audio/sfx_library/hit/stab-1.ogg` .. `-4.ogg` | `SFX` | 40 ms | 0.95 – 1.06 | Light (22 ms) |
| `bow_draw` | `res://audio/sfx_library/powerup/charge-up-1.ogg` .. `-4.ogg` | `SFX` | 120 ms | 0.96 – 1.04 | — |
| `bow_release` | `res://audio/sfx_library/shoot/bow-twang-1.ogg` .. `-4.ogg`, `res://audio/arrow_swoosh_sfx.ogg` | `SFX` | 50 ms | 0.95 – 1.06 | Light (18 ms) |
| `bow_power_shot` | `res://audio/sfx_library/shoot/bow-twang-1.ogg` .. `-4.ogg` | `SFX` | 80 ms | 0.85 – 0.92 | Medium (35 ms) |
| `bow_hit` | `res://audio/sfx_library/hit/arrow-hit-1.ogg` .. `-4.ogg` | `SFX` | 40 ms | 0.94 – 1.06 | Light (18 ms) |
| `pistol_shot` | `res://audio/sfx_library/shoot/gunshot-1.ogg` .. `-4.ogg`, `res://audio/gun-shot-sfx.ogg` | `SFX` | 45 ms | 0.95 – 1.06 | Light (20 ms) |
| `smg_shot` | `res://audio/sfx_library/shoot/machine-gun-1.ogg` .. `-4.ogg` | `SFX` | 35 ms | 0.96 – 1.08 | Micro (10 ms) |
| `weapon_reload` | `res://audio/sfx_library/shoot/reload-1.ogg` .. `-4.ogg` | `SFX` | 120 ms | 0.96 – 1.04 | Light (16 ms) |
| `active_reload_perfect` | `res://audio/sfx_library/alert/ding-correct-1.ogg` .. `-4.ogg` | `SFX` | 120 ms | 1.02 – 1.08 | Pattern `[18, 25, 30]` ms |
| `dry_fire` | `res://audio/sfx_library/shoot/dry-fire-1.ogg` .. `-4.ogg` | `SFX` | 100 ms | 0.96 – 1.04 | — |
| `weapon_swap` | `res://audio/sfx_library/hit/sword-draw-1.ogg` .. `-4.ogg` | `SFX` | 80 ms | 0.95 – 1.06 | Micro (12 ms) |
| `shield_raise` | `res://audio/sfx_library/powerup/shield-on-1.ogg` .. `-4.ogg` | `SFX` | 90 ms | 0.95 – 1.05 | — |
| `shield_block` | `res://audio/shield_impact_sfx.ogg`, `res://audio/sfx_library/hit/block-1.ogg` .. `-4.ogg` | `SFX` | 45 ms | 0.94 – 1.05 | Medium (30 ms) |
| `parry_perfect` | `res://audio/sfx_library/hit/sword-clash-1.ogg` .. `-4.ogg` | `SFX` | 80 ms | 1.00 – 1.08 | Pattern `[25, 30, 50]` ms |
| `dash_whoosh` | `res://audio/sfx_library/world/dash-1.ogg` .. `-4.ogg` | `SFX` | 90 ms | 0.95 – 1.06 | Micro (14 ms) |
| `heal_flask` | `res://audio/sfx_library/pickup/potion-drink-1.ogg` .. `-4.ogg` | `SFX` | 150 ms | 0.96 – 1.05 | Pattern `[20, 40, 25]` ms |
| `ink_burst` | `res://audio/sfx_library/explosion/shockwave-1.ogg` .. `-4.ogg` | `SFX` | 180 ms | 0.94 – 1.02 | Heavy (60 ms) |
| `player_hurt` | `res://audio/sfx_library/hit/hurt-1.ogg` .. `-4.ogg` | `SFX` | 120 ms | 0.92 – 1.02 | Heavy (55 ms) |
| `player_low_hp` | `res://audio/sfx_library/alert/heartbeat-1.ogg` .. `-4.ogg` | `SFX` | 650 ms | 0.95 – 1.02 | — |
| `footstep_paper` | `res://audio/sfx_step_grass_l.ogg`, `res://audio/sfx_step_grass_r.ogg` | `SFX` | 140 ms | 0.92 – 1.08 | — |
| `kill_cam_boom` | `res://audio/sfx_library/explosion/implosion-1.ogg` .. `-4.ogg` | `SFX` | 200 ms | 0.90 – 1.00 | Pattern `[40, 30, 65]` ms |

---

## 3. Enemies, Elites & Boss Warlord

| Event Key | Verified Stream(s) | Bus | Cooldown | Pitch Range | Haptic |
|---|---|---|---|---|---|
| `enemy_telegraph_ping` | `res://audio/sfx_library/alert/warning-1.ogg` .. `-4.ogg` | `SFX` | 110 ms | 0.96 – 1.06 | — |
| `enemy_hit_flesh` | `res://audio/sfx_library/hit/enemy-hit-1.ogg` .. `-4.ogg` | `SFX` | 35 ms | 0.92 – 1.08 | Light (18 ms) |
| `enemy_hit_crit` | `res://audio/sfx_library/hit/crit-1.ogg` .. `-4.ogg` | `SFX` | 45 ms | 0.96 – 1.08 | Medium (32 ms) |
| `enemy_hit_armor` | `res://audio/sfx_library/world/metal-clang-1.ogg` .. `-4.ogg` | `SFX` | 40 ms | 0.92 – 1.05 | Light (22 ms) |
| `enemy_die` | `res://audio/sfx_library/hit/enemy-die-1.ogg` .. `-4.ogg` | `SFX` | 45 ms | 0.90 – 1.08 | Light (24 ms) |
| `shieldbearer_deflect` | `res://audio/sfx_library/world/metal-clang-1.ogg` .. `-4.ogg` | `SFX` | 60 ms | 1.02 – 1.12 | Light (22 ms) |
| `ink_blotter_cast` | `res://audio/sfx_library/magic/curse-1.ogg` .. `-4.ogg` | `SFX` | 120 ms | 0.92 – 1.04 | — |
| `ink_puddle_squish` | `res://audio/sfx_library/creature/slime-blob-1.ogg` .. `-4.ogg` | `SFX` | 160 ms | 0.92 – 1.06 | — |
| `mimic_ambush` | `res://audio/sfx_library/horror/horror-sting-1.ogg` .. `-4.ogg` | `SFX` | 180 ms | 0.95 – 1.05 | Heavy (50 ms) |
| `boss_intro_roar` | `res://audio/sfx_library/jingle/boss-intro-1.ogg` .. `-4.ogg` | `SFX` | 400 ms | 0.96 – 1.02 | Pattern `[50, 40, 80]` ms |
| `boss_phase_shift` | `res://audio/sfx_library/creature/roar-1.ogg` .. `-4.ogg` | `SFX` | 300 ms | 0.88 – 0.96 | Pattern `[60, 40, 85]` ms |
| `boss_slam` | `res://audio/sfx_library/explosion/explosion-big-1.ogg` .. `-4.ogg` | `SFX` | 180 ms | 0.90 – 0.98 | Heavy (75 ms) |
| `boss_summon` | `res://audio/sfx_library/magic/summon-1.ogg` .. `-4.ogg` | `SFX` | 200 ms | 0.94 – 1.04 | Medium (35 ms) |

---

## 4. World Props, Hazards, Pickups & Progression

| Event Key | Verified Stream(s) | Bus | Cooldown | Pitch Range | Haptic |
|---|---|---|---|---|---|
| `barrel_fuse` | `res://audio/sfx_library/explosion/bomb-fuse-1.ogg` .. `-4.ogg` | `SFX` | 140 ms | 0.95 – 1.05 | — |
| `barrel_explode` | `res://audio/sfx_library/explosion/explosion-1.ogg` .. `-4.ogg` | `SFX` | 90 ms | 0.90 – 1.04 | Heavy (65 ms) |
| `spike_arm` | `res://audio/sfx_library/mechanic/ratchet-1.ogg` .. `-4.ogg` | `SFX` | 90 ms | 0.96 – 1.06 | — |
| `spike_snap` | `res://audio/sfx_library/hit/stab-1.ogg` .. `-4.ogg` | `SFX` | 80 ms | 0.86 – 0.96 | Medium (28 ms) |
| `crate_break` | `res://audio/sfx_library/world/crate-break-1.ogg` .. `-4.ogg` | `SFX` | 60 ms | 0.92 – 1.08 | Light (20 ms) |
| `pot_break` | `res://audio/sfx_library/world/pot-break-1.ogg` .. `-4.ogg` | `SFX` | 60 ms | 0.92 – 1.08 | Light (18 ms) |
| `chest_open` | `res://audio/sfx_library/mechanic/chest-open-1.ogg` .. `-4.ogg` | `SFX` | 150 ms | 0.96 – 1.04 | Medium (30 ms) |
| `currency_pickup` | `res://audio/sfx_library/pickup/coin-1.ogg` .. `-4.ogg` | `SFX` | 35 ms | 0.98 – 1.25 (streak ramp) | Micro (10 ms) |
| `shard_pickup` | `res://audio/sfx_library/pickup/gem-1.ogg` .. `-4.ogg` | `SFX` | 45 ms | 0.96 – 1.12 | Micro (14 ms) |
| `health_pickup` | `res://audio/sfx_library/pickup/heart-1.ogg` .. `-4.ogg` | `SFX` | 80 ms | 0.96 – 1.06 | Light (20 ms) |
| `portal_unlock` | `res://audio/sfx_library/magic/portal-1.ogg` .. `-4.ogg` | `SFX` | 200 ms | 0.96 – 1.04 | Pattern `[25, 30, 45]` ms |
| `wave_clear` | `res://audio/sfx_library/jingle/checkpoint-1.ogg` .. `-4.ogg` | `SFX` | 300 ms | 0.98 – 1.02 | Light (24 ms) |
| `level_clear` | `res://audio/sfx_library/jingle/level-complete-1.ogg` .. `-4.ogg` | `SFX` | 400 ms | 0.98 – 1.02 | Pattern `[30, 35, 50]` ms |
| `victory_fanfare` | `res://audio/sfx_library/jingle/victory-1.ogg` .. `-4.ogg` | `SFX` | 400 ms | 1.00 – 1.00 | Pattern `[35, 35, 65]` ms |
| `gameover_stinger` | `res://audio/sfx_library/jingle/game-over-1.ogg` .. `-4.ogg` | `SFX` | 400 ms | 1.00 – 1.00 | Heavy (60 ms) |

---

## 5. Notebook UI & Menus (Pause-Safe `PROCESS_MODE_ALWAYS`)

| Event Key | Verified Stream(s) | Bus | Cooldown | Pitch Range | Haptic |
|---|---|---|---|---|---|
| `ui_click` | `res://audio/sfx_library/ui/tap-1.ogg` .. `-4.ogg`, `res://audio/button_click.ogg` | `SFX` | 35 ms | 0.96 – 1.06 | Micro (10 ms) |
| `ui_hover` | `res://audio/sfx_library/ui/hover-1.ogg` .. `-4.ogg` | `SFX` | 45 ms | 0.96 – 1.06 | — |
| `ui_page_turn` | `res://audio/sfx_library/ui/page-turn-1.ogg` .. `-4.ogg` | `SFX` | 70 ms | 0.95 – 1.05 | Micro (10 ms) |
| `ui_toggle_on` | `res://audio/sfx_library/ui/toggle-on-1.ogg` .. `-4.ogg` | `SFX` | 50 ms | 0.98 – 1.04 | Micro (10 ms) |
| `ui_toggle_off` | `res://audio/sfx_library/ui/toggle-off-1.ogg` .. `-4.ogg` | `SFX` | 50 ms | 0.96 – 1.02 | Micro (10 ms) |
| `ui_purchase` | `res://audio/sfx_library/pickup/ka-ching-1.ogg` .. `-4.ogg` | `SFX` | 80 ms | 0.98 – 1.06 | Pattern `[15, 25, 30]` ms |
| `ui_equip` | `res://audio/sfx_library/pickup/equip-1.ogg` .. `-4.ogg` | `SFX` | 70 ms | 0.96 – 1.04 | Micro (14 ms) |
| `ui_error` | `res://audio/sfx_library/ui/deny-1.ogg` .. `-4.ogg` | `SFX` | 90 ms | 0.96 – 1.04 | Pattern `[30, 30, 30]` ms |
| `ui_card_deal` | `res://audio/sfx_library/card/card-deal-1.ogg` .. `-4.ogg` | `SFX` | 50 ms | 0.95 – 1.06 | Micro (10 ms) |
| `ui_card_flip` | `res://audio/sfx_library/card/card-flip-1.ogg` .. `-4.ogg` | `SFX` | 60 ms | 0.96 – 1.05 | Micro (12 ms) |
| `ui_close` | `res://audio/sfx_library/ui/menu-close-1.ogg` .. `-4.ogg` | `SFX` | 70 ms | 0.96 – 1.04 | — |
