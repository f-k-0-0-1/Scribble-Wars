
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

var _sfx_volume_linear: float = 0.8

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

	_init_procedural_sfx()

	if music_player.stream:
		music_player.play()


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
	if gun_shot_player == null or gun_shot_player.stream == null:
		return
	gun_shot_player.pitch_scale = randf_range(0.94, 1.08)
	gun_shot_player.play()


func play_shield_slide() -> void:
	if shield_slide_player == null:
		return

	if shield_slide_player.stream == null:
		return

	shield_slide_player.pitch_scale = randf_range(0.97, 1.03)
	shield_slide_player.play()


func play_shield_impact() -> void:
	if shield_impact_player == null:
		return

	if shield_impact_player.stream == null:
		return

	shield_impact_player.pitch_scale = randf_range(0.95, 1.05)
	shield_impact_player.play()


func play_button_click() -> void:
	if button_click_player == null:
		return

	if button_click_player.stream == null:
		return

	button_click_player.pitch_scale = randf_range(0.98, 1.02)
	button_click_player.play()


func play_enemy_hit(is_crit: bool = false) -> void:
	if enemy_hit_player != null and enemy_hit_player.stream != null:
		enemy_hit_player.pitch_scale = randf_range(1.18, 1.32) if is_crit else randf_range(0.9, 1.08)
		enemy_hit_player.play()


func play_enemy_death() -> void:
	if enemy_death_player != null and enemy_death_player.stream != null:
		enemy_death_player.pitch_scale = randf_range(0.9, 1.1)
		enemy_death_player.play()


func play_parry_chime() -> void:
	if parry_chime_player != null and parry_chime_player.stream != null:
		parry_chime_player.pitch_scale = randf_range(0.98, 1.05)
		parry_chime_player.play()


func play_trap_snap() -> void:
	if trap_snap_player != null and trap_snap_player.stream != null:
		trap_snap_player.pitch_scale = randf_range(0.92, 1.08)
		trap_snap_player.play()


func play_trap_tick() -> void:
	if trap_tick_player != null and trap_tick_player.stream != null:
		trap_tick_player.pitch_scale = randf_range(0.96, 1.04)
		trap_tick_player.play()


func play_crate_break() -> void:
	if crate_break_player != null and crate_break_player.stream != null:
		crate_break_player.pitch_scale = randf_range(0.88, 1.12)
		crate_break_player.play()


func play_heal_chime() -> void:
	if heal_chime_player != null and heal_chime_player.stream != null:
		heal_chime_player.pitch_scale = randf_range(0.98, 1.03)
		heal_chime_player.play()


func play_wave_fanfare() -> void:
	if wave_clear_player != null and wave_clear_player.stream != null:
		wave_clear_player.pitch_scale = 1.0
		wave_clear_player.play()


func play_level_clear_fanfare() -> void:
	if wave_clear_player != null and wave_clear_player.stream != null:
		wave_clear_player.pitch_scale = 1.18
		wave_clear_player.play()


func play_player_hurt() -> void:
	if player_hurt_player != null and player_hurt_player.stream != null:
		player_hurt_player.pitch_scale = randf_range(0.92, 1.06)
		player_hurt_player.play()


func play_dash_whoosh() -> void:
	if dash_whoosh_player != null and dash_whoosh_player.stream != null:
		dash_whoosh_player.pitch_scale = randf_range(0.92, 1.12)
		dash_whoosh_player.play()


func set_music_volume(value: float) -> void:
	if music_player:
		music_player.volume_db = linear_to_db(
			clampf(value, 0.0, 1.0)
		)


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
		wave_clear_player, player_hurt_player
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
