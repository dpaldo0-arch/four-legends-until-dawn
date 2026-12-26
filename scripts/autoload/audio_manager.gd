extends Node
## 100% original procedural WAV synthesizer for SFX, ambience, and dynamic music.
## Zero third-party copyrighted audio required; completely offline.

var _sfx_cache: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer

var music_vol: float = 0.65
var sfx_vol: float = 0.85
var ambience_vol: float = 0.55
var _current_music: String = ""
var _sample_rate: int = 22050
var _enabled: bool = true

func _ready() -> void:
	# Disable audio playback if running under dummy headless audio driver without errors
	_music_player = AudioStreamPlayer.new()
	add_child(_music_player)
	_ambience_player = AudioStreamPlayer.new()
	add_child(_ambience_player)
	for i in range(10):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_generate_sfx_bank()
	apply_volumes(music_vol, sfx_vol, ambience_vol)

func apply_volumes(m: float, s: float, a: float) -> void:
	music_vol = clampf(m, 0.0, 1.0)
	sfx_vol = clampf(s, 0.0, 1.0)
	ambience_vol = clampf(a, 0.0, 1.0)
	if _music_player != null:
		_music_player.volume_db = linear_to_db(maxf(0.0001, music_vol * 0.45)) if music_vol > 0.01 else -80.0
	if _ambience_player != null:
		_ambience_player.volume_db = linear_to_db(maxf(0.0001, ambience_vol * 0.35)) if ambience_vol > 0.01 else -80.0

func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var pcm := PackedByteArray()
	pcm.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = clampi(int(samples[i] * 32767.0), -32767, 32767)
		pcm.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = _sample_rate
	wav.stereo = false
	wav.data = pcm
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav

func _noise_burst(dur: float, pitch_start: float, pitch_end: float, decay: float, tone_mix: float = 0.25) -> AudioStreamWAV:
	var n: int = int(float(_sample_rate) * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(pitch_start * 13.0 + dur * 999.0)
	for i in range(n):
		var t: float = float(i) / float(n)
		var env: float = exp(-t * decay)
		var freq: float = lerpf(pitch_start, pitch_end, t)
		phase += TAU * freq / float(_sample_rate)
		var noise: float = rng.randf_range(-1.0, 1.0)
		var tone: float = sin(phase)
		buf[i] = (noise * (1.0 - tone_mix) + tone * tone_mix) * env * 0.65
	return _make_wav(buf)

func _chime(freqs: Array, dur: float, wave_decay: float = 4.0) -> AudioStreamWAV:
	var n: int = int(float(_sample_rate) * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(_sample_rate)
		var frac: float = float(i) / float(n)
		var env: float = minf(1.0, frac * 25.0) * exp(-frac * wave_decay)
		var s: float = 0.0
		var step_dur: float = dur / float(maxi(1, freqs.size()))
		var idx: int = mini(freqs.size() - 1, int(t / step_dur))
		var f: float = float(freqs[idx])
		s = sin(TAU * f * t) * 0.7 + sin(TAU * f * 2.0 * t) * 0.2
		buf[i] = s * env * 0.55
	return _make_wav(buf)

func _make_music_loop(kind: String) -> AudioStreamWAV:
	var dur: float = 4.0
	var n: int = int(float(_sample_rate) * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var roots: Array[float] = [82.41, 98.00, 73.42, 87.31] # E2, G2, D2, F2 moody dark
	var tempo_hz: float = 2.0
	if kind == "menu":
		roots = [110.0, 98.0, 87.31, 82.41]
		tempo_hz = 1.0
	elif kind == "frenzy":
		roots = [82.41, 82.41, 92.50, 98.0]
		tempo_hz = 4.0
	for i in range(n):
		var t: float = float(i) / float(_sample_rate)
		var bar: int = int(t) % roots.size()
		var root: float = roots[bar]
		var beat_phase: float = fmod(t * tempo_hz, 1.0)
		var pulse: float = exp(-beat_phase * 5.0)
		var bass: float = (sin(TAU * root * t) * 0.65 + sin(TAU * root * 0.5 * t) * 0.35) * (0.45 + 0.55 * pulse)
		var arp_freq: float = root * (2.0 if int(t * tempo_hz * 2.0) % 2 == 0 else 2.5)
		var arp: float = sin(TAU * arp_freq * t) * exp(-fmod(t * tempo_hz * 2.0, 1.0) * 6.0) * 0.22
		if kind == "menu":
			arp = sin(TAU * root * 3.0 * t) * 0.08 * (0.5 + 0.5 * sin(TAU * 0.25 * t))
		var kick: float = 0.0
		if kind != "menu":
			kick = sin(TAU * lerpf(110.0, 38.0, beat_phase) * beat_phase * 0.12) * exp(-beat_phase * 14.0) * (0.35 if kind == "frenzy" else 0.18)
		var sample: float = bass * 0.32 + arp + kick
		# Soft fade seam for clickless looping
		var edge: float = minf(1.0, minf(float(i) / 400.0, float(n - 1 - i) / 400.0))
		buf[i] = sample * edge * 0.72
	return _make_wav(buf, true)

func _generate_sfx_bank() -> void:
	_sfx_cache["ak"] = _noise_burst(0.11, 240.0, 72.0, 16.0, 0.28)
	_sfx_cache["m4"] = _noise_burst(0.09, 320.0, 95.0, 18.0, 0.22)
	_sfx_cache["pistols"] = _noise_burst(0.08, 380.0, 120.0, 20.0, 0.24)
	_sfx_cache["sniper"] = _noise_burst(0.28, 190.0, 42.0, 8.5, 0.35)
	_sfx_cache["reload"] = _chime([420.0, 620.0], 0.16, 6.0)
	_sfx_cache["katana"] = _noise_burst(0.12, 950.0, 260.0, 12.0, 0.15)
	_sfx_cache["greatsword"] = _noise_burst(0.22, 180.0, 52.0, 9.0, 0.40)
	_sfx_cache["spear"] = _noise_burst(0.15, 620.0, 180.0, 11.0, 0.25)
	_sfx_cache["zombie_hit"] = _noise_burst(0.07, 180.0, 85.0, 18.0, 0.35)
	_sfx_cache["zombie_die"] = _noise_burst(0.20, 140.0, 48.0, 7.5, 0.45)
	_sfx_cache["scream"] = _chime([660.0, 880.0, 520.0], 0.42, 2.5)
	_sfx_cache["boss_roar"] = _noise_burst(0.65, 110.0, 36.0, 3.0, 0.55)
	_sfx_cache["pickup"] = _chime([523.25, 659.25, 783.99], 0.22, 4.5)
	_sfx_cache["ability"] = _chime([330.0, 493.88, 659.25], 0.28, 3.8)
	_sfx_cache["ultimate"] = _noise_burst(0.45, 220.0, 48.0, 4.0, 0.55)
	_sfx_cache["explosion"] = _noise_burst(0.38, 120.0, 28.0, 5.0, 0.40)
	_sfx_cache["switch"] = _chime([440.0, 554.37], 0.09, 9.0)
	_sfx_cache["downed"] = _chime([311.13, 233.08, 174.61], 0.48, 2.8)
	_sfx_cache["revive"] = _chime([392.0, 493.88, 587.33, 783.99], 0.42, 3.0)
	_sfx_cache["victory"] = _chime([392.0, 493.88, 587.33, 783.99, 987.77], 0.95, 2.0)
	_sfx_cache["defeat"] = _chime([261.63, 233.08, 196.00, 146.83], 0.95, 2.0)
	_sfx_cache["thunder"] = _noise_burst(0.90, 95.0, 26.0, 2.2, 0.25)
	_sfx_cache["step"] = _noise_burst(0.04, 140.0, 65.0, 22.0, 0.20)
	_sfx_cache["tank_cannon"] = _noise_burst(0.62, 135.0, 24.0, 3.2, 0.48)
	_sfx_cache["tank_mg"] = _noise_burst(0.095, 290.0, 68.0, 14.0, 0.30)
	_sfx_cache["music_menu"] = _make_music_loop("menu")
	_sfx_cache["music_battle"] = _make_music_loop("battle")
	_sfx_cache["music_frenzy"] = _make_music_loop("frenzy")
	_sfx_cache["amb_rain"] = _make_rain_loop()

func _make_rain_loop() -> AudioStreamWAV:
	var n: int = _sample_rate * 2
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var prev: float = 0.0
	for i in range(n):
		var white: float = rng.randf_range(-1.0, 1.0)
		prev = prev * 0.72 + white * 0.28
		buf[i] = prev * 0.35
	return _make_wav(buf, true)

func play_sfx(name: String, pitch_jitter: float = 0.07) -> void:
	if not _enabled or sfx_vol <= 0.01:
		return
	var stream: AudioStream = _sfx_cache.get(name, null)
	if stream == null:
		return
	for p in _players:
		if not p.playing:
			p.stream = stream
			p.volume_db = linear_to_db(maxf(0.0001, sfx_vol * 0.7))
			p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
			p.play()
			return

func play_music(kind: String) -> void:
	if kind == _current_music and _music_player.playing:
		return
	_current_music = kind
	var key: String = "music_" + kind
	var stream: AudioStream = _sfx_cache.get(key, null)
	if stream != null:
		_music_player.stream = stream
		apply_volumes(music_vol, sfx_vol, ambience_vol)
		_music_player.play()

func set_rain_ambience(active: bool) -> void:
	if active:
		if not _ambience_player.playing:
			_ambience_player.stream = _sfx_cache.get("amb_rain", null)
			apply_volumes(music_vol, sfx_vol, ambience_vol)
			_ambience_player.play()
	else:
		_ambience_player.stop()
