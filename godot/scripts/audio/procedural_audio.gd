class_name ProceduralAudio
extends RefCounted

## Pure procedural audio synthesis seam (100% generated in-engine via AudioStreamWAV).
## Zero external copyrighted audio assets; safe to run in Godot headless mode.
## All SFX and Music loops use 16-bit PCM WAV with soft attack/release envelopes
## and loop-quantized frequencies to avoid boundary clicks.

const SFX_MIX_RATE := 22050
const MUSIC_MIX_RATE := 16000
const MUSIC_LOOP_SEC := 4.0

const SFX_IDS: Array[String] = [
	"attack_sword",
	"attack_dagger",
	"attack_axe",
	"attack_heavy",
	"attack_ranged",
	"dodge",
	"jump",
	"double_jump",
	"land",
	"hit_enemy",
	"hit_crit",
	"hit_boss",
	"hit_blocked",
	"player_hurt",
	"enemy_die",
	"boss_roar",
	"boss_slam",
	"boss_attack",
	"boss_defeat",
	"torch_relight",
	"torch_extinguish",
	"torch_low",
	"pickup_cell",
	"interact",
]

const MUSIC_IDS: Array[String] = [
	"main_menu",
	"biome_1",
	"biome_2",
	"biome_3",
	"boss",
]


static func get_sfx_ids() -> Array[String]:
	return SFX_IDS.duplicate()


static func get_music_ids() -> Array[String]:
	return MUSIC_IDS.duplicate()


static func has_sfx_id(sfx_id: String) -> bool:
	return sfx_id in SFX_IDS


static func has_music_id(track_id: String) -> bool:
	return track_id in MUSIC_IDS


static func build_sfx(sfx_id: String) -> AudioStreamWAV:
	if not has_sfx_id(sfx_id):
		return null

	var rng := RandomNumberGenerator.new()
	rng.seed = hash(sfx_id)

	match sfx_id:
		"attack_sword":
			return _synth_sweep_noise(0.14, 420.0, 140.0, 0.36, 0.30, rng)
		"attack_dagger":
			return _synth_sweep_noise(0.09, 860.0, 310.0, 0.30, 0.24, rng)
		"attack_axe":
			return _synth_sweep_noise(0.22, 220.0, 62.0, 0.42, 0.30, rng)
		"attack_heavy":
			return _synth_sweep_noise(0.28, 175.0, 52.0, 0.46, 0.36, rng)
		"attack_ranged":
			return _synth_pluck_twang(0.13, 540.0, 230.0, 0.36, rng)
		"dodge":
			return _synth_sweep_noise(0.15, 290.0, 110.0, 0.14, 0.34, rng)
		"jump":
			return _synth_sweep_noise(0.10, 155.0, 295.0, 0.26, 0.08, rng)
		"double_jump":
			return _synth_sweep_noise(0.11, 240.0, 440.0, 0.26, 0.10, rng)
		"land":
			return _synth_sweep_noise(0.08, 115.0, 44.0, 0.32, 0.16, rng)
		"hit_enemy":
			return _synth_impact(0.12, 250.0, 72.0, 0.0, 0.44, 0.26, rng)
		"hit_crit":
			return _synth_impact(0.18, 320.0, 88.0, 880.0, 0.46, 0.22, rng)
		"hit_boss":
			return _synth_impact(0.20, 155.0, 46.0, 390.0, 0.50, 0.24, rng)
		"hit_blocked":
			return _synth_impact(0.10, 520.0, 460.0, 780.0, 0.34, 0.08, rng)
		"player_hurt":
			return _synth_impact(0.18, 185.0, 54.0, 128.0, 0.48, 0.26, rng)
		"enemy_die":
			return _synth_sweep_noise(0.22, 240.0, 58.0, 0.30, 0.28, rng)
		"boss_roar":
			return _synth_boss_roar(0.46, rng)
		"boss_slam":
			return _synth_impact(0.32, 118.0, 34.0, 0.0, 0.52, 0.34, rng)
		"boss_attack":
			return _synth_sweep_noise(0.20, 300.0, 88.0, 0.38, 0.30, rng)
		"boss_defeat":
			return _synth_chord_stinger(0.62, [146.83, 220.0, 293.66], 0.42)
		"torch_relight":
			return _synth_torch_relight(0.34, rng)
		"torch_extinguish":
			return _synth_sweep_noise(0.26, 260.0, 75.0, 0.14, 0.36, rng)
		"torch_low":
			return _synth_torch_low(0.22, rng)
		"pickup_cell":
			return _synth_chord_stinger(0.16, [660.0, 990.0], 0.30)
		"interact":
			return _synth_chord_stinger(0.22, [330.0, 495.0], 0.32)
	return null


static func build_music(track_id: String) -> AudioStreamWAV:
	if not has_music_id(track_id):
		return null

	var sample_count := int(MUSIC_LOOP_SEC * float(MUSIC_MIX_RATE))
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)

	var drone_freqs: Array[float] = []
	var pattern: Array[float] = []
	var pulse_hz := 2.0
	var drive := 0.0

	match track_id:
		"main_menu":
			# D minor atmospheric drone + sparse gothic bell motif
			drone_freqs = [73.5, 110.0, 174.5]
			pattern = [293.75, 0.0, 349.25, 0.0, 329.5, 0.0, 220.0, 0.0]
			pulse_hz = 1.0
			drive = 0.08
		"biome_1":
			# Ngục Tối: cold dungeon pulse in D minor
			drone_freqs = [73.5, 110.0, 146.75]
			pattern = [293.75, 220.0, 261.5, 220.0, 349.25, 220.0, 329.5, 220.0]
			pulse_hz = 2.0
			drive = 0.16
		"biome_2":
			# Hầm Mộ Tro Tàn: melancholic C minor catacombs
			drone_freqs = [65.5, 98.0, 155.5]
			pattern = [261.5, 0.0, 311.0, 293.75, 261.5, 0.0, 196.0, 233.0]
			pulse_hz = 2.0
			drive = 0.14
		"biome_3":
			# Thánh Điện Lò Ngục: intense E Phrygian infernal sanctum
			drone_freqs = [82.5, 123.5, 165.0]
			pattern = [329.5, 349.25, 329.5, 247.0, 392.0, 349.25, 329.5, 293.75]
			pulse_hz = 4.0
			drive = 0.22
		"boss":
			# Boss theme: driving rhythmic ostinato in D Phrygian/tritone
			drone_freqs = [73.5, 110.0, 155.5]
			pattern = [146.75, 146.75, 220.0, 155.5, 146.75, 146.75, 233.0, 207.75]
			pulse_hz = 4.0
			drive = 0.30

	var step_dur := MUSIC_LOOP_SEC / float(maxi(1, pattern.size()))
	var inv_sr := 1.0 / float(MUSIC_MIX_RATE)
	var d0 := _quantize_loop_freq(drone_freqs[0])
	var d1 := _quantize_loop_freq(drone_freqs[1])
	var d2 := _quantize_loop_freq(drone_freqs[2])

	for i in range(sample_count):
		var t := float(i) * inv_sr
		# Seamless continuous drone pad
		var pad := 0.42 * sin(TAU * d0 * t) + 0.28 * sin(TAU * d1 * t) + 0.18 * sin(TAU * d2 * t)
		# Subtle breathing modulation (quantized to loop period)
		var lfo := 0.80 + 0.20 * sin(TAU * 0.5 * t)
		var sample := pad * lfo * 0.32

		# Rhythmic pulse
		var pulse_phase := fmod(t * pulse_hz, 1.0)
		var pulse_env := exp(-pulse_phase * 7.5)
		sample += sin(TAU * d0 * 2.0 * t) * pulse_env * drive

		# Melodic step / ostinato
		var step_idx := mini(pattern.size() - 1, int(t / step_dur))
		var note_f := pattern[step_idx]
		if note_f > 0.0:
			var local_t := t - float(step_idx) * step_dur
			var env := minf(1.0, local_t / 0.015) * exp(-local_t * (6.5 if track_id == "boss" else 4.5))
			var qf := _quantize_loop_freq(note_f)
			var tone := sin(TAU * qf * t) + 0.30 * sin(TAU * qf * 2.0 * t)
			sample += tone * env * (0.20 if track_id == "boss" else 0.14)

		sample = clampf(sample, -0.92, 0.92)
		bytes.encode_s16(i * 2, clampi(int(sample * 32767.0), -32768, 32767))

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MUSIC_MIX_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = sample_count
	wav.data = bytes
	return wav


static func _quantize_loop_freq(freq: float) -> float:
	return maxf(1.0 / MUSIC_LOOP_SEC, roundf(freq * MUSIC_LOOP_SEC) / MUSIC_LOOP_SEC)


static func _make_sfx_wav(sample_count: int, bytes: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SFX_MIX_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.data = bytes
	wav.loop_end = sample_count
	return wav


static func _synth_sweep_noise(duration: float, f_start: float, f_end: float, tone_amp: float, noise_amp: float, rng: RandomNumberGenerator) -> AudioStreamWAV:
	var n := maxi(64, int(duration * float(SFX_MIX_RATE)))
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var phase := 0.0
	var lp := 0.0
	var dt := 1.0 / float(SFX_MIX_RATE)
	var attack_s := minf(0.008, duration * 0.15)

	for i in range(n):
		var t := float(i) * dt
		var u := float(i) / float(n)
		var env := minf(1.0, t / maxf(0.001, attack_s)) * pow(1.0 - u, 1.45)
		var freq := lerpf(f_start, f_end, u)
		phase += TAU * freq * dt
		var raw_noise := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, raw_noise, 0.35)
		var sample := (sin(phase) * tone_amp + lp * noise_amp) * env
		sample = clampf(sample, -0.95, 0.95)
		bytes.encode_s16(i * 2, clampi(int(sample * 32767.0), -32768, 32767))

	return _make_sfx_wav(n, bytes)


static func _synth_impact(duration: float, f_start: float, f_end: float, metallic_hz: float, tone_amp: float, noise_amp: float, rng: RandomNumberGenerator) -> AudioStreamWAV:
	var n := maxi(64, int(duration * float(SFX_MIX_RATE)))
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var phase := 0.0
	var dt := 1.0 / float(SFX_MIX_RATE)
	var lp := 0.0

	for i in range(n):
		var t := float(i) * dt
		var u := float(i) / float(n)
		var body_env := minf(1.0, t / 0.004) * exp(-u * 5.2)
		var snap_env := exp(-u * 16.0)
		var freq := lerpf(f_start, f_end, minf(1.0, u * 1.8))
		phase += TAU * freq * dt
		var body := (sin(phase) + 0.35 * sin(phase * 2.0)) * tone_amp * body_env
		var ring := 0.0
		if metallic_hz > 0.0:
			ring = (sin(TAU * metallic_hz * t) + 0.5 * sin(TAU * metallic_hz * 1.48 * t)) * 0.22 * exp(-u * 6.5)
		var raw := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, raw, 0.5)
		var sample := clampf(body + ring + lp * noise_amp * snap_env, -0.95, 0.95)
		bytes.encode_s16(i * 2, clampi(int(sample * 32767.0), -32768, 32767))

	return _make_sfx_wav(n, bytes)


static func _synth_pluck_twang(duration: float, f_start: float, f_end: float, amp: float, rng: RandomNumberGenerator) -> AudioStreamWAV:
	var n := maxi(64, int(duration * float(SFX_MIX_RATE)))
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var phase := 0.0
	var dt := 1.0 / float(SFX_MIX_RATE)

	for i in range(n):
		var t := float(i) * dt
		var u := float(i) / float(n)
		var env := minf(1.0, t / 0.003) * exp(-u * 6.0)
		var freq := lerpf(f_start, f_end, minf(1.0, u * 2.2))
		phase += TAU * freq * dt
		var harmonic := sin(phase) + 0.45 * sin(phase * 2.0) + 0.2 * sin(phase * 3.0)
		var click := rng.randf_range(-1.0, 1.0) * exp(-u * 22.0) * 0.25
		var sample := clampf(harmonic * 0.6 * amp * env + click, -0.95, 0.95)
		bytes.encode_s16(i * 2, clampi(int(sample * 32767.0), -32768, 32767))

	return _make_sfx_wav(n, bytes)


static func _synth_boss_roar(duration: float, rng: RandomNumberGenerator) -> AudioStreamWAV:
	var n := maxi(64, int(duration * float(SFX_MIX_RATE)))
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var phase := 0.0
	var dt := 1.0 / float(SFX_MIX_RATE)
	var lp := 0.0

	for i in range(n):
		var t := float(i) * dt
		var u := float(i) / float(n)
		var env := minf(1.0, t / 0.035) * pow(1.0 - u, 1.1)
		var freq := lerpf(98.0, 44.0, u)
		phase += TAU * freq * dt
		var growl := sin(phase) + 0.55 * sin(phase * 1.5) + 0.35 * sin(phase * 2.02)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.18)
		var sample := clampf((growl * 0.32 + lp * 0.26) * env, -0.95, 0.95)
		bytes.encode_s16(i * 2, clampi(int(sample * 32767.0), -32768, 32767))

	return _make_sfx_wav(n, bytes)


static func _synth_torch_relight(duration: float, rng: RandomNumberGenerator) -> AudioStreamWAV:
	var n := maxi(64, int(duration * float(SFX_MIX_RATE)))
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var dt := 1.0 / float(SFX_MIX_RATE)
	var lp := 0.0

	for i in range(n):
		var t := float(i) * dt
		var u := float(i) / float(n)
		var env := minf(1.0, t / 0.025) * pow(1.0 - u, 1.3)
		var flame_whoosh := lerpf(lp, rng.randf_range(-1.0, 1.0), 0.28)
		lp = flame_whoosh
		var crackle := (1.0 if rng.randf() > 0.975 else 0.0) * rng.randf_range(-0.4, 0.4)
		var shimmer := (sin(TAU * 440.0 * t) + 0.6 * sin(TAU * 660.0 * t)) * 0.18 * exp(-u * 3.5)
		var sample := clampf((flame_whoosh * 0.26 + crackle) * env + shimmer, -0.95, 0.95)
		bytes.encode_s16(i * 2, clampi(int(sample * 32767.0), -32768, 32767))

	return _make_sfx_wav(n, bytes)


static func _synth_torch_low(duration: float, rng: RandomNumberGenerator) -> AudioStreamWAV:
	var n := maxi(64, int(duration * float(SFX_MIX_RATE)))
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var dt := 1.0 / float(SFX_MIX_RATE)

	for i in range(n):
		var t := float(i) * dt
		var u := float(i) / float(n)
		var pulse1 := exp(-pow((u - 0.15) * 10.0, 2.0))
		var pulse2 := exp(-pow((u - 0.62) * 10.0, 2.0))
		var env := pulse1 + pulse2 * 0.85
		var tone := sin(TAU * 310.0 * t) * 0.24 + rng.randf_range(-1.0, 1.0) * 0.12
		var sample := clampf(tone * env, -0.95, 0.95)
		bytes.encode_s16(i * 2, clampi(int(sample * 32767.0), -32768, 32767))

	return _make_sfx_wav(n, bytes)


static func _synth_chord_stinger(duration: float, freqs: Array[float], amp: float) -> AudioStreamWAV:
	var n := maxi(64, int(duration * float(SFX_MIX_RATE)))
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var dt := 1.0 / float(SFX_MIX_RATE)
	var norm := 1.0 / float(maxi(1, freqs.size()))

	for i in range(n):
		var t := float(i) * dt
		var u := float(i) / float(n)
		var env := minf(1.0, t / 0.008) * exp(-u * 4.5)
		var acc := 0.0
		for f in freqs:
			acc += sin(TAU * f * t)
		var sample := clampf(acc * norm * amp * env, -0.95, 0.95)
		bytes.encode_s16(i * 2, clampi(int(sample * 32767.0), -32768, 32767))

	return _make_sfx_wav(n, bytes)
