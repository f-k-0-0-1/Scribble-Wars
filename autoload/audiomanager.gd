
extends Node

# Audio file paths.
const MUSIC_PATH: String = "res://audio/old city theme.ogg"
const WALK_LEFT_PATH: String = "res://audio/sfx_step_grass_l.ogg"
const WALK_RIGHT_PATH: String = "res://audio/sfx_step_grass_r.ogg"
const SWORD_SLASH_PATH: String = "res://audio/swod_slash_sfx.ogg"
const SPEAR_THRUST_PATH: String = "res://audio/spear_thrust_sfx.ogg"
const AXE_SPIN_PATH: String = "res://audio/spin_woosh_sfx.ogg"
const ARROW_SWOOSH_PATH: String = "res://audio/arrow_swoosh_sfx.ogg"
const GUN_SHOT_PATH: String = "res://audio/gun-shot-sfx.ogg"
const SHIELD_SLIDE_PATH: String = "res://audio/slide_sfx.ogg"
const SHIELD_IMPACT_PATH: String = "res://audio/shield_impact_sfx.ogg"
const BUTTON_CLICK_PATH: String = "res://audio/button_click.ogg"

# Audio levels.
const MUSIC_VOLUME_DB: float = -10.0
const FOOTSTEPS_VOLUME_DB: float = -18.0
const SWORD_SLASH_VOLUME_DB: float = -5.0
const SHIELD_SLIDE_VOLUME_DB: float = -2.0
const SHIELD_IMPACT_VOLUME_DB: float = -15.0
const BUTTON_CLICK_VOLUME_DB: float = -5.0

# Footstep timing.
const FOOTSTEP_INTERVAL: float = 0.38

var music_player: AudioStreamPlayer
var walk_left: AudioStreamPlayer
var walk_right: AudioStreamPlayer
var sword_slash_player: AudioStreamPlayer
var spear_thrust_player: AudioStreamPlayer
var axe_spin_player: AudioStreamPlayer
var arrow_swoosh_player: AudioStreamPlayer
var gun_shot_player: AudioStreamPlayer
var shield_slide_player: AudioStreamPlayer
var shield_impact_player: AudioStreamPlayer
var button_click_player: AudioStreamPlayer
var enemy_hit_player: AudioStreamPlayer
var enemy_death_player: AudioStreamPlayer
var parry_chime_player: AudioStreamPlayer
var trap_snap_player: AudioStreamPlayer
var trap_tick_player: AudioStreamPlayer
var crate_break_player: AudioStreamPlayer
var heal_chime_player: AudioStreamPlayer
var wave_clear_player: AudioStreamPlayer
var player_hurt_player: AudioStreamPlayer
var dash_whoosh_player: AudioStreamPlayer
var combat_drums_player: AudioStreamPlayer
var boss_stem_player: AudioStreamPlayer
var _sfx_last_msec: Dictionary = {}


func _can_play_sfx(key: String, min_gap_msec: int = 36) -> bool:
	var now := Time.get_ticks_msec()
	var prev := int(_sfx_last_msec.get(key, 0))
	if now - prev < min_gap_msec:
		return false
	_sfx_last_msec[key] = now
	return true
var heartbeat_player: AudioStreamPlayer
var flesh_impact_player: AudioStreamPlayer
var armor_clang_player: AudioStreamPlayer
var wood_impact_player: AudioStreamPlayer
var stone_ricochet_player: AudioStreamPlayer
var explosion_boom_player: AudioStreamPlayer

var _sfx_volume_linear: float = 0.8
var _music_volume_linear: float = 0.35
var _music_bus_name: String = "Master"
var _muffle_filter: AudioEffectLowPassFilter = null
var _stem_combat_blend: float = 0.0
var _stem_boss_blend: float = 0.0
var _stem_heartbeat_blend: float = 0.0
var _explicit_intensity: String = ""
var _current_intensity: String = "explore"
var _audio_sample_accum: float = 0.0
var _target_combat_cached: float = 0.0
var _target_boss_cached: float = 0.0
var _target_hb_cached: float = 0.0
var _last_mix_sig: Vector4 = Vector4(-1.0, -1.0, -1.0, -1.0)
var _stream_cache: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _ui_pool: Array[AudioStreamPlayer] = []
var _sfx_pool_idx: int = 0
var _ui_pool_idx: int = 0
var _last_haptic_msec: int = 0
var _haptic_pattern_token: int = 0

const SFX_REGISTRY: Dictionary = {
	# Player Axe (5 distinct cues)
	"axe_windup": {"paths": ["res://audio/sfx_library/world/swing-1.ogg", "res://audio/sfx_library/world/swing-2.ogg", "res://audio/sfx_library/world/swing-3.ogg", "res://audio/sfx_library/world/swing-4.ogg"], "db": -3.0, "p_min": 0.86, "p_max": 0.94, "gap": 80},
	"axe_swing": {"paths": ["res://audio/spin_woosh_sfx.ogg", "res://audio/sfx_library/world/whoosh-1.ogg", "res://audio/sfx_library/world/whoosh-2.ogg"], "db": -2.0, "p_min": 0.90, "p_max": 1.00, "gap": 70},
	"axe_hit": {"paths": ["res://audio/sfx_library/hit/hit-heavy-1.ogg", "res://audio/sfx_library/hit/hit-heavy-2.ogg", "res://audio/sfx_library/hit/hit-heavy-3.ogg", "res://audio/sfx_library/hit/hit-heavy-4.ogg"], "db": -1.0, "p_min": 0.92, "p_max": 1.04, "gap": 45},
	"axe_cleave_heavy": {"paths": ["res://audio/sfx_library/farm/axe-chop-1.ogg", "res://audio/sfx_library/farm/axe-chop-2.ogg", "res://audio/sfx_library/farm/axe-chop-3.ogg", "res://audio/sfx_library/farm/axe-chop-4.ogg"], "db": -1.0, "p_min": 0.88, "p_max": 0.98, "gap": 120},
	"axe_guard_break": {"paths": ["res://audio/sfx_library/world/rock-crumble-1.ogg", "res://audio/sfx_library/world/rock-crumble-2.ogg", "res://audio/sfx_library/world/rock-crumble-3.ogg", "res://audio/sfx_library/world/rock-crumble-4.ogg"], "db": -1.0, "p_min": 0.94, "p_max": 1.04, "gap": 120},
	# Player Weapons, Defense & Movement
	"sword_slash": {"paths": ["res://audio/swod_slash_sfx.ogg", "res://audio/sfx_library/world/swing-1.ogg", "res://audio/sfx_library/world/swing-2.ogg"], "db": -3.0, "p_min": 0.95, "p_max": 1.08, "gap": 50},
	"sword_hit": {"paths": ["res://audio/sfx_library/hit/sword-hit-1.ogg", "res://audio/sfx_library/hit/sword-hit-2.ogg", "res://audio/sfx_library/hit/sword-hit-3.ogg", "res://audio/sfx_library/hit/sword-hit-4.ogg"], "db": -2.0, "p_min": 0.94, "p_max": 1.06, "gap": 40},
	"spear_thrust": {"paths": ["res://audio/spear_thrust_sfx.ogg"], "db": -3.0, "p_min": 0.94, "p_max": 1.06, "gap": 55},
	"spear_hit": {"paths": ["res://audio/sfx_library/hit/stab-1.ogg", "res://audio/sfx_library/hit/stab-2.ogg", "res://audio/sfx_library/hit/stab-3.ogg", "res://audio/sfx_library/hit/stab-4.ogg"], "db": -2.0, "p_min": 0.95, "p_max": 1.06, "gap": 40},
	"bow_draw": {"paths": ["res://audio/sfx_library/powerup/charge-up-1.ogg", "res://audio/sfx_library/powerup/charge-up-2.ogg"], "db": -8.0, "p_min": 0.96, "p_max": 1.04, "gap": 120},
	"bow_release": {"paths": ["res://audio/sfx_library/shoot/bow-twang-1.ogg", "res://audio/sfx_library/shoot/bow-twang-2.ogg", "res://audio/sfx_library/shoot/bow-twang-3.ogg", "res://audio/sfx_library/shoot/bow-twang-4.ogg"], "db": -2.0, "p_min": 0.95, "p_max": 1.06, "gap": 50},
	"bow_power_shot": {"paths": ["res://audio/sfx_library/shoot/bow-twang-1.ogg", "res://audio/sfx_library/shoot/bow-twang-2.ogg"], "db": 0.0, "p_min": 0.85, "p_max": 0.92, "gap": 80},
	"bow_hit": {"paths": ["res://audio/sfx_library/hit/arrow-hit-1.ogg", "res://audio/sfx_library/hit/arrow-hit-2.ogg", "res://audio/sfx_library/hit/arrow-hit-3.ogg", "res://audio/sfx_library/hit/arrow-hit-4.ogg"], "db": -2.0, "p_min": 0.94, "p_max": 1.06, "gap": 40},
	"pistol_shot": {"paths": ["res://audio/sfx_library/shoot/gunshot-1.ogg", "res://audio/sfx_library/shoot/gunshot-2.ogg", "res://audio/sfx_library/shoot/gunshot-3.ogg", "res://audio/sfx_library/shoot/gunshot-4.ogg"], "db": -4.0, "p_min": 0.95, "p_max": 1.06, "gap": 45},
	"smg_shot": {"paths": ["res://audio/sfx_library/shoot/machine-gun-1.ogg", "res://audio/sfx_library/shoot/machine-gun-2.ogg", "res://audio/sfx_library/shoot/machine-gun-3.ogg", "res://audio/sfx_library/shoot/machine-gun-4.ogg"], "db": -5.0, "p_min": 0.96, "p_max": 1.08, "gap": 35},
	"weapon_reload": {"paths": ["res://audio/sfx_library/shoot/reload-1.ogg", "res://audio/sfx_library/shoot/reload-2.ogg", "res://audio/sfx_library/shoot/reload-3.ogg", "res://audio/sfx_library/shoot/reload-4.ogg"], "db": -3.0, "p_min": 0.96, "p_max": 1.04, "gap": 120},
	"active_reload_perfect": {"paths": ["res://audio/sfx_library/alert/ding-correct-1.ogg", "res://audio/sfx_library/alert/ding-correct-2.ogg"], "db": -2.0, "p_min": 1.02, "p_max": 1.08, "gap": 120},
	"dry_fire": {"paths": ["res://audio/sfx_library/shoot/dry-fire-1.ogg", "res://audio/sfx_library/shoot/dry-fire-2.ogg", "res://audio/sfx_library/shoot/dry-fire-3.ogg"], "db": -4.0, "p_min": 0.96, "p_max": 1.04, "gap": 100},
	"weapon_swap": {"paths": ["res://audio/sfx_library/hit/sword-draw-1.ogg", "res://audio/sfx_library/hit/sword-draw-2.ogg", "res://audio/sfx_library/hit/sword-draw-3.ogg"], "db": -4.0, "p_min": 0.95, "p_max": 1.06, "gap": 80},
	"shield_raise": {"paths": ["res://audio/sfx_library/powerup/shield-on-1.ogg", "res://audio/sfx_library/powerup/shield-on-2.ogg"], "db": -5.0, "p_min": 0.95, "p_max": 1.05, "gap": 90},
	"shield_block": {"paths": ["res://audio/sfx_library/hit/block-1.ogg", "res://audio/sfx_library/hit/block-2.ogg", "res://audio/sfx_library/hit/block-3.ogg", "res://audio/sfx_library/hit/block-4.ogg"], "db": -2.0, "p_min": 0.94, "p_max": 1.05, "gap": 45},
	"parry_perfect": {"paths": ["res://audio/sfx_library/hit/sword-clash-1.ogg", "res://audio/sfx_library/hit/sword-clash-2.ogg", "res://audio/sfx_library/hit/sword-clash-3.ogg", "res://audio/sfx_library/hit/sword-clash-4.ogg"], "db": -1.0, "p_min": 1.00, "p_max": 1.08, "gap": 80},
	"dash_whoosh": {"paths": ["res://audio/sfx_library/world/dash-1.ogg", "res://audio/sfx_library/world/dash-2.ogg", "res://audio/sfx_library/world/dash-3.ogg", "res://audio/sfx_library/world/dash-4.ogg"], "db": -4.0, "p_min": 0.95, "p_max": 1.06, "gap": 90},
	"heal_flask": {"paths": ["res://audio/sfx_library/pickup/potion-drink-1.ogg", "res://audio/sfx_library/pickup/potion-drink-2.ogg", "res://audio/sfx_library/pickup/potion-drink-3.ogg"], "db": -2.0, "p_min": 0.96, "p_max": 1.05, "gap": 150},
	"ink_burst": {"paths": ["res://audio/sfx_library/explosion/shockwave-1.ogg", "res://audio/sfx_library/explosion/shockwave-2.ogg", "res://audio/sfx_library/explosion/shockwave-3.ogg"], "db": 0.0, "p_min": 0.94, "p_max": 1.02, "gap": 180},
	"player_hurt": {"paths": ["res://audio/sfx_library/hit/hurt-1.ogg", "res://audio/sfx_library/hit/hurt-2.ogg", "res://audio/sfx_library/hit/hurt-3.ogg", "res://audio/sfx_library/hit/hurt-4.ogg"], "db": -1.0, "p_min": 0.92, "p_max": 1.02, "gap": 120},
	"kill_cam_boom": {"paths": ["res://audio/sfx_library/explosion/implosion-1.ogg", "res://audio/sfx_library/explosion/implosion-2.ogg"], "db": -2.0, "p_min": 0.90, "p_max": 1.00, "gap": 200},
	# Enemies & Boss
	"enemy_telegraph_ping": {"paths": ["res://audio/sfx_library/alert/warning-1.ogg", "res://audio/sfx_library/alert/warning-2.ogg"], "db": -6.0, "p_min": 0.96, "p_max": 1.06, "gap": 110},
	"enemy_hit_flesh": {"paths": ["res://audio/sfx_library/hit/enemy-hit-1.ogg", "res://audio/sfx_library/hit/enemy-hit-2.ogg", "res://audio/sfx_library/hit/enemy-hit-3.ogg", "res://audio/sfx_library/hit/enemy-hit-4.ogg"], "db": -3.0, "p_min": 0.92, "p_max": 1.08, "gap": 35},
	"enemy_hit_crit": {"paths": ["res://audio/sfx_library/hit/crit-1.ogg", "res://audio/sfx_library/hit/crit-2.ogg", "res://audio/sfx_library/hit/crit-3.ogg"], "db": -1.0, "p_min": 0.96, "p_max": 1.08, "gap": 45},
	"enemy_hit_armor": {"paths": ["res://audio/sfx_library/world/metal-clang-1.ogg", "res://audio/sfx_library/world/metal-clang-2.ogg", "res://audio/sfx_library/world/metal-clang-3.ogg", "res://audio/sfx_library/world/metal-clang-4.ogg"], "db": -3.0, "p_min": 0.92, "p_max": 1.05, "gap": 40},
	"enemy_die": {"paths": ["res://audio/sfx_library/hit/enemy-die-1.ogg", "res://audio/sfx_library/hit/enemy-die-2.ogg", "res://audio/sfx_library/hit/enemy-die-3.ogg", "res://audio/sfx_library/hit/enemy-die-4.ogg"], "db": -2.0, "p_min": 0.90, "p_max": 1.08, "gap": 45},
	"shieldbearer_deflect": {"paths": ["res://audio/sfx_library/world/metal-clang-1.ogg", "res://audio/sfx_library/world/metal-clang-2.ogg", "res://audio/sfx_library/world/metal-clang-3.ogg"], "db": -2.0, "p_min": 1.02, "p_max": 1.12, "gap": 60},
	"ink_blotter_cast": {"paths": ["res://audio/sfx_library/magic/curse-1.ogg", "res://audio/sfx_library/magic/curse-2.ogg", "res://audio/sfx_library/magic/curse-3.ogg"], "db": -3.0, "p_min": 0.92, "p_max": 1.04, "gap": 120},
	"ink_puddle_squish": {"paths": ["res://audio/sfx_library/creature/slime-blob-1.ogg", "res://audio/sfx_library/creature/slime-blob-2.ogg", "res://audio/sfx_library/creature/slime-blob-3.ogg"], "db": -5.0, "p_min": 0.92, "p_max": 1.06, "gap": 160},
	"mimic_ambush": {"paths": ["res://audio/sfx_library/horror/horror-sting-1.ogg", "res://audio/sfx_library/horror/horror-sting-2.ogg"], "db": -1.0, "p_min": 0.95, "p_max": 1.05, "gap": 180},
	"boss_intro_roar": {"paths": ["res://audio/sfx_library/jingle/boss-intro-1.ogg", "res://audio/sfx_library/jingle/boss-intro-2.ogg"], "db": 0.0, "p_min": 0.96, "p_max": 1.02, "gap": 400},
	"boss_phase_shift": {"paths": ["res://audio/sfx_library/creature/roar-1.ogg", "res://audio/sfx_library/creature/roar-2.ogg", "res://audio/sfx_library/creature/roar-3.ogg"], "db": 0.0, "p_min": 0.88, "p_max": 0.96, "gap": 300},
	"boss_slam": {"paths": ["res://audio/sfx_library/explosion/explosion-big-1.ogg", "res://audio/sfx_library/explosion/explosion-big-2.ogg"], "db": 0.0, "p_min": 0.90, "p_max": 0.98, "gap": 180},
	"boss_summon": {"paths": ["res://audio/sfx_library/magic/summon-1.ogg", "res://audio/sfx_library/magic/summon-2.ogg"], "db": -2.0, "p_min": 0.94, "p_max": 1.04, "gap": 200},
	# World Props, Hazards & Pickups
	"barrel_fuse": {"paths": ["res://audio/sfx_library/explosion/bomb-fuse-1.ogg", "res://audio/sfx_library/explosion/bomb-fuse-2.ogg"], "db": -4.0, "p_min": 0.95, "p_max": 1.05, "gap": 140},
	"barrel_explode": {"paths": ["res://audio/sfx_library/explosion/explosion-1.ogg", "res://audio/sfx_library/explosion/explosion-2.ogg", "res://audio/sfx_library/explosion/explosion-3.ogg", "res://audio/sfx_library/explosion/explosion-4.ogg"], "db": 0.0, "p_min": 0.90, "p_max": 1.04, "gap": 90},
	"spike_arm": {"paths": ["res://audio/sfx_library/mechanic/ratchet-1.ogg", "res://audio/sfx_library/mechanic/ratchet-2.ogg"], "db": -7.0, "p_min": 0.96, "p_max": 1.06, "gap": 90},
	"spike_snap": {"paths": ["res://audio/sfx_library/hit/stab-1.ogg", "res://audio/sfx_library/hit/stab-2.ogg"], "db": -3.0, "p_min": 0.86, "p_max": 0.96, "gap": 80},
	"crate_break": {"paths": ["res://audio/sfx_library/world/crate-break-1.ogg", "res://audio/sfx_library/world/crate-break-2.ogg", "res://audio/sfx_library/world/crate-break-3.ogg", "res://audio/sfx_library/world/crate-break-4.ogg"], "db": -2.0, "p_min": 0.92, "p_max": 1.08, "gap": 60},
	"pot_break": {"paths": ["res://audio/sfx_library/world/pot-break-1.ogg", "res://audio/sfx_library/world/pot-break-2.ogg", "res://audio/sfx_library/world/pot-break-3.ogg", "res://audio/sfx_library/world/pot-break-4.ogg"], "db": -2.0, "p_min": 0.92, "p_max": 1.08, "gap": 60},
	"chest_open": {"paths": ["res://audio/sfx_library/mechanic/chest-open-1.ogg", "res://audio/sfx_library/mechanic/chest-open-2.ogg", "res://audio/sfx_library/mechanic/chest-open-3.ogg"], "db": -2.0, "p_min": 0.96, "p_max": 1.04, "gap": 150},
	"currency_pickup": {"paths": ["res://audio/sfx_library/pickup/coin-1.ogg", "res://audio/sfx_library/pickup/coin-2.ogg", "res://audio/sfx_library/pickup/coin-3.ogg", "res://audio/sfx_library/pickup/coin-4.ogg"], "db": -3.0, "p_min": 0.98, "p_max": 1.06, "gap": 35},
	"shard_pickup": {"paths": ["res://audio/sfx_library/pickup/gem-1.ogg", "res://audio/sfx_library/pickup/gem-2.ogg", "res://audio/sfx_library/pickup/gem-3.ogg"], "db": -2.0, "p_min": 0.96, "p_max": 1.10, "gap": 45},
	"health_pickup": {"paths": ["res://audio/sfx_library/pickup/heart-1.ogg", "res://audio/sfx_library/pickup/heart-2.ogg", "res://audio/sfx_library/pickup/heart-3.ogg"], "db": -2.0, "p_min": 0.96, "p_max": 1.06, "gap": 80},
	"portal_unlock": {"paths": ["res://audio/sfx_library/magic/portal-1.ogg", "res://audio/sfx_library/magic/portal-2.ogg"], "db": -2.0, "p_min": 0.96, "p_max": 1.04, "gap": 200},
	"wave_clear": {"paths": ["res://audio/sfx_library/jingle/checkpoint-1.ogg", "res://audio/sfx_library/jingle/checkpoint-2.ogg"], "db": -2.0, "p_min": 0.98, "p_max": 1.02, "gap": 300},
	"level_clear": {"paths": ["res://audio/sfx_library/jingle/level-complete-1.ogg", "res://audio/sfx_library/jingle/level-complete-2.ogg"], "db": -1.0, "p_min": 0.98, "p_max": 1.02, "gap": 400},
	"victory_fanfare": {"paths": ["res://audio/sfx_library/jingle/victory-1.ogg", "res://audio/sfx_library/jingle/victory-2.ogg"], "db": 0.0, "p_min": 1.00, "p_max": 1.00, "gap": 400},
	"gameover_stinger": {"paths": ["res://audio/sfx_library/jingle/game-over-1.ogg", "res://audio/sfx_library/jingle/game-over-2.ogg"], "db": 0.0, "p_min": 1.00, "p_max": 1.00, "gap": 400},
	# Notebook UI & Menus (Pause-Safe)
	"ui_click": {"paths": ["res://audio/sfx_library/ui/tap-1.ogg", "res://audio/sfx_library/ui/tap-2.ogg", "res://audio/sfx_library/ui/tap-3.ogg", "res://audio/sfx_library/ui/tap-4.ogg"], "db": -3.0, "p_min": 0.96, "p_max": 1.06, "gap": 35},
	"ui_hover": {"paths": ["res://audio/sfx_library/ui/hover-1.ogg", "res://audio/sfx_library/ui/hover-2.ogg"], "db": -9.0, "p_min": 0.96, "p_max": 1.06, "gap": 45},
	"ui_page_turn": {"paths": ["res://audio/sfx_library/ui/page-turn-1.ogg", "res://audio/sfx_library/ui/page-turn-2.ogg", "res://audio/sfx_library/ui/page-turn-3.ogg"], "db": -3.0, "p_min": 0.95, "p_max": 1.05, "gap": 70},
	"ui_toggle_on": {"paths": ["res://audio/sfx_library/ui/toggle-on-1.ogg", "res://audio/sfx_library/ui/toggle-on-2.ogg"], "db": -4.0, "p_min": 0.98, "p_max": 1.04, "gap": 50},
	"ui_toggle_off": {"paths": ["res://audio/sfx_library/ui/toggle-off-1.ogg", "res://audio/sfx_library/ui/toggle-off-2.ogg"], "db": -4.0, "p_min": 0.96, "p_max": 1.02, "gap": 50},
	"ui_purchase": {"paths": ["res://audio/sfx_library/pickup/ka-ching-1.ogg", "res://audio/sfx_library/pickup/ka-ching-2.ogg"], "db": -2.0, "p_min": 0.98, "p_max": 1.06, "gap": 80},
	"ui_equip": {"paths": ["res://audio/sfx_library/pickup/equip-1.ogg", "res://audio/sfx_library/pickup/equip-2.ogg"], "db": -3.0, "p_min": 0.96, "p_max": 1.04, "gap": 70},
	"ui_error": {"paths": ["res://audio/sfx_library/ui/deny-1.ogg", "res://audio/sfx_library/ui/deny-2.ogg"], "db": -3.0, "p_min": 0.96, "p_max": 1.04, "gap": 90},
	"ui_card_deal": {"paths": ["res://audio/sfx_library/card/card-deal-1.ogg", "res://audio/sfx_library/card/card-deal-2.ogg", "res://audio/sfx_library/card/card-deal-3.ogg"], "db": -3.0, "p_min": 0.95, "p_max": 1.06, "gap": 50},
	"ui_card_flip": {"paths": ["res://audio/sfx_library/card/card-flip-1.ogg", "res://audio/sfx_library/card/card-flip-2.ogg", "res://audio/sfx_library/card/card-flip-3.ogg"], "db": -3.0, "p_min": 0.96, "p_max": 1.05, "gap": 60},
	"ui_close": {"paths": ["res://audio/sfx_library/ui/menu-close-1.ogg", "res://audio/sfx_library/ui/menu-close-2.ogg"], "db": -4.0, "p_min": 0.96, "p_max": 1.04, "gap": 70},
}

var footstep_timer: float = 0.0
var left_foot_next: bool = true
var was_moving: bool = false


func _ready() -> void:
	music_player = _create_player("MusicPlayer", MUSIC_VOLUME_DB)
	walk_left = _create_player("WalkLeft", FOOTSTEPS_VOLUME_DB)
	walk_right = _create_player("WalkRight", FOOTSTEPS_VOLUME_DB)

	sword_slash_player = _create_player(
		"SwordSlash",
		SWORD_SLASH_VOLUME_DB
	)

	spear_thrust_player = _create_player(
		"SpearThrust",
		SWORD_SLASH_VOLUME_DB
	)

	axe_spin_player = _create_player(
		"AxeSpin",
		SWORD_SLASH_VOLUME_DB
	)

	arrow_swoosh_player = _create_player(
		"ArrowSwoosh",
		SWORD_SLASH_VOLUME_DB
	)

	gun_shot_player = _create_player(
		"GunShot",
		-8.0
	)

	shield_slide_player = _create_player(
		"ShieldSlide",
		SHIELD_SLIDE_VOLUME_DB
	)

	shield_impact_player = _create_player(
		"ShieldImpact",
		SHIELD_IMPACT_VOLUME_DB
	)

	button_click_player = _create_player(
		"ButtonClick",
		BUTTON_CLICK_VOLUME_DB
	)

	# Load audio files.
	music_player.stream = _load_audio(MUSIC_PATH)
	walk_left.stream = _load_audio(WALK_LEFT_PATH)
	walk_right.stream = _load_audio(WALK_RIGHT_PATH)
	sword_slash_player.stream = _load_audio(SWORD_SLASH_PATH)
	spear_thrust_player.stream = _load_audio(SPEAR_THRUST_PATH)
	axe_spin_player.stream = _load_audio(AXE_SPIN_PATH)
	arrow_swoosh_player.stream = _load_audio(ARROW_SWOOSH_PATH)
	gun_shot_player.stream = _load_audio(GUN_SHOT_PATH)
	shield_slide_player.stream = _load_audio(SHIELD_SLIDE_PATH)
	shield_impact_player.stream = _load_audio(SHIELD_IMPACT_PATH)
	button_click_player.stream = _load_audio(BUTTON_CLICK_PATH)

	_setup_music_bus()
	_init_procedural_sfx()
	_init_adaptive_music_stems()
	_init_sfx_pools()
	if button_click_player != null:
		button_click_player.process_mode = Node.PROCESS_MODE_ALWAYS

	var sm := get_node_or_null("/root/SaveManager")
	if sm != null:
		set_music_volume(float(sm.get("music_volume")))
		var saved_sfx := float(sm.get("sfx_volume"))
		set_footsteps_volume(saved_sfx)
		set_sword_slash_volume(saved_sfx)
		set_shield_slide_volume(saved_sfx)
		set_shield_impact_volume(saved_sfx)
		set_button_click_volume(saved_sfx)

	if music_player.stream:
		music_player.play()
	for stem in [combat_drums_player, boss_stem_player, heartbeat_player]:
		if stem != null and stem.stream != null and not stem.playing:
			stem.play()


func _setup_music_bus() -> void:
	var bus_idx := AudioServer.get_bus_index("Music")
	if bus_idx < 0:
		AudioServer.add_bus()
		bus_idx = AudioServer.get_bus_count() - 1
		AudioServer.set_bus_name(bus_idx, "Music")
	_music_bus_name = "Music"
	_muffle_filter = AudioEffectLowPassFilter.new()
	_muffle_filter.cutoff_hz = 19000.0
	_muffle_filter.resonance = 0.65
	AudioServer.add_bus_effect(bus_idx, _muffle_filter)
	if is_instance_valid(music_player):
		music_player.bus = _music_bus_name


func _init_procedural_sfx() -> void:
	enemy_hit_player = _create_player("EnemyHit", -7.0)
	enemy_hit_player.stream = _synth_hit_thud(195.0, 75.0, 0.095, 0.65)

	enemy_death_player = _create_player("EnemyDeath", -6.0)
	enemy_death_player.stream = _synth_hit_thud(280.0, 52.0, 0.20, 0.72)

	parry_chime_player = _create_player("ParryChime", -7.0)
	parry_chime_player.stream = _synth_chord([880.0, 1318.5, 1760.0], 0.26, 0.55)

	trap_snap_player = _create_player("TrapSnap", -8.0)
	trap_snap_player.stream = _synth_hit_thud(520.0, 130.0, 0.11, 0.75)

	trap_tick_player = _create_player("TrapTick", -14.0)
	trap_tick_player.stream = _synth_hit_thud(640.0, 420.0, 0.045, 0.4)

	crate_break_player = _create_player("CrateBreak", -6.0)
	crate_break_player.stream = _synth_noise_burst(0.16, 0.75, 220.0)

	heal_chime_player = _create_player("HealChime", -7.0)
	heal_chime_player.stream = _synth_arpeggio([523.25, 659.25, 783.99], 0.065, 0.28, 0.5)

	wave_clear_player = _create_player("WaveClear", -7.0)
	wave_clear_player.stream = _synth_arpeggio([392.0, 493.88, 587.33, 783.99], 0.07, 0.42, 0.55)

	player_hurt_player = _create_player("PlayerHurt", -5.0)
	player_hurt_player.stream = _synth_hit_thud(150.0, 48.0, 0.14, 0.8)

	dash_whoosh_player = _create_player("DashWhoosh", -10.0)
	dash_whoosh_player.stream = _synth_noise_burst(0.14, 0.55, 480.0)

	flesh_impact_player = _create_player("FleshImpact", -7.0)
	flesh_impact_player.stream = _synth_hit_thud(170.0, 62.0, 0.09, 0.72)

	armor_clang_player = _create_player("ArmorClang", -7.0)
	armor_clang_player.stream = _synth_metallic_clang([690.0, 1140.0, 1790.0], 0.20, 0.58)

	wood_impact_player = _create_player("WoodImpact", -7.0)
	wood_impact_player.stream = _synth_hit_thud(310.0, 125.0, 0.08, 0.68)

	stone_ricochet_player = _create_player("StoneRicochet", -9.0)
	stone_ricochet_player.stream = _synth_hit_thud(1280.0, 520.0, 0.065, 0.52)

	explosion_boom_player = _create_player("ExplosionBoom", -4.0)
	explosion_boom_player.stream = _synth_explosion_boom(0.45, 0.88)


func _init_adaptive_music_stems() -> void:
	combat_drums_player = _create_player("CombatDrumsStem", -80.0)
	combat_drums_player.bus = _music_bus_name
	combat_drums_player.stream = _synth_combat_drums_loop()

	boss_stem_player = _create_player("BossTensionStem", -80.0)
	boss_stem_player.bus = _music_bus_name
	boss_stem_player.stream = _synth_boss_pulse_loop()

	heartbeat_player = _create_player("LowHpHeartbeatStem", -80.0)
	heartbeat_player.stream = _synth_heartbeat_loop()


func _process(delta: float) -> void:
	_update_adaptive_audio(delta)


func _update_adaptive_audio(delta: float, force_sample: bool = false) -> void:
	if not is_inside_tree():
		return

	_audio_sample_accum += delta
	if force_sample or _audio_sample_accum >= 0.10:
		_audio_sample_accum = 0.0
		var target_combat := 0.0
		var target_boss := 0.0
		var target_hb := 0.0

		var p := get_tree().get_first_node_in_group("player") as Node2D
		if is_instance_valid(p) and p.get("is_dead") != true:
			var hp_cur := float(p.get("current_health")) if p.get("current_health") != null else 100.0
			var hp_max := maxf(float(p.get("max_health")) if p.get("max_health") != null else 100.0, 1.0)
			var hp_ratio := clampf(hp_cur / hp_max, 0.0, 1.0)
			if hp_ratio <= 0.32:
				target_hb = clampf(1.0 - (hp_ratio / 0.32), 0.25, 1.0)

			var aggro_count := 0
			var total_enemies := 0
			for e in get_tree().get_nodes_in_group("enemy"):
				if not is_instance_valid(e) or e.get("is_dead") == true:
					continue
				total_enemies += 1
				var st_val: Variant = e.get("state")
				if st_val != null and int(st_val) > 0:
					aggro_count += 1
				elif e is Node2D and (e as Node2D).global_position.distance_squared_to(p.global_position) <= 176400.0:
					aggro_count += 1

			if aggro_count > 0:
				target_combat = 1.0
			elif total_enemies > 0:
				target_combat = 0.22

		if _explicit_intensity == "boss":
			target_combat = 1.0
			target_boss = 1.0
		elif _explicit_intensity == "combat":
			target_combat = 1.0
		elif _explicit_intensity == "explore":
			target_combat = 0.0
			target_boss = 0.0

		_target_combat_cached = target_combat
		_target_boss_cached = target_boss
		_target_hb_cached = target_hb

		if target_boss > 0.5:
			_current_intensity = "boss"
		elif target_hb > 0.35:
			_current_intensity = "low_hp"
		elif target_combat > 0.5:
			_current_intensity = "combat"
		else:
			_current_intensity = "explore"

	var blend_w := 1.0 - exp(-2.6 * delta)
	_stem_combat_blend = lerp(_stem_combat_blend, _target_combat_cached, blend_w)
	_stem_boss_blend = lerp(_stem_boss_blend, _target_boss_cached, blend_w)
	_stem_heartbeat_blend = lerp(_stem_heartbeat_blend, _target_hb_cached, 1.0 - exp(-4.0 * delta))

	_apply_stem_mix()


func _apply_stem_mix() -> void:
	var base_lin := clampf(_music_volume_linear, 0.0, 1.0)
	var cur_sig := Vector4(base_lin, _stem_combat_blend, _stem_boss_blend, _stem_heartbeat_blend)
	if (cur_sig - _last_mix_sig).length_squared() < 0.00001 and absf(_sfx_volume_linear) >= 0.0:
		# Still apply on volume change cleanly
		if is_equal_approx(cur_sig.x, _last_mix_sig.x) and is_equal_approx(cur_sig.y, _last_mix_sig.y) and is_equal_approx(cur_sig.z, _last_mix_sig.z) and is_equal_approx(cur_sig.w, _last_mix_sig.w):
			return
	_last_mix_sig = cur_sig
	if is_instance_valid(music_player):
		var duck := 1.0 - 0.22 * _stem_heartbeat_blend
		music_player.volume_db = linear_to_db(maxf(base_lin * duck, 0.0001)) if base_lin > 0.001 else -80.0
	if is_instance_valid(combat_drums_player):
		var drum_gain := base_lin * 0.48 * _stem_combat_blend
		combat_drums_player.volume_db = linear_to_db(maxf(drum_gain, 0.0001)) if drum_gain > 0.001 else -80.0
	if is_instance_valid(boss_stem_player):
		var boss_gain := base_lin * 0.52 * _stem_boss_blend
		boss_stem_player.volume_db = linear_to_db(maxf(boss_gain, 0.0001)) if boss_gain > 0.001 else -80.0
	if is_instance_valid(heartbeat_player):
		var hb_gain := maxf(_sfx_volume_linear, base_lin) * 0.45 * _stem_heartbeat_blend
		heartbeat_player.volume_db = linear_to_db(maxf(hb_gain, 0.0001)) if hb_gain > 0.001 else -80.0
	if _muffle_filter != null:
		_muffle_filter.cutoff_hz = lerpf(19000.0, 950.0, _stem_heartbeat_blend)


func set_music_intensity(mode: String) -> void:
	_explicit_intensity = mode.to_lower()
	_update_adaptive_audio(0.1, true)


func get_music_intensity() -> String:
	return _current_intensity


func get_stem_levels() -> Dictionary:
	return {
		"intensity": _current_intensity,
		"combat": _stem_combat_blend,
		"boss": _stem_boss_blend,
		"heartbeat": _stem_heartbeat_blend,
		"muffle_hz": _muffle_filter.cutoff_hz if _muffle_filter != null else 19000.0,
	}


func _synth_metallic_clang(freqs: Array, duration: float, amp: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(duration * rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var inv_n := 1.0 / float(maxi(freqs.size(), 1))
	for i in range(count):
		var t := float(i) / float(maxi(count - 1, 1))
		var sec := float(i) / float(rate)
		var env := minf(t * 75.0, 1.0) * pow(1.0 - t, 2.3)
		var s := 0.0
		for fi in range(freqs.size()):
			var f := float(freqs[fi])
			s += sin(TAU * f * sec) * (1.0 - float(fi) * 0.18)
		samples[i] = s * inv_n * env * amp
	return _build_wav(samples, rate)


func _synth_explosion_boom(duration: float, amp: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(duration * rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	var seed_val := 9001
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(maxi(count - 1, 1))
		var freq := lerpf(135.0, 34.0, pow(t, 0.45))
		phase += TAU * freq / float(rate)
		seed_val = (seed_val * 1103515245 + 12345) & 0x7fffffff
		var raw := float(seed_val) / 1073741824.0 - 1.0
		lp = lerpf(lp, raw, 0.25)
		var env := minf(t * 45.0, 1.0) * pow(1.0 - t, 1.65)
		samples[i] = (sin(phase) * 0.65 + lp * 0.55) * env * amp
	return _build_wav(samples, rate)


func _synth_combat_drums_loop() -> AudioStreamWAV:
	var rate := 22050
	var dur := 2.0 # 120 BPM 4/4 measure
	var count := int(dur * rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var seed_val := 31337
	for i in range(count):
		var sec := float(i) / float(rate)
		var beat_pos := fmod(sec * 2.0, 1.0) # 2 beats per sec
		var eighth_pos := fmod(sec * 4.0, 1.0)
		var beat_idx := int(sec * 2.0) % 4
		var kick := 0.0
		if beat_idx == 0 or beat_idx == 2:
			var k_env := pow(maxf(1.0 - beat_pos * 4.5, 0.0), 2.0)
			kick = sin(TAU * lerpf(115.0, 46.0, minf(beat_pos * 5.0, 1.0)) * beat_pos) * k_env * 0.62
		seed_val = (seed_val * 1103515245 + 12345) & 0x7fffffff
		var noise := float(seed_val) / 1073741824.0 - 1.0
		var snare := 0.0
		if beat_idx == 1 or beat_idx == 3:
			var s_env := pow(maxf(1.0 - beat_pos * 5.5, 0.0), 2.2)
			snare = noise * s_env * 0.34
		var hat_env := pow(maxf(1.0 - eighth_pos * 11.0, 0.0), 2.0)
		var hat := noise * hat_env * 0.14
		samples[i] = clampf(kick + snare + hat, -1.0, 1.0)
	var wav := _build_wav(samples, rate)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	return wav


func _synth_boss_pulse_loop() -> AudioStreamWAV:
	var rate := 22050
	var dur := 2.0
	var count := int(dur * rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in range(count):
		var sec := float(i) / float(rate)
		var pulse_pos := fmod(sec * 4.0, 1.0)
		var p_env := 0.35 + 0.65 * pow(maxf(1.0 - pulse_pos * 1.4, 0.0), 1.8)
		var s := sin(TAU * 73.42 * sec) * 0.55 + sin(TAU * 110.0 * sec) * 0.35 + sin(TAU * 146.83 * sec) * 0.18
		samples[i] = clampf(s * p_env * 0.45, -1.0, 1.0)
	var wav := _build_wav(samples, rate)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	return wav


func _synth_heartbeat_loop() -> AudioStreamWAV:
	var rate := 22050
	var dur := 0.90
	var count := int(dur * rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in range(count):
		var sec := float(i) / float(rate)
		var s := 0.0
		if sec < 0.16:
			var t1 := sec / 0.16
			s += sin(TAU * lerpf(68.0, 38.0, t1) * sec) * sin(t1 * PI) * 0.72
		elif sec >= 0.22 and sec < 0.36:
			var t2 := (sec - 0.22) / 0.14
			s += sin(TAU * lerpf(62.0, 34.0, t2) * (sec - 0.22)) * sin(t2 * PI) * 0.52
		samples[i] = clampf(s, -1.0, 1.0)
	var wav := _build_wav(samples, rate)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	return wav


func _build_wav(samples: PackedFloat32Array, mix_rate: int = 22050) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := clampi(roundi(clampf(samples[i], -1.0, 1.0) * 32767.0), -32768, 32767)
		bytes.encode_s16(i * 2, v)
	wav.data = bytes
	return wav


func _synth_hit_thud(freq_start: float, freq_end: float, duration: float, amp: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(duration * rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	var seed_val := 1337
	for i in range(count):
		var t := float(i) / float(maxi(count - 1, 1))
		var freq := lerpf(freq_start, freq_end, pow(t, 0.6))
		phase += TAU * freq / float(rate)
		var env := pow(1.0 - t, 1.8)
		seed_val = (seed_val * 1103515245 + 12345) & 0x7fffffff
		var noise := (float(seed_val) / 1073741824.0 - 1.0) * pow(1.0 - t, 3.0) * 0.45
		samples[i] = (sin(phase) * 0.72 + noise) * env * amp
	return _build_wav(samples, rate)


func _synth_noise_burst(duration: float, amp: float, body_freq: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(duration * rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	var seed_val := 4242
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(maxi(count - 1, 1))
		phase += TAU * body_freq / float(rate)
		seed_val = (seed_val * 1103515245 + 12345) & 0x7fffffff
		var raw := float(seed_val) / 1073741824.0 - 1.0
		lp = lerpf(lp, raw, 0.35)
		var env := sin(minf(t * 6.0, 1.0) * PI * 0.5) * pow(1.0 - t, 1.5)
		samples[i] = (lp * 0.65 + sin(phase) * 0.35) * env * amp
	return _build_wav(samples, rate)


func _synth_chord(freqs: Array, duration: float, amp: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(duration * rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var inv_n := 1.0 / float(maxi(freqs.size(), 1))
	for i in range(count):
		var t := float(i) / float(maxi(count - 1, 1))
		var env := minf(t * 40.0, 1.0) * pow(1.0 - t, 1.9)
		var s := 0.0
		for f in freqs:
			s += sin(TAU * float(f) * (float(i) / float(rate)))
		samples[i] = s * inv_n * env * amp
	return _build_wav(samples, rate)


func _synth_arpeggio(notes: Array, step_sec: float, duration: float, amp: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(duration * rate)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in range(count):
		var sec := float(i) / float(rate)
		var t := float(i) / float(maxi(count - 1, 1))
		var s := 0.0
		for ni in range(notes.size()):
			var start_t := float(ni) * step_sec
			if sec >= start_t:
				var local_t := clampf((sec - start_t) / maxf(duration - start_t, 0.05), 0.0, 1.0)
				var n_env := minf(local_t * 35.0, 1.0) * pow(1.0 - local_t, 1.6)
				s += sin(TAU * float(notes[ni]) * sec) * n_env
		samples[i] = (s / float(maxi(notes.size(), 1))) * (1.0 - t * 0.25) * amp
	return _build_wav(samples, rate)


func _create_player(
	player_name: String,
	volume_db: float
) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = player_name
	player.volume_db = volume_db
	add_child(player)
	return player


func _load_audio(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		push_warning("Audio file not found: " + path)
		return null

	var audio := load(path) as AudioStream

	if audio == null:
		push_warning("Failed to load audio file: " + path)

	return audio


func update_footsteps(is_moving: bool, delta: float) -> void:
	if not is_moving:
		footstep_timer = 0.0
		was_moving = false
		return

	if not was_moving:
		footstep_timer = 0.0

	was_moving = true
	footstep_timer -= delta

	if footstep_timer <= 0.0:
		_play_footstep()
		footstep_timer = FOOTSTEP_INTERVAL


func _play_footstep() -> void:
	var player: AudioStreamPlayer

	if left_foot_next:
		player = walk_left
	else:
		player = walk_right

	if player.stream:
		player.pitch_scale = randf_range(0.96, 1.04)
		player.play()

	left_foot_next = not left_foot_next


func play_sword_slash() -> void:
	if sword_slash_player == null:
		return

	if sword_slash_player.stream == null:
		return

	sword_slash_player.pitch_scale = randf_range(0.95, 1.05)
	sword_slash_player.play()


func play_spear_thrust() -> void:
	if spear_thrust_player == null or spear_thrust_player.stream == null:
		return
	spear_thrust_player.pitch_scale = randf_range(0.95, 1.05)
	spear_thrust_player.play()


func play_axe_spin() -> void:
	if axe_spin_player == null or axe_spin_player.stream == null:
		return
	axe_spin_player.pitch_scale = randf_range(0.94, 1.04)
	axe_spin_player.play()


func play_arrow_swoosh() -> void:
	if arrow_swoosh_player == null or arrow_swoosh_player.stream == null:
		return
	arrow_swoosh_player.pitch_scale = randf_range(0.96, 1.06)
	arrow_swoosh_player.play()


func play_gun_shot() -> void:
	if gun_shot_player == null or gun_shot_player.stream == null or not _can_play_sfx("gun", 38):
		return
	gun_shot_player.pitch_scale = randf_range(0.92, 1.08)
	gun_shot_player.play()


func play_shield_slide() -> void:
	if shield_slide_player == null:
		return

	if shield_slide_player.stream == null:
		return

	shield_slide_player.pitch_scale = randf_range(0.97, 1.03)
	shield_slide_player.play()


func play_shield_impact() -> void:
	play_sfx("shield_block")
	if shield_impact_player != null and shield_impact_player.stream != null:
		shield_impact_player.pitch_scale = randf_range(0.95, 1.05)
		shield_impact_player.play()


func play_button_click() -> void:
	if not _ui_pool.is_empty():
		play_ui_sfx("ui_click")
		return
	if button_click_player == null or button_click_player.stream == null:
		return
	button_click_player.pitch_scale = randf_range(0.98, 1.02)
	button_click_player.play()


func play_enemy_hit(is_crit: bool = false) -> void:
	if not _can_play_sfx("hit", 32):
		return
	if is_crit:
		play_sfx("enemy_hit_crit")
	else:
		play_sfx("enemy_hit_flesh")
	play_material_impact("flesh", is_crit)


func play_material_impact(material: String = "flesh", is_heavy: bool = false) -> void:
	var p: AudioStreamPlayer = null
	match material.to_lower():
		"armor":
			p = armor_clang_player
		"wood":
			p = wood_impact_player
		"stone":
			p = stone_ricochet_player
		"explosion":
			p = explosion_boom_player
		_:
			p = flesh_impact_player
	if p != null and p.stream != null:
		p.pitch_scale = (0.88 if is_heavy else 1.0) * randf_range(0.92, 1.08)
		p.play()


func play_enemy_death() -> void:
	if not _sfx_pool.is_empty():
		play_sfx("enemy_die")
		return
	if enemy_death_player != null and enemy_death_player.stream != null:
		enemy_death_player.pitch_scale = randf_range(0.9, 1.1)
		enemy_death_player.play()


func play_parry_chime() -> void:
	if SFX_REGISTRY.has("parry_perfect"):
		play_sfx("parry_perfect")
		return
	if parry_chime_player != null and parry_chime_player.stream != null:
		parry_chime_player.pitch_scale = randf_range(0.98, 1.05)
		parry_chime_player.play()


func play_trap_snap() -> void:
	if SFX_REGISTRY.has("spike_snap"):
		play_sfx("spike_snap")
		return
	if trap_snap_player != null and trap_snap_player.stream != null:
		trap_snap_player.pitch_scale = randf_range(0.92, 1.08)
		trap_snap_player.play()


func play_trap_tick() -> void:
	if SFX_REGISTRY.has("spike_arm"):
		play_sfx("spike_arm")
		return
	if trap_tick_player != null and trap_tick_player.stream != null:
		trap_tick_player.pitch_scale = randf_range(0.96, 1.04)
		trap_tick_player.play()


func play_crate_break() -> void:
	if SFX_REGISTRY.has("crate_break"):
		play_sfx("crate_break")
		return
	if crate_break_player != null and crate_break_player.stream != null:
		crate_break_player.pitch_scale = randf_range(0.88, 1.12)
		crate_break_player.play()


func play_heal_chime() -> void:
	if SFX_REGISTRY.has("heal_flask"):
		play_sfx("heal_flask")
		return
	if heal_chime_player != null and heal_chime_player.stream != null:
		heal_chime_player.pitch_scale = randf_range(0.98, 1.03)
		heal_chime_player.play()


func play_wave_fanfare() -> void:
	if SFX_REGISTRY.has("wave_clear"):
		play_sfx("wave_clear")
		return
	if wave_clear_player != null and wave_clear_player.stream != null:
		wave_clear_player.pitch_scale = 1.0
		wave_clear_player.play()


func play_level_clear_fanfare() -> void:
	if SFX_REGISTRY.has("level_clear"):
		play_sfx("level_clear")
		return
	if wave_clear_player != null and wave_clear_player.stream != null:
		wave_clear_player.pitch_scale = 1.18
		wave_clear_player.play()


func play_player_hurt() -> void:
	if SFX_REGISTRY.has("player_hurt"):
		play_sfx("player_hurt")
		return
	if player_hurt_player != null and player_hurt_player.stream != null:
		player_hurt_player.pitch_scale = randf_range(0.92, 1.06)
		player_hurt_player.play()


func play_dash_whoosh() -> void:
	if SFX_REGISTRY.has("dash_whoosh"):
		play_sfx("dash_whoosh")
		return
	if dash_whoosh_player != null and dash_whoosh_player.stream != null:
		dash_whoosh_player.pitch_scale = randf_range(0.92, 1.12)
		dash_whoosh_player.play()


func _init_sfx_pools() -> void:
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.name = "SfxPool_%d" % i
		p.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(p)
		_sfx_pool.append(p)
	for i in range(4):
		var u := AudioStreamPlayer.new()
		u.name = "UiPool_%d" % i
		u.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(u)
		_ui_pool.append(u)


func _get_cached_stream(path: String) -> AudioStream:
	if _stream_cache.has(path):
		return _stream_cache[path] as AudioStream
	var stream := _load_audio(path)
	if stream != null:
		_stream_cache[path] = stream
	return stream


func play_sfx(event_key: String, pitch_override: float = -1.0, db_offset: float = 0.0) -> void:
	_play_from_registry(event_key, _sfx_pool, false, pitch_override, db_offset)


func play_ui_sfx(event_key: String, pitch_override: float = -1.0, db_offset: float = 0.0) -> void:
	_play_from_registry(event_key, _ui_pool, true, pitch_override, db_offset)


func _play_from_registry(
	event_key: String,
	pool: Array[AudioStreamPlayer],
	is_ui: bool,
	pitch_override: float,
	db_offset: float
) -> void:
	if pool.is_empty() or not SFX_REGISTRY.has(event_key):
		return
	var entry: Dictionary = SFX_REGISTRY[event_key]
	var gap_ms: int = int(entry.get("gap", 40))
	if not _can_play_sfx("reg_" + event_key, gap_ms):
		return
	var paths: Array = entry.get("paths", [])
	if paths.is_empty():
		return
	var chosen_path: String = String(paths[randi() % paths.size()])
	var stream := _get_cached_stream(chosen_path)
	if stream == null:
		return
	var p: AudioStreamPlayer = null
	for candidate in pool:
		if not candidate.playing:
			p = candidate
			break
	if p == null:
		if is_ui:
			p = pool[_ui_pool_idx % pool.size()]
			_ui_pool_idx += 1
		else:
			p = pool[_sfx_pool_idx % pool.size()]
			_sfx_pool_idx += 1
	var base_db: float = linear_to_db(maxf(0.001, _sfx_volume_linear))
	p.stream = stream
	p.volume_db = -80.0 if _sfx_volume_linear <= 0.001 else base_db + float(entry.get("db", 0.0)) + db_offset
	if pitch_override > 0.0:
		p.pitch_scale = pitch_override
	else:
		p.pitch_scale = randf_range(float(entry.get("p_min", 0.95)), float(entry.get("p_max", 1.05)))
	p.play()


func play_haptic(duration_ms: int = 20, force: bool = false) -> void:
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and not bool(sm.get("haptics_enabled")):
		return
	var now := Time.get_ticks_msec()
	if not force and now - _last_haptic_msec < 28:
		return
	_last_haptic_msec = now
	var intensity: float = 0.8 if sm == null else float(sm.get("haptics_intensity"))
	var scaled_ms: int = maxi(8, int(round(float(duration_ms) * intensity)))
	Input.vibrate_handheld(scaled_ms)


func play_haptic_pattern(durations: Array) -> void:
	if durations.is_empty():
		return
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and not bool(sm.get("haptics_enabled")):
		return
	_haptic_pattern_token += 1
	var token := _haptic_pattern_token
	_run_haptic_pattern(durations, token)


func _run_haptic_pattern(durations: Array, token: int) -> void:
	for i in range(durations.size()):
		if token != _haptic_pattern_token or not is_inside_tree():
			return
		var ms: int = int(durations[i])
		if i % 2 == 0:
			play_haptic(ms, true)
		await get_tree().create_timer(maxf(0.015, float(ms) / 1000.0), true).timeout


func set_music_volume(value: float) -> void:
	_music_volume_linear = clampf(value, 0.0, 1.0)
	_apply_stem_mix()


func set_footsteps_volume(value: float) -> void:
	var volume := linear_to_db(clampf(value, 0.0, 1.0))

	if walk_left:
		walk_left.volume_db = volume

	if walk_right:
		walk_right.volume_db = volume


func set_sword_slash_volume(value: float) -> void:
	_sfx_volume_linear = clampf(value, 0.0, 1.0)
	var volume := linear_to_db(_sfx_volume_linear)
	if sword_slash_player:
		sword_slash_player.volume_db = volume
	if spear_thrust_player:
		spear_thrust_player.volume_db = volume
	if axe_spin_player:
		axe_spin_player.volume_db = volume
	if arrow_swoosh_player:
		arrow_swoosh_player.volume_db = volume
	if gun_shot_player:
		gun_shot_player.volume_db = volume - 3.0
	for p_sfx in [
		enemy_hit_player, enemy_death_player, parry_chime_player,
		trap_snap_player, crate_break_player, heal_chime_player,
		wave_clear_player, player_hurt_player,
		flesh_impact_player, armor_clang_player, wood_impact_player,
		stone_ricochet_player, explosion_boom_player
	]:
		if p_sfx != null:
			p_sfx.volume_db = volume - 2.0
	if trap_tick_player:
		trap_tick_player.volume_db = volume - 9.0
	if dash_whoosh_player:
		dash_whoosh_player.volume_db = volume - 5.0


func set_shield_slide_volume(value: float) -> void:
	if shield_slide_player:
		shield_slide_player.volume_db = linear_to_db(
			clampf(value, 0.0, 1.0)
		)


func set_shield_impact_volume(value: float) -> void:
	if shield_impact_player:
		shield_impact_player.volume_db = linear_to_db(
			clampf(value, 0.0, 1.0)
		)


func set_button_click_volume(value: float) -> void:
	if button_click_player:
		button_click_player.volume_db = linear_to_db(
			clampf(value, 0.0, 1.0)
		)


func stop_music() -> void:
	if music_player:
		music_player.stop()


func resume_music() -> void:
	if (
		music_player
		and music_player.stream
		and not music_player.playing
	):
		music_player.play()
