## audio_manager.gd
## Generates all game audio procedurally (no external audio files needed).
## Add as an AutoLoad singleton named "AudioManager", OR instantiate once from Main.
extends Node

# ──────────────────────────────────────────────
#  Internal helpers
# ──────────────────────────────────────────────

## Build a raw PCM WAV AudioStreamWAV from an array of float samples [-1, 1].
func _build_wav(samples: PackedFloat32Array, sample_rate: int = 22050) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.stereo = false
	wav.mix_rate = sample_rate
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := int(clamp(samples[i], -1.0, 1.0) * 32767.0)
		bytes[i * 2]     = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	wav.data = bytes
	return wav

## ADSR envelope helper – returns a float [0,1] for sample index i.
func _adsr(i: int, total: int, a_frac: float, d_frac: float, s_level: float, r_frac: float) -> float:
	var t := float(i) / float(total)
	var a_end := a_frac
	var d_end := a_frac + d_frac
	var r_start := 1.0 - r_frac
	if t < a_end:
		return t / a_frac
	elif t < d_end:
		return lerp(1.0, s_level, (t - a_end) / d_frac)
	elif t < r_start:
		return s_level
	else:
		return s_level * (1.0 - (t - r_start) / r_frac)

# ──────────────────────────────────────────────
#  Sound generators
# ──────────────────────────────────────────────

func _gen_whack() -> AudioStreamWAV:
	var sr := 22050
	var dur_s := 0.18
	var n := int(sr * dur_s)
	var samples := PackedFloat32Array()
	samples.resize(n)
	for i in range(n):
		var t := float(i) / sr
		# Thwack transient: pitched noise burst + low thud
		var noise := randf_range(-1.0, 1.0)
		var thud  := sin(2.0 * PI * 80.0 * t) * exp(-t * 30.0)
		var crack := noise * exp(-t * 40.0)
		var env   := _adsr(i, n, 0.01, 0.2, 0.0, 0.3)
		samples[i] = (thud * 0.7 + crack * 0.5) * env
	return _build_wav(samples, sr)

func _gen_pop_up() -> AudioStreamWAV:
	var sr := 22050
	var dur_s := 0.15
	var n := int(sr * dur_s)
	var samples := PackedFloat32Array()
	samples.resize(n)
	for i in range(n):
		var t: float = float(i) / float(sr)
		# Rising chirp
		var freq: float = lerp(200.0, 600.0, float(i) / float(n))
		var env: float = _adsr(i, n, 0.05, 0.1, 0.6, 0.3)
		samples[i] = sin(2.0 * PI * freq * t) * env * 0.45
	return _build_wav(samples, sr)

func _gen_countdown_tick() -> AudioStreamWAV:
	var sr := 22050
	var dur_s := 0.1
	var n := int(sr * dur_s)
	var samples := PackedFloat32Array()
	samples.resize(n)
	for i in range(n):
		var t := float(i) / sr
		var env := exp(-t * 40.0)
		samples[i] = sin(2.0 * PI * 880.0 * t) * env * 0.5
	return _build_wav(samples, sr)

func _gen_go_sound() -> AudioStreamWAV:
	# A short ascending three-tone fanfare
	var sr := 22050
	var dur_s := 0.4
	var n := int(sr * dur_s)
	var samples := PackedFloat32Array()
	samples.resize(n)
	var freqs := [523.25, 659.25, 783.99]  # C5, E5, G5
	for i in range(n):
		var t := float(i) / sr
		# Pick which chord note segment we are in
		var seg := int(float(i) / n * 3)
		var freq: float = freqs[clamp(seg, 0, 2)]
		var local_t := fmod(t, dur_s / 3.0)
		var env := exp(-local_t * 8.0)
		samples[i] = sin(2.0 * PI * freq * t) * env * 0.45
	return _build_wav(samples, sr)

func _gen_game_over() -> AudioStreamWAV:
	# Happy ascending fanfare: C5 → E5 → G5 → C6 arpeggio + final chord bloom
	var sr := 22050
	var dur_s := 1.2
	var n := int(sr * dur_s)
	var samples := PackedFloat32Array()
	samples.resize(n)
	# Four note segments: C5, E5, G5, then C6 held
	var note_freqs: Array = [523.25, 659.25, 783.99, 1046.50]
	var seg_dur: float = dur_s / 5.0   # first 4 segments = one note each, last = chord bloom
	for i in range(n):
		var t: float = float(i) / float(sr)
		var seg: int = int(t / seg_dur)
		var local_t: float = fmod(t, seg_dur)
		var val: float = 0.0
		if seg < 4:
			# Single arpeggio note – square wave with snappy envelope
			var freq: float = note_freqs[seg]
			var env: float = clamp(local_t / 0.01, 0.0, 1.0) * exp(-local_t * 6.0)
			var phase: float = fmod(local_t * freq, 1.0)
			val = (1.0 if phase < 0.5 else -1.0) * env * 0.3
		else:
			# Final bloom – C major chord (C5 + E5 + G5) fading out
			var env: float = exp(-local_t * 3.0) * 0.25
			var p1: float = fmod(local_t * 523.25, 1.0)
			var p2: float = fmod(local_t * 659.25, 1.0)
			var p3: float = fmod(local_t * 783.99, 1.0)
			val = ((1.0 if p1 < 0.5 else -1.0) + (1.0 if p2 < 0.5 else -1.0) + (1.0 if p3 < 0.5 else -1.0)) * env / 3.0
		samples[i] = val
	return _build_wav(samples, sr)

func _gen_miss() -> AudioStreamWAV:
	var sr := 22050
	var dur_s := 0.12
	var n := int(sr * dur_s)
	var samples := PackedFloat32Array()
	samples.resize(n)
	for i in range(n):
		var t: float = float(i) / float(sr)
		var freq: float = lerp(300.0, 120.0, float(i) / float(n))
		var env: float = exp(-t * 25.0)
		samples[i] = sin(2.0 * PI * freq * t) * env * 0.3
	return _build_wav(samples, sr)

# ──────────────────────────────────────────────
#  BGM Generator – Simple looping chiptune
# ──────────────────────────────────────────────

func _gen_bgm() -> AudioStreamWAV:
	var sr := 22050
	var bpm := 140.0
	var beat := 60.0 / bpm          # seconds per beat
	# 16-beat melody pattern (note frequencies, 0 = rest)
	var melody := [
		523.25, 587.33, 659.25, 523.25,   # C E E C
		587.33, 523.25,   0.0, 659.25,    # E C - E
		698.46, 783.99, 880.00, 698.46,   # F G A F
		783.99, 659.25,   0.0,   0.0      # G E - -
	]
	var bass := [
		130.81,   0.0, 130.81,   0.0,     # C - C -
		164.81,   0.0, 164.81,   0.0,     # E - E -
		174.61,   0.0, 174.61,   0.0,     # F - F -
		196.00,   0.0, 196.00,   0.0      # G - G -
	]
	var num_beats := melody.size()
	var dur_s := beat * num_beats
	var n := int(sr * dur_s)
	var samples := PackedFloat32Array()
	samples.resize(n)

	for i in range(n):
		var t: float = float(i) / float(sr)
		var beat_idx: int = int(t / beat) % num_beats
		var local_t: float = fmod(t, beat)

		# Melody – square wave with short attack/decay
		var mel_freq: float = melody[beat_idx]
		var mel_val := 0.0
		if mel_freq > 0.0:
			var mel_env: float = clamp(local_t / 0.01, 0.0, 1.0) * clamp((beat - local_t) / (beat * 0.25), 0.0, 1.0)
			var mel_phase: float = fmod(local_t * mel_freq, 1.0)
			mel_val = (1.0 if mel_phase < 0.5 else -1.0) * mel_env * 0.18

		# Bass – triangle wave
		var bas_freq: float = bass[beat_idx]
		var bas_val := 0.0
		if bas_freq > 0.0:
			var bas_env: float = clamp(local_t / 0.01, 0.0, 1.0) * clamp((beat - local_t) / (beat * 0.4), 0.0, 1.0)
			var bas_phase: float = fmod(local_t * bas_freq, 1.0)
			var tri: float = abs(bas_phase * 2.0 - 1.0) * 2.0 - 1.0
			bas_val = tri * bas_env * 0.12

		# Percussion on beats 0, 2
		var perc_val := 0.0
		if beat_idx % 2 == 0 and local_t < 0.04:
			perc_val = float(randf_range(-1.0, 1.0)) * float(exp(-local_t * 80.0)) * 0.25

		samples[i] = clamp(mel_val + bas_val + perc_val, -1.0, 1.0)

	var wav := _build_wav(samples, sr)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n - 1
	return wav

# ──────────────────────────────────────────────
#  Public AudioStreamPlayers
# ──────────────────────────────────────────────

var player_bgm: AudioStreamPlayer
var player_whack: AudioStreamPlayer
var player_pop: AudioStreamPlayer
var player_tick: AudioStreamPlayer
var player_go: AudioStreamPlayer
var player_game_over: AudioStreamPlayer
var player_miss: AudioStreamPlayer

func _ready():
	# Build all streams once
	var stream_bgm       := _gen_bgm()
	var stream_whack     := _gen_whack()
	var stream_pop       := _gen_pop_up()
	var stream_tick      := _gen_countdown_tick()
	var stream_go        := _gen_go_sound()
	var stream_game_over := _gen_game_over()
	var stream_miss      := _gen_miss()

	player_bgm = _make_player(stream_bgm, -8.0)
	player_bgm.autoplay = false   # started explicitly

	player_whack     = _make_player(stream_whack, 0.0)
	player_pop       = _make_player(stream_pop, -2.0)
	player_tick      = _make_player(stream_tick, -4.0)
	player_go        = _make_player(stream_go, -2.0)
	player_game_over = _make_player(stream_game_over, 0.0)
	player_miss      = _make_player(stream_miss, -6.0)

func _make_player(stream: AudioStream, volume_db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = volume_db
	add_child(p)
	return p

# ──────────────────────────────────────────────
#  Convenience API
# ──────────────────────────────────────────────

var bgm_enabled: bool = true
var sfx_enabled: bool = true

func play_bgm():
	if bgm_enabled and not player_bgm.playing:
		player_bgm.play()

func stop_bgm():
	player_bgm.stop()

func play_whack():
	if not sfx_enabled: return
	player_whack.stop()
	player_whack.play()

func play_pop():
	if not sfx_enabled: return
	player_pop.stop()
	player_pop.play()

func play_tick():
	if not sfx_enabled: return
	player_tick.stop()
	player_tick.play()

func play_go():
	if not sfx_enabled: return
	player_go.stop()
	player_go.play()

func play_game_over():
	stop_bgm()
	if not sfx_enabled: return
	player_game_over.stop()
	player_game_over.play()

func play_miss():
	if not sfx_enabled: return
	player_miss.stop()
	player_miss.play()

# ──────────────────────────────────────────────
#  Toggle API (returns new state as bool)
# ──────────────────────────────────────────────

func toggle_bgm() -> bool:
	bgm_enabled = !bgm_enabled
	if not bgm_enabled:
		stop_bgm()
	return bgm_enabled

func toggle_sfx() -> bool:
	sfx_enabled = !sfx_enabled
	return sfx_enabled
