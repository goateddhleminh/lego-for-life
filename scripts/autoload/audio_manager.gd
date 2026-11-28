extends Node
## AudioManager — Tactile ASMR LEGO plastic & joyful studio soundscape synthesizer (zero external audio files required).
## Features station-specific fun SFX:
##   - Boutique shop doorbell chime + classic cash-register cha-ching!
##   - Wooden desk stool settle + OLED tablet wake chime
##   - Airy grand gallery chime when inspecting Museum displays
##   - Arcade coin-drop + capsule crank for the Lucky Brick Roller
##   - Crisp paper page-flip for the Builder's Library bookshelf
##   - Warm lullaby music-box + sunrise chime for sleeping/resting in the studio bed
##   - Toggleable procedural Cozy Lo-Fi Studio Radio chord ambience!

const POOL_SIZE := 12

var _sample_rate: int = 44100
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var _sfx: Dictionary = {}
var _music_player: AudioStreamPlayer
var _music_enabled: bool = false


func _ready() -> void:
	# 11025 Hz on WebAssembly cuts procedural synth time 4x (<8ms per SFX) for zero unboxing stutter!
	_sample_rate = 11025 if OS.has_feature("web") else 44100
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_pool.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Master"
	_music_player.volume_db = -17.0
	add_child(_music_player)

	# On Desktop pre-warm all sounds; on HTML5 Web lazy-generate on first play for instant zero-freeze boot!
	if not OS.has_feature("web"):
		for key in [
			"snap", "pickup", "rotate", "hover", "error", "box_tear", "bag_crinkle",
			"scissor_snip", "guide_scan", "brick_detach", "step_done", "tick", "coin",
			"footstep", "reveal_common", "reveal_rare", "reveal_legendary",
			"shop_bell", "cash_register", "desk_sit", "museum_open", "gacha_open",
			"ui_click", "ui_hover", "book_flip", "bed_sleep", "bed_wake",
			"switch_click", "camera_whoosh"
		]:
			_ensure_sfx(key)


func _ensure_sfx(key: String) -> AudioStreamWAV:
	if _sfx.has(key):
		return _sfx[key]
	var wav: AudioStreamWAV = null
	match key:
		"snap":             wav = _gen_lego_snap()
		"pickup":           wav = _gen_plastic_tap(1650.0, 0.045, 0.55)
		"rotate":           wav = _gen_plastic_tap(2350.0, 0.032, 0.40)
		"hover":            wav = _gen_plastic_tap(2900.0, 0.022, 0.20)
		"error":            wav = _gen_soft_thud(195.0, 0.13, 0.48)
		"box_tear":         wav = _gen_tape_tear()
		"bag_crinkle":      wav = _gen_plastic_crinkle()
		"scissor_snip":     wav = _gen_scissor_snip()
		"guide_scan":       wav = _gen_chime_chord([440.0, 554.37, 659.25, 880.0], 0.48, 0.36)
		"brick_detach":     wav = _gen_plastic_tap(1320.0, 0.055, 0.48)
		"step_done":        wav = _gen_chime_chord([523.25, 659.25, 783.99], 0.36, 0.42)
		"tick":             wav = _gen_plastic_tap(1950.0, 0.028, 0.45)
		"coin":             wav = _gen_chime_chord([987.77, 1318.51], 0.26, 0.44)
		"footstep":         wav = _gen_soft_thud(145.0, 0.065, 0.24)
		"reveal_common":    wav = _gen_chime_chord([392.0, 493.88, 587.33], 0.55, 0.50)
		"reveal_rare":      wav = _gen_chime_chord([523.25, 659.25, 783.99, 1046.5], 0.72, 0.56)
		"reveal_legendary": wav = _gen_chime_chord([523.25, 659.25, 783.99, 987.77, 1318.51, 1567.98], 1.10, 0.65)
		"shop_bell":        wav = _gen_shop_doorbell()
		"cash_register":    wav = _gen_cash_register()
		"desk_sit":         wav = _gen_desk_settle()
		"museum_open":      wav = _gen_museum_gallery_chime()
		"gacha_open":       wav = _gen_arcade_coin_crank()
		"ui_click":         wav = _gen_marimba_pop(680.0, 0.065, 0.38)
		"ui_hover":         wav = _gen_marimba_pop(920.0, 0.032, 0.16)
		"book_flip":        wav = _gen_page_flip()
		"bed_sleep":        wav = _gen_chime_chord([523.25, 493.88, 392.0, 329.63, 261.63], 1.15, 0.40)
		"bed_wake":         wav = _gen_chime_chord([392.0, 493.88, 587.33, 783.99, 987.77], 0.90, 0.45)
		"switch_click":     wav = _gen_plastic_tap(1780.0, 0.028, 0.48)
		"camera_whoosh":    wav = _gen_soft_whoosh()
	if wav != null:
		_sfx[key] = wav
	return wav


func _play(key: String, pitch_min: float = 0.96, pitch_max: float = 1.04, vol_db: float = -4.0) -> void:
	var stream := _ensure_sfx(key)
	if stream == null or _pool.is_empty():
		return
	var p := _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	p.stream = stream
	p.pitch_scale = randf_range(pitch_min, pitch_max)
	p.volume_db = vol_db
	p.play()


# --- Public SFX Playback API ---

func play_brick_snap(brick_volume: float = 4.0) -> void:
	var size_pitch := clampf(1.14 - brick_volume * 0.015, 0.80, 1.18)
	_play("snap", size_pitch - 0.04, size_pitch + 0.04, -2.0)

func play_brick_pickup() -> void:
	_play("pickup", 0.94, 1.08, -7.0)

func play_brick_rotate() -> void:
	_play("rotate", 0.96, 1.06, -9.0)

func play_hover() -> void:
	_play("hover", 0.95, 1.08, -14.0)

func play_error() -> void:
	_play("error", 0.92, 1.02, -8.0)

func play_box_tear() -> void:
	_play("box_tear", 0.95, 1.05, -4.0)

func play_bag_crinkle() -> void:
	_play("bag_crinkle", 0.94, 1.08, -4.0)

func play_scissor_snip() -> void:
	_play("scissor_snip", 0.96, 1.06, -3.0)

func play_guide_scan() -> void:
	_play("guide_scan", 0.99, 1.02, -5.0)

func play_brick_detach() -> void:
	_play("brick_detach", 0.92, 1.06, -6.0)

func play_bag_pour_cascade(count: int = 8) -> void:
	for i in range(mini(count, 10)):
		get_tree().create_timer(i * 0.048 + randf_range(0.0, 0.02)).timeout.connect(func() -> void:
			_play("pickup", 0.85, 1.32, -8.0)
		)

func play_step_complete() -> void:
	_play("step_done", 0.99, 1.02, -4.0)

func play_roulette_tick(pitch: float = 1.0) -> void:
	_play("tick", pitch * 0.98, pitch * 1.02, -7.0)

func play_coin_gain() -> void:
	_play("coin", 0.97, 1.05, -5.0)

func play_footstep() -> void:
	_play("footstep", 0.88, 1.14, -14.0)

func play_shop_open() -> void:
	_play("shop_bell", 0.99, 1.02, -3.0)

func play_cash_register() -> void:
	_play("cash_register", 0.98, 1.03, -2.5)

func play_desk_sit() -> void:
	_play("desk_sit", 0.98, 1.03, -4.0)

func play_museum_open() -> void:
	_play("museum_open", 0.99, 1.02, -4.5)

func play_gacha_open() -> void:
	_play("gacha_open", 0.98, 1.04, -3.5)

func play_ui_click() -> void:
	_play("ui_click", 0.95, 1.06, -7.5)

func play_ui_hover() -> void:
	_play("ui_hover", 0.97, 1.05, -16.0)

func play_book_flip() -> void:
	_play("book_flip", 0.94, 1.08, -4.5)

func play_bed_sleep() -> void:
	_play("bed_sleep", 0.99, 1.01, -4.5)

func play_bed_wake() -> void:
	_play("bed_wake", 0.99, 1.02, -4.5)

func play_switch_click() -> void:
	_play("switch_click", 0.96, 1.05, -6.0)

func play_camera_whoosh() -> void:
	_play("camera_whoosh", 0.95, 1.05, -11.0)

func play_rarity_reveal(quality: String) -> void:
	match quality:
		"LEGENDARY", "MYTHIC", "MASTER":
			_play("reveal_legendary", 1.0, 1.02, -2.0)
		"RARE", "EPIC":
			_play("reveal_rare", 1.0, 1.02, -3.0)
		_:
			_play("reveal_common", 1.0, 1.02, -4.0)


func is_music_playing() -> bool:
	return _music_enabled


func toggle_studio_music() -> bool:
	play_switch_click()
	_music_enabled = not _music_enabled
	if _music_enabled:
		if _music_player.stream == null:
			_music_player.stream = _gen_cozy_studio_loop()
		_music_player.play()
	else:
		_music_player.stop()
	return _music_enabled


# --- Procedural 16-bit PCM WAV Synthesizers ---

func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.data = bytes
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = _sample_rate
	wav.stereo = false
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


func _gen_lego_snap() -> AudioStreamWAV:
	var dur := 0.085
	var n := int(dur * _sample_rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in range(n):
		var t := float(i) / _sample_rate
		var s := 0.0
		if t < 0.025:
			var e1 := exp(-t * 240.0)
			s += (sin(TAU * 1850.0 * t) * 0.55 + sin(TAU * 3620.0 * t) * 0.35 + rng.randf_range(-0.35, 0.35)) * e1
		var t2 := t - 0.011
		if t2 >= 0.0:
			var e2 := exp(-t2 * 95.0)
			s += (sin(TAU * 920.0 * t2) * 0.50 + sin(TAU * 2420.0 * t2) * 0.42 + sin(TAU * 4150.0 * t2) * 0.20) * e2
		buf[i] = clampf(s * 0.92, -1.0, 1.0)
	return _make_wav(buf)


func _gen_plastic_tap(freq: float, dur: float, amp: float) -> AudioStreamWAV:
	var n := int(dur * _sample_rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(freq)
	for i in range(n):
		var t := float(i) / _sample_rate
		var env := exp(-t * (6.5 / dur))
		var s := (sin(TAU * freq * t) * 0.6 + sin(TAU * freq * 1.92 * t) * 0.3 + rng.randf_range(-0.2, 0.2)) * env
		buf[i] = clampf(s * amp, -1.0, 1.0)
	return _make_wav(buf)


func _gen_marimba_pop(freq: float, dur: float, amp: float) -> AudioStreamWAV:
	# Clean warm wooden marimba pop with gentle pitch rise for modern tactile UI buttons!
	var n := int(dur * _sample_rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / _sample_rate
		var env := exp(-t * (5.2 / dur)) * minf(1.0, t * 280.0)
		var f := freq * (1.0 + 0.14 * (1.0 - exp(-t * 45.0)))
		var s := (sin(TAU * f * t) * 0.78 + sin(TAU * f * 2.98 * t) * 0.16 * exp(-t * 95.0)) * env
		buf[i] = clampf(s * amp, -1.0, 1.0)
	return _make_wav(buf)


func _gen_shop_doorbell() -> AudioStreamWAV:
	# Cheerful boutique toy-shop brass doorbell ("Ding-Dong!" E6 -> C6 + warm wooden click + bright bell overtones!)
	var dur := 0.78
	var n := int(dur * _sample_rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / _sample_rate
		var s := 0.0
		# Note 1: bright warm E6 (1318.5 Hz) brass bell
		var e1 := exp(-t * 5.2) * minf(1.0, t * 320.0)
		s += (sin(TAU * 1318.51 * t) * 0.65 + sin(TAU * 2637.02 * t) * 0.22 * exp(-t * 9.0) + sin(TAU * 3955.5 * t) * 0.12 * exp(-t * 14.0)) * e1
		# Note 2: cozy resolving C6 (1046.5 Hz) + warm G5 harmony at 0.14s
		var t2 := t - 0.145
		if t2 >= 0.0:
			var e2 := exp(-t2 * 4.0) * minf(1.0, t2 * 300.0)
			s += (sin(TAU * 1046.50 * t2) * 0.68 + sin(TAU * 2093.00 * t2) * 0.22 * exp(-t2 * 8.0) + sin(TAU * 783.99 * t2) * 0.24) * e2
		buf[i] = clampf(s * 0.52, -1.0, 1.0)
	return _make_wav(buf)


func _gen_cash_register() -> AudioStreamWAV:
	# Joyful cash register "Cha-Ching!" (mechanical drawer click + coin rattle + bright brass register bell!)
	var dur := 0.68
	var n := int(dur * _sample_rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var prev := 0.0
	for i in range(n):
		var t := float(i) / _sample_rate
		var s := 0.0
		# Mechanical drawer slide-clack (0.00 - 0.11s)
		if t < 0.12:
			var raw := rng.randf_range(-1.0, 1.0)
			var hp := raw - prev * 0.72
			prev = raw
			var e_mech := exp(-t * 28.0)
			s += (hp * 0.42 + sin(TAU * 480.0 * t) * 0.35) * e_mech
		# Bright register bell "Ching!" at 0.095s (B6 = 1975.5 Hz + harmonic shimmer)
		var tb := t - 0.095
		if tb >= 0.0:
			var eb := exp(-tb * 4.8) * minf(1.0, tb * 400.0)
			s += (sin(TAU * 1975.53 * tb) * 0.52 + sin(TAU * 2637.02 * tb) * 0.32 * exp(-tb * 7.5) + sin(TAU * 3951.0 * tb) * 0.18 * exp(-tb * 11.0)) * eb
		# Second bright sparkle coin chime at 0.17s
		var tc := t - 0.175
		if tc >= 0.0:
			var ec := exp(-tc * 6.5) * minf(1.0, tc * 360.0)
			s += (sin(TAU * 2349.32 * tc) * 0.38 + sin(TAU * 3135.96 * tc) * 0.22) * ec
		buf[i] = clampf(s * 0.62, -1.0, 1.0)
	return _make_wav(buf)


func _gen_desk_settle() -> AudioStreamWAV:
	# Warm wooden workbench settle + calm two-note studio tablet wake chime!
	var dur := 0.44
	var n := int(dur * _sample_rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / _sample_rate
		var s := 0.0
		if t < 0.14:
			var et := exp(-t * 32.0)
			s += sin(TAU * (155.0 - t * 400.0) * t) * et * 0.50
		var tc := t - 0.09
		if tc >= 0.0:
			var ec := exp(-tc * 7.5) * minf(1.0, tc * 220.0)
			s += (sin(TAU * 587.33 * tc) * 0.42 + sin(TAU * 880.0 * tc) * 0.30) * ec
		buf[i] = clampf(s * 0.65, -1.0, 1.0)
	return _make_wav(buf)


func _gen_museum_gallery_chime() -> AudioStreamWAV:
	# Spacious warm gallery harp-glass shimmer when inspecting Museum exhibits!
	return _gen_chime_chord([392.0, 493.88, 587.33, 739.99, 987.77], 0.82, 0.44)


func _gen_arcade_coin_crank() -> AudioStreamWAV:
	# Playful capsule-machine coin drop + mechanical spring ratchets!
	var dur := 0.48
	var n := int(dur * _sample_rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / _sample_rate
		var s := 0.0
		# Metallic coin clink
		var e1 := exp(-t * 14.0) * minf(1.0, t * 400.0)
		s += (sin(TAU * 1760.0 * t) * 0.45 + sin(TAU * 2637.0 * t) * 0.30) * e1
		# Three spring crank clicks at 0.14s, 0.24s, and 0.32s
		for offset: float in [0.14, 0.24, 0.32]:
			var tk: float = t - offset
			if tk >= 0.0 and tk < 0.06:
				var ek := exp(-tk * 85.0)
				s += (sin(TAU * 1120.0 * tk) * 0.5 + sin(TAU * 2240.0 * tk) * 0.25) * ek
		buf[i] = clampf(s * 0.65, -1.0, 1.0)
	return _make_wav(buf)


func _gen_page_flip() -> AudioStreamWAV:
	# Crisp paper swoosh when opening or turning pages in the Builder's Library!
	var dur := 0.22
	var n := int(dur * _sample_rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 512
	var prev := 0.0
	for i in range(n):
		var t := float(i) / _sample_rate
		var env := sin(PI * (t / dur)) * exp(-t * 4.5)
		var raw := rng.randf_range(-1.0, 1.0)
		var bp := (raw - prev * 0.65) * 0.65
		prev = raw
		buf[i] = clampf(bp * env * 0.72, -1.0, 1.0)
	return _make_wav(buf)


func _gen_soft_whoosh() -> AudioStreamWAV:
	# Airy cinematic camera glide swoosh
	var dur := 0.28
	var n := int(dur * _sample_rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	var lp := 0.0
	for i in range(n):
		var t := float(i) / _sample_rate
		var env := sin(PI * (t / dur))
		lp = lp * 0.90 + rng.randf_range(-1.0, 1.0) * 0.10
		buf[i] = clampf(lp * env * 0.65, -1.0, 1.0)
	return _make_wav(buf)


func _gen_cozy_studio_loop() -> AudioStreamWAV:
	# Seamless 8-second cozy warm Rhodes / music-box studio loop (Cmaj9 -> Am9 -> Fmaj9 -> G6)
	var dur := 8.0
	var n := int(dur * _sample_rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var chords := [
		[261.63, 329.63, 392.00, 493.88, 587.33], # Cmaj9
		[220.00, 261.63, 329.63, 392.00, 493.88], # Am9
		[174.61, 220.00, 261.63, 329.63, 392.00], # Fmaj9
		[196.00, 246.94, 293.66, 329.63, 440.00], # G6/9
	]
	var bar_len := 2.0
	for i in range(n):
		var t := float(i) / _sample_rate
		var bar_i := mini(3, int(t / bar_len))
		var lt := t - float(bar_i) * bar_len
		var chord: Array = chords[bar_i]
		var acc := 0.0
		for ni in range(chord.size()):
			var delay := float(ni) * 0.12
			if lt >= delay:
				var tn := lt - delay
				var f := float(chord[ni])
				var env := exp(-tn * 1.45) * minf(1.0, tn * 45.0)
				acc += (sin(TAU * f * tn) * 0.72 + sin(TAU * f * 2.0 * tn) * 0.16) * env
		# Gentle crossfade edges so loop is 100% click-free
		var edge := minf(1.0, minf(t * 20.0, (dur - t) * 20.0))
		buf[i] = clampf(acc * 0.16 * edge, -1.0, 1.0)
	return _make_wav(buf, true)


func _gen_soft_thud(freq: float, dur: float, amp: float) -> AudioStreamWAV:
	var n := int(dur * _sample_rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t := float(i) / _sample_rate
		var env := exp(-t * (6.0 / dur))
		var f := freq * (1.0 - 0.35 * (t / dur))
		buf[i] = clampf(sin(TAU * f * t) * env * amp, -1.0, 1.0)
	return _make_wav(buf)


func _gen_tape_tear() -> AudioStreamWAV:
	var dur := 0.28
	var n := int(dur * _sample_rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var prev := 0.0
	for i in range(n):
		var t := float(i) / _sample_rate
		var env := sin(PI * clampf(t / dur, 0.0, 1.0)) * (0.65 + 0.35 * sin(TAU * 42.0 * t))
		var raw := rng.randf_range(-1.0, 1.0)
		var hp := raw - prev * 0.75
		prev = raw
		buf[i] = clampf(hp * env * 0.75, -1.0, 1.0)
	return _make_wav(buf)


func _gen_plastic_crinkle() -> AudioStreamWAV:
	var dur := 0.32
	var n := int(dur * _sample_rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var prev := 0.0
	for i in range(n):
		var t := float(i) / _sample_rate
		var env := exp(-t * 5.0) * (0.45 + 0.55 * absf(sin(TAU * 26.0 * t + sin(t * 70.0))))
		var raw := rng.randf_range(-1.0, 1.0)
		var hp := raw - prev * 0.82
		prev = raw
		buf[i] = clampf(hp * env * 0.72, -1.0, 1.0)
	return _make_wav(buf)


func _gen_scissor_snip() -> AudioStreamWAV:
	var dur := 0.14
	var n := int(dur * _sample_rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3141
	var prev := 0.0
	for i in range(n):
		var t := float(i) / _sample_rate
		var env := exp(-t * 28.0) * minf(1.0, t * 220.0)
		var blade := (sin(TAU * 4200.0 * t) * 0.35 + sin(TAU * 6850.0 * t) * 0.25) * exp(-t * 48.0)
		var raw := rng.randf_range(-1.0, 1.0)
		var hp := raw - prev * 0.78
		prev = raw
		buf[i] = clampf((blade + hp * 0.52) * env, -1.0, 1.0)
	return _make_wav(buf)


func _gen_chime_chord(freqs: Array, dur: float, amp: float) -> AudioStreamWAV:
	var n := int(dur * _sample_rate)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var count := maxf(1.0, float(freqs.size()))
	for i in range(n):
		var t := float(i) / _sample_rate
		var acc := 0.0
		for idx in range(freqs.size()):
			var delay := float(idx) * 0.045
			if t >= delay:
				var tn := t - delay
				var f := float(freqs[idx])
				var env := exp(-tn * (3.6 / maxf(0.15, dur - delay))) * minf(1.0, tn * 140.0)
				acc += (sin(TAU * f * tn) * 0.75 + sin(TAU * f * 2.0 * tn) * 0.20 + sin(TAU * f * 3.0 * tn) * 0.05) * env
		buf[i] = clampf((acc / sqrt(count)) * amp, -1.0, 1.0)
	return _make_wav(buf)
