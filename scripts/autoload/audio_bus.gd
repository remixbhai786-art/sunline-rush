extends Node
## Procedural stereo audio bus, warm tactile SFX, and adaptive sunlit lo-fi music loop.
## Zero external assets required; all waves synthesized with soft-knee limiting for zero clipping.

const SAMPLE_RATE := 24000
const POOL_SIZE := 10
const BPM := 126.0
const BEAT_SEC := 60.0 / BPM
const LOOP_BEATS := 16  # 4-bar sunlit chord loop (~7.619s seamless modular overlap)
const UNDUCK_CUTOFF_HZ := 18000.0
const DUCK_CUTOFF_HZ := 820.0
const DUCK_GAIN_DB := -11.0
const DUCK_DOWN_SEC := 0.26
const DUCK_UP_SEC := 0.36

## Bright C-major/Lydian pentatonic offsets for coin combo pitch climb (capped to stay silky).
const COIN_COMBO_SEMITONES: Array[int] = [0, 2, 4, 7, 9, 12, 14, 16]

var _sfx_bus_idx: int = -1
var _music_duck_idx: int = -1
var _music_bus_idx: int = -1
var _duck_lpf_idx: int = -1
var _duck_lpf: AudioEffectLowPassFilter

var _streams: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer
var _pool_cursor: int = 0

var _is_ducked: bool = false
var _duck_blend: float = 0.0  # 0.0 = open/clear, 1.0 = ducked/warm low-pass
var _duck_tween: Tween
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 0x51A9E126
	_setup_buses()
	_synthesize_all()
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_sfx_pool.append(p)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = &"Music"
	_music_player.stream = _streams["ambient_groove"]
	_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music_player)
	apply_settings()
	SaveStore.changed.connect(apply_settings)


func _exit_tree() -> void:
	if _duck_tween and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = null
	if _music_player:
		_music_player.stop()
		_music_player.stream = null
	for p in _sfx_pool:
		p.stop()
		p.stream = null
	_duck_lpf = null


func _ensure_bus(bus_name: StringName, send_to: StringName) -> int:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, send_to)
	return idx


func _setup_buses() -> void:
	# Dedicated MusicDuck bus sits between Music and Master so ducking never overwrites user slider.
	_sfx_bus_idx = _ensure_bus(&"SFX", &"Master")
	_music_duck_idx = _ensure_bus(&"MusicDuck", &"Master")
	_music_bus_idx = _ensure_bus(&"Music", &"MusicDuck")

	# Safety limiter on Master (-1 dBTP ceiling) guards against stacked peaks.
	var has_limiter := false
	for e in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, e) is AudioEffectHardLimiter:
			has_limiter = true
			break
	if not has_limiter:
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -1.0
		limiter.pre_gain_db = 0.0
		limiter.release = 0.12
		AudioServer.add_bus_effect(0, limiter)

	# Low-pass filter on MusicDuck for silky muffled pause / game-over bed.
	_duck_lpf_idx = -1
	for e in AudioServer.get_bus_effect_count(_music_duck_idx):
		var fx := AudioServer.get_bus_effect(_music_duck_idx, e)
		if fx is AudioEffectLowPassFilter:
			_duck_lpf = fx as AudioEffectLowPassFilter
			_duck_lpf_idx = e
			break
	if _duck_lpf_idx == -1:
		_duck_lpf = AudioEffectLowPassFilter.new()
		_duck_lpf.cutoff_hz = UNDUCK_CUTOFF_HZ
		_duck_lpf.resonance = 0.55
		_duck_lpf.db = AudioEffectFilter.FILTER_12DB
		AudioServer.add_bus_effect(_music_duck_idx, _duck_lpf)
		_duck_lpf_idx = AudioServer.get_bus_effect_count(_music_duck_idx) - 1
	AudioServer.set_bus_effect_enabled(_music_duck_idx, _duck_lpf_idx, false)
	_apply_duck_state(0.0)


func apply_settings() -> void:
	var muted := bool(SaveStore.get_setting("muted", false))
	var master := clampf(float(SaveStore.get_setting("master_volume", 0.85)), 0.0, 1.0)
	var sfx := clampf(float(SaveStore.get_setting("sfx_volume", 0.90)), 0.0, 1.0)
	var music := clampf(float(SaveStore.get_setting("music_volume", 0.55)), 0.0, 1.0)

	# Square 0..1 sliders for natural perceptual travel; mute cleanly at zero to avoid -inf dB.
	AudioServer.set_bus_mute(0, muted or master <= 0.0001)
	if master > 0.0001:
		AudioServer.set_bus_volume_linear(0, master * master)

	if _sfx_bus_idx != -1:
		AudioServer.set_bus_mute(_sfx_bus_idx, sfx <= 0.0001)
		if sfx > 0.0001:
			AudioServer.set_bus_volume_linear(_sfx_bus_idx, sfx * sfx)

	if _music_bus_idx != -1:
		AudioServer.set_bus_mute(_music_bus_idx, music <= 0.0001)
		if music > 0.0001:
			AudioServer.set_bus_volume_linear(_music_bus_idx, music * music)


func start_music() -> void:
	if _music_player and not _music_player.playing:
		_music_player.play()


func set_ducked(ducked: bool) -> void:
	if _is_ducked == ducked:
		return
	_is_ducked = ducked
	if _music_duck_idx == -1 or _duck_lpf_idx == -1:
		return
	if _duck_tween and _duck_tween.is_valid():
		_duck_tween.kill()
	AudioServer.set_bus_effect_enabled(_music_duck_idx, _duck_lpf_idx, true)
	var target := 1.0 if ducked else 0.0
	var dur := DUCK_DOWN_SEC if ducked else DUCK_UP_SEC
	_duck_tween = create_tween()
	_duck_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_duck_tween.set_trans(Tween.TRANS_SINE if ducked else Tween.TRANS_CUBIC)
	_duck_tween.set_ease(Tween.EASE_OUT)
	_duck_tween.tween_method(_apply_duck_state, _duck_blend, target, dur)
	if not ducked:
		_duck_tween.tween_callback(_disable_duck_filter_if_open)


func _apply_duck_state(blend: float) -> void:
	_duck_blend = clampf(blend, 0.0, 1.0)
	if _music_duck_idx != -1:
		AudioServer.set_bus_volume_db(_music_duck_idx, lerpf(0.0, DUCK_GAIN_DB, _duck_blend))
	if _duck_lpf:
		# Log-frequency sweep sounds even across octaves.
		var log_hz := lerpf(log(UNDUCK_CUTOFF_HZ), log(DUCK_CUTOFF_HZ), _duck_blend)
		_duck_lpf.cutoff_hz = clampf(exp(log_hz), 120.0, 20000.0)


func _disable_duck_filter_if_open() -> void:
	if not _is_ducked and _music_duck_idx != -1 and _duck_lpf_idx != -1:
		AudioServer.set_bus_effect_enabled(_music_duck_idx, _duck_lpf_idx, false)


func _acquire_player() -> AudioStreamPlayer:
	if _sfx_pool.is_empty():
		return null
	for i in _sfx_pool.size():
		var idx := (_pool_cursor + i) % _sfx_pool.size()
		var candidate := _sfx_pool[idx]
		if not candidate.playing:
			_pool_cursor = (idx + 1) % _sfx_pool.size()
			return candidate
	# All voices busy: steal oldest slot in round-robin order.
	var p := _sfx_pool[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % _sfx_pool.size()
	return p


func play(sfx_name: String, pitch_jitter: float = 0.04) -> void:
	if not _streams.has(sfx_name):
		return
	var p := _acquire_player()
	if p == null:
		return
	p.stream = _streams[sfx_name]
	p.volume_db = 0.0
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()


func play_coin(combo_step: int = 0) -> void:
	if not _streams.has("coin"):
		return
	var p := _acquire_player()
	if p == null:
		return
	var step := clampi(combo_step, 0, COIN_COMBO_SEMITONES.size() - 1)
	var semi := COIN_COMBO_SEMITONES[step]
	var pitch := pow(2.0, float(semi) / 12.0) * (1.0 + randf_range(-0.006, 0.006))
	# Trim high-pitched combo steps gently to keep 2-3 kHz sparkle silky on the ear.
	var high_trim_db := -0.22 * float(step)
	p.stream = _streams["coin"]
	p.volume_db = high_trim_db
	p.pitch_scale = pitch
	p.play()


func _synthesize_all() -> void:
	# Preserved UI & core SFX names
	_streams["click"] = _make_soft_click()
	_streams["tab"] = _make_tab_tick()
	_streams["launch"] = _make_launch_shimmer()
	_streams["whoosh"] = _make_whoosh()
	_streams["coin"] = _make_coin_chime()
	_streams["upgrade"] = _make_upgrade_arp()
	_streams["error"] = _make_soft_error()

	# Gameplay SFX suite
	_streams["jump"] = _make_jump()
	_streams["land"] = _make_land()
	_streams["roll"] = _make_roll()
	_streams["near_miss"] = _make_near_miss()
	_streams["powerup"] = _make_powerup()
	_streams["board_on"] = _make_board_on()
	_streams["shield_break"] = _make_shield_break()
	_streams["stumble"] = _make_stumble()
	_streams["whistle"] = _make_whistle()
	_streams["gameover"] = _make_gameover()

	# Sunlit 126 BPM adaptive lo-fi groove
	_streams["ambient_groove"] = _make_ambient_loop()


# --- DSP helpers ---

func _soft_limit(x: float, knee: float = 0.65) -> float:
	# Linear below knee for pure quiet transients; smooth tanh compression above knee.
	var ax := absf(x)
	if ax <= knee:
		return x
	var headroom := 1.0 - knee
	var compressed := knee + tanh((ax - knee) / headroom) * headroom
	return compressed if x >= 0.0 else -compressed


func _apply_edges(left: PackedFloat32Array, right: PackedFloat32Array, fade_in_ms: float, fade_out_ms: float) -> void:
	var n := left.size()
	var fi := mini(n, maxi(1, int(SAMPLE_RATE * fade_in_ms * 0.001)))
	var fo := mini(n, maxi(1, int(SAMPLE_RATE * fade_out_ms * 0.001)))
	for i in fi:
		var g := float(i) / float(fi)
		g = g * g * (3.0 - 2.0 * g)
		left[i] *= g
		right[i] *= g
	for i in fo:
		var idx := n - 1 - i
		var g := float(i) / float(fo)
		g = g * g * (3.0 - 2.0 * g)
		left[idx] *= g
		right[idx] *= g


func _make_wav_stereo(
	left: PackedFloat32Array,
	right: PackedFloat32Array,
	loop: bool = false,
	target_peak: float = 0.0,
	soft_drive: float = 1.0
) -> AudioStreamWAV:
	var n := left.size()
	if soft_drive != 1.0:
		for i in n:
			left[i] *= soft_drive
			right[i] *= soft_drive
	var max_abs := 0.0
	for i in n:
		left[i] = _soft_limit(left[i])
		right[i] = _soft_limit(right[i])
		var a := maxf(absf(left[i]), absf(right[i]))
		if a > max_abs:
			max_abs = a
	var scale := 1.0
	if target_peak > 0.0 and max_abs > 0.0001:
		scale = target_peak / max_abs

	var bytes := PackedByteArray()
	bytes.resize(n * 4)
	for i in n:
		var l := int(roundf(clampf(left[i] * scale, -1.0, 1.0) * 32767.0))
		var r := int(roundf(clampf(right[i] * scale, -1.0, 1.0) * 32767.0))
		var off := i * 4
		bytes.encode_s16(off, l)
		bytes.encode_s16(off + 2, r)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = true
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav


func _add_stereo_delay(left: PackedFloat32Array, right: PackedFloat32Array, delay_ms: float, feedback: float, wet: float, wrap: bool = false) -> void:
	var n := left.size()
	var d_l := int(SAMPLE_RATE * delay_ms * 0.001)
	if d_l <= 0 or d_l >= n:
		return
	var d_r := mini(n - 1, int(float(d_l) * 1.18))
	var dry_l := left.duplicate()
	var dry_r := right.duplicate()
	# Two damped cross-fed echoes from dry snapshots (zero runaway, exact wrap when looping).
	var tap_gain := wet
	for tap in 2:
		var off_l := (d_l * (tap + 1)) % n if wrap else d_l * (tap + 1)
		var off_r := (d_r * (tap + 1)) % n if wrap else d_r * (tap + 1)
		if not wrap and off_l >= n and off_r >= n:
			break
		var src_l_arr: PackedFloat32Array = dry_r if (tap % 2 == 0) else dry_l
		var src_r_arr: PackedFloat32Array = dry_l if (tap % 2 == 0) else dry_r
		var alpha := 0.44 if tap == 0 else 0.30
		var inv_a := 1.0 - alpha
		var lp_l := 0.0
		var lp_r := 0.0
		if wrap:
			for k in 96:
				var wi := (n - 96 + k) % n
				lp_l = lp_l * inv_a + src_l_arr[(wi - off_l + n) % n] * alpha
				lp_r = lp_r * inv_a + src_r_arr[(wi - off_r + n) % n] * alpha
		for i in n:
			if wrap:
				var li := i - off_l
				if li < 0:
					li += n
				var ri := i - off_r
				if ri < 0:
					ri += n
				lp_l = lp_l * inv_a + src_l_arr[li] * alpha
				lp_r = lp_r * inv_a + src_r_arr[ri] * alpha
				left[i] += lp_l * tap_gain
				right[i] += lp_r * tap_gain
			else:
				if i >= off_l:
					lp_l = lp_l * inv_a + src_l_arr[i - off_l] * alpha
					left[i] += lp_l * tap_gain
				if i >= off_r:
					lp_r = lp_r * inv_a + src_r_arr[i - off_r] * alpha
					right[i] += lp_r * tap_gain
		tap_gain *= feedback


func _alloc_stereo(dur: float) -> Array:
	var n := maxi(16, int(roundf(dur * float(SAMPLE_RATE))))
	var l := PackedFloat32Array()
	var r := PackedFloat32Array()
	l.resize(n)
	r.resize(n)
	return [l, r, n]


func _pan_gains(pan: float) -> Vector2:
	# Equal-power stereo panner (-1 left .. +1 right).
	var angle := (clampf(pan, -1.0, 1.0) + 1.0) * 0.25 * PI
	return Vector2(cos(angle), sin(angle))


func _add_rhodes_note(
	left: PackedFloat32Array,
	right: PackedFloat32Array,
	start_idx: int,
	freq: float,
	dur: float,
	amp: float,
	pan: float,
	tine_amt: float,
	wrap: bool
) -> void:
	var n := left.size()
	var len_n := int(roundf(dur * float(SAMPLE_RATE)))
	var pg := _pan_gains(pan)
	var amp_l := amp * pg.x
	var amp_r := amp * pg.y
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	var dp1 := TAU * freq * inv_sr
	var c1 := cos(dp1)
	var s1 := sin(dp1)
	var dp_t := dp1 * 3.004  # tiny organic stretch for glossy Rhodes bell tine
	var ct := cos(dp_t)
	var st := sin(dp_t)
	var r1 := 1.0
	var i1 := 0.0
	var rt := 1.0
	var it := 0.0
	var atk_n := maxi(1, int(0.011 * float(SAMPLE_RATE)))
	var inv_atk := 1.0 / float(atk_n)
	var rel_n := mini(len_n, maxi(1, int(0.018 * float(SAMPLE_RATE))))
	var inv_rel := 1.0 / float(rel_n)
	var rel_start := len_n - rel_n
	var decay_mul := exp(-3.4 * inv_sr / maxf(dur, 0.1))
	var tine_mul := exp(-15.0 * inv_sr)
	var body_env := 1.0
	var tine_env := 1.0
	var idx := start_idx % n if wrap else start_idx
	for j in len_n:
		if not wrap and idx >= n:
			break
		var env := body_env
		if j < atk_n:
			env *= float(j) * inv_atk
		elif j >= rel_start:
			env *= float(len_n - 1 - j) * inv_rel
		# Double-angle identity gives 2nd harmonic (2*r1*i1) with zero extra trig!
		var sig := i1 * 0.72
		if tine_env > 0.01:
			sig += (2.0 * r1 * i1) * 0.22 * tine_env + it * tine_amt * tine_env
			var nrt := rt * ct - it * st
			it = rt * st + it * ct
			rt = nrt
			tine_env *= tine_mul
		sig *= env
		left[idx] += sig * amp_l
		right[idx] += sig * amp_r
		var nr1 := r1 * c1 - i1 * s1
		i1 = r1 * s1 + i1 * c1
		r1 = nr1
		body_env *= decay_mul
		idx += 1
		if wrap and idx >= n:
			idx = 0


# --- Individual SFX synthesizers ---

func _make_soft_click() -> AudioStreamWAV:
	# Warm marimba/wood-tap UI click: creamy fundamental + subtle octave warmth, soft high-cut envelope.
	var bufs := _alloc_stereo(0.068)
	var l: PackedFloat32Array = bufs[0]
	var r: PackedFloat32Array = bufs[1]
	var n: int = bufs[2]
	var phase := 0.0
	var phase2 := 0.0
	var lp := 0.0
	var lp_n := 0.0
	for i in n:
		var u := float(i) / float(n)
		var freq := lerpf(440.0, 215.0, 1.0 - pow(1.0 - u, 2.2))
		var dp := TAU * freq / float(SAMPLE_RATE)
		phase += dp
		phase2 += dp * 2.01
		var env := exp(-u * 8.2) * minf(u * 30.0, 1.0)
		var wood_transient := _rng.randf_range(-1.0, 1.0)
		lp_n = lerpf(lp_n, wood_transient, 0.14)
		var body := sin(phase) * 0.80 + sin(phase2) * 0.20 * exp(-u * 14.0)
		var tap := lp_n * exp(-u * 42.0) * 0.26
		# Soft high-cut smoothing removes any plastic/electronic edge.
		var cutoff := lerpf(0.50, 0.18, u)
		lp = lerpf(lp, (body + tap) * env, cutoff)
		l[i] = lp * 0.96
		r[i] = lp * 1.0
	_apply_edges(l, r, 1.2, 6.0)
	return _make_wav_stereo(l, r, false, 0.30)


func _make_tab_tick() -> AudioStreamWAV:
	# Feather-light upward wooden tick for switching tabs/filters.
	var bufs := _alloc_stereo(0.056)
	var l: PackedFloat32Array = bufs[0]
	var r: PackedFloat32Array = bufs[1]
	var n: int = bufs[2]
	var phase := 0.0
	var lp := 0.0
	for i in n:
		var u := float(i) / float(n)
		var freq := lerpf(490.0, 695.0, sqrt(u))
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := exp(-u * 9.5) * minf(u * 26.0, 1.0)
		var tone := (sin(phase) * 0.84 + sin(phase * 2.0) * 0.16 * (1.0 - u)) * env
		lp = lerpf(lp, tone, lerpf(0.46, 0.22, u))
		l[i] = lp * 0.92
		r[i] = lp * 1.0
	_apply_edges(l, r, 1.5, 5.0)
	return _make_wav_stereo(l, r, false, 0.24)


func _make_launch_shimmer() -> AudioStreamWAV:
	# Silken Cmaj9 upward chord bloom when tapping PLAY.
	var bufs := _alloc_stereo(0.68)
	var l: PackedFloat32Array = bufs[0]
	var r: PackedFloat32Array = bufs[1]
	var notes: Array[float] = [261.63, 329.63, 392.00, 493.88, 587.33, 783.99]
	for idx in notes.size():
		var start := int(float(idx) * 0.028 * float(SAMPLE_RATE))
		var pan := lerpf(-0.55, 0.55, float(idx) / float(notes.size() - 1))
		_add_rhodes_note(l, r, start, notes[idx], 0.54, 0.26, pan, 0.16, false)
	# Subtle airy upward breath underneath.
	var n: int = bufs[2]
	var lp_l := 0.0
	var lp_r := 0.0
	for i in n:
		var u := float(i) / float(n)
		var air_env := sin(minf(u * 1.4, 1.0) * PI) * (1.0 - u) * 0.06
		var cut := lerpf(0.06, 0.24, u)
		lp_l = lerpf(lp_l, _rng.randf_range(-1.0, 1.0), cut)
		lp_r = lerpf(lp_r, _rng.randf_range(-1.0, 1.0), cut)
		l[i] += lp_l * air_env
		r[i] += lp_r * air_env
	_add_stereo_delay(l, r, 68.0, 0.25, 0.22)
	_apply_edges(l, r, 4.0, 40.0)
	return _make_wav_stereo(l, r, false, 0.42)


func _make_whoosh() -> AudioStreamWAV:
	# Filtered stereo-feel air swipe for lane shifts (zero harsh hiss).
	var bufs := _alloc_stereo(0.19)
	var l: PackedFloat32Array = bufs[0]
	var r: PackedFloat32Array = bufs[1]
	var n: int = bufs[2]
	var lp_l := 0.0
	var bp_l := 0.0
	var lp_r := 0.0
	var bp_r := 0.0
	for i in n:
		var u := float(i) / float(n)
		var bell := pow(sin(u * PI), 1.45)
		var env := bell * minf(u * 18.0, 1.0)
		var pan := lerpf(-0.62, 0.62, u)
		var pg := _pan_gains(pan)
		var cut_l := lerpf(0.055, 0.28, bell)
		var cut_r := lerpf(0.065, 0.32, bell)
		var w_l := _rng.randf_range(-1.0, 1.0)
		var w_r := _rng.randf_range(-1.0, 1.0)
		lp_l = lerpf(lp_l, w_l, cut_l)
		bp_l = lerpf(bp_l, w_l - lp_l, 0.14)
		lp_r = lerpf(lp_r, w_r, cut_r)
		bp_r = lerpf(bp_r, w_r - lp_r, 0.14)
		var sig_l := (lp_l * 0.68 + bp_l * 0.32) * env
		var sig_r := (lp_r * 0.68 + bp_r * 0.32) * env
		l[i] = sig_l * pg.x * 1.15 + sig_r * 0.22
		r[i] = sig_r * pg.y * 1.15 + sig_l * 0.22
	_apply_edges(l, r, 4.0, 14.0)
	return _make_wav_stereo(l, r, false, 0.29)


func _make_coin_chime() -> AudioStreamWAV:
	# Golden marimba-bell double-ping (E5 -> B5) designed to climb cleanly up to +16 semitones.
	var bufs := _alloc_stereo(0.28)
	var l: PackedFloat32Array = bufs[0]
	var r: PackedFloat32Array = bufs[1]
	_add_rhodes_note(l, r, 0, 659.25, 0.18, 0.42, -0.18, 0.20, false)
	var second_start := int(0.052 * float(SAMPLE_RATE))
	_add_rhodes_note(l, r, second_start, 987.77, 0.22, 0.48, 0.20, 0.24, false)
	_add_stereo_delay(l, r, 44.0, 0.18, 0.16)
	_apply_edges(l, r, 1.5, 24.0)
	return _make_wav_stereo(l, r, false, 0.34)


func _make_upgrade_arp() -> AudioStreamWAV:
	# Sparkling sunlit Cmaj7 ascending arpeggio with velvety harmonic tail.
	var bufs := _alloc_stereo(0.62)
	var l: PackedFloat32Array = bufs[0]
	var r: PackedFloat32Array = bufs[1]
	var notes: Array[float] = [523.25, 659.25, 783.99, 987.77, 1046.50]
	for idx in notes.size():
		var start := int(float(idx) * 0.052 * float(SAMPLE_RATE))
		var pan := lerpf(-0.5, 0.5, float(idx) / float(notes.size() - 1))
		_add_rhodes_note(l, r, start, notes[idx], 0.36, 0.30, pan, 0.18, false)
	_add_stereo_delay(l, r, 72.0, 0.28, 0.20)
	_apply_edges(l, r, 2.0, 36.0)
	return _make_wav_stereo(l, r, false, 0.39)


func _make_soft_error() -> AudioStreamWAV:
	# Polite muted double wood-knock (warm low interval, zero harsh buzzer).
	var bufs := _alloc_stereo(0.21)
	var l: PackedFloat32Array = bufs[0]
	var r: PackedFloat32Array = bufs[1]
	var n: int = bufs[2]
	var ph := 0.0
	var lp := 0.0
	var split := int(0.088 * float(SAMPLE_RATE))
	for i in n:
		var local_i := i if i < split else i - split
		var local_n := split if i < split else (n - split)
		var u := float(local_i) / float(maxi(1, local_n))
		var f0 := 185.0 if i < split else 152.0
		var f1 := 138.0 if i < split else 112.0
		var freq := lerpf(f0, f1, u)
		ph += TAU * freq / float(SAMPLE_RATE)
		var env := exp(-u * 6.5) * minf(u * 28.0, 1.0)
		var raw := (sin(ph) * 0.85 + sin(ph * 2.0) * 0.15) * env
		lp = lerpf(lp, raw, 0.28)
		l[i] = lp
		r[i] = lp
	_apply_edges(l, r, 2.0, 16.0)
	return _make_wav_stereo(l, r, false, 0.30)


func _make_jump() -> AudioStreamWAV:
	# Bouncy spring-lift chirp with whisper of airy lift.
	var bufs := _alloc_stereo(0.18)
	var l: PackedFloat32Array = bufs[0]
	var r: PackedFloat32Array = bufs[1]
	var n: int = bufs[2]
	var ph := 0.0
	var lp_n := 0.0
	var lp_out := 0.0
	for i in n:
		var u := float(i) / float(n)
		var curve := 1.0 - pow(1.0 - u, 2.4)
		var freq := lerpf(210.0, 520.0, curve)
		ph += TAU * freq / float(SAMPLE_RATE)
		var env := exp(-u * 4.8) * minf(u * 24.0, 1.0)
		var tone := sin(ph) * 0.82 + sin(ph * 2.0) * 0.18 * (1.0 - u * 0.65)
		lp_n = lerpf(lp_n, _rng.randf_range(-1.0, 1.0), lerpf(0.08, 0.28, u))
		var sig := (tone * 0.88 + lp_n * 0.18) * env
		lp_out = lerpf(lp_out, sig, 0.42)
		l[i] = lp_out * 0.96
		r[i] = lp_out
	_apply_edges(l, r, 2.0, 14.0)
	return _make_wav_stereo(l, r, false, 0.30)


func _make_land() -> AudioStreamWAV:
	# Cushioned sneaker thump with soft heel brush.
	var bufs := _alloc_stereo(0.13)
	var l: PackedFloat32Array = bufs[0]
	var r: PackedFloat32Array = bufs[1]
	var n: int = bufs[2]
	var ph := 0.0
	var lp_n := 0.0
	var lp_out := 0.0
	for i in n:
		var u := float(i) / float(n)
		var freq := lerpf(150.0, 56.0, minf(u * 2.6, 1.0))
		ph += TAU * freq / float(SAMPLE_RATE)
		var env := exp(-u * 7.8) * minf(u * 35.0, 1.0)
		lp_n = lerpf(lp_n, _rng.randf_range(-1.0, 1.0), 0.16)
		var sig := sin(ph) * env * 0.90 + lp_n * exp(-u * 18.0) * 0.24
		lp_out = lerpf(lp_out, sig, 0.34)
		l[i] = lp_out
		r[i] = lp_out
	_apply_edges(l, r, 1.5, 12.0)
	return _make_wav_stereo(l, r, false, 0.34)


func _make_roll() -> AudioStreamWAV:
	# Soft fabric slide swoosh descending in warmth.
	var bufs := _alloc_stereo(0.24)
	var l: PackedFloat32Array = bufs[0]
	var r: PackedFloat32Array = bufs[1]
	var n: int = bufs[2]
	var lp_l := 0.0
	var lp_r := 0.0
	var ph := 0.0
	for i in n:
		var u := float(i) / float(n)
		var env := sin(u * PI) * exp(-u * 1.1)
		var cut := lerpf(0.28, 0.06, u)
		lp_l = lerpf(lp_l, _rng.randf_range(-1.0, 1.0), cut)
		lp_r = lerpf(lp_r, _rng.randf_range(-1.0, 1.0), cut * 0.92)
		ph += TAU * lerpf(240.0, 96.0, u) / float(SAMPLE_RATE)
		var body := sin(ph) * exp(-u * 6.0) * 0.16
		l[i] = (lp_l * 0.90 + body) * env
		r[i] = (lp_r * 0.90 + body) * env
	_apply_edges(l, r, 4.0, 20.0)
	return _make_wav_stereo(l, r, false, 0.27)


func _make_near_miss() -> AudioStreamWAV:
	# Crisp air-zip rush paired with bright rewarding harmonic sparkle.
	var bufs := _alloc_stereo(0.26)
	var l: PackedFloat32Array = bufs[0]
	var r: PackedFloat32Array = bufs[1]
	var n: int = bufs[2]
	var lp_l := 0.0
	var lp_r := 0.0
	for i in n:
		var u := float(i) / float(n)
		var air_env := pow(sin(minf(u * 1.45, 1.0) * PI), 1.6)
		var cut := lerpf(0.36, 0.09, u)
		lp_l = lerpf(lp_l, _rng.randf_range(-1.0, 1.0), cut)
		lp_r = lerpf(lp_r, _rng.randf_range(-1.0, 1.0), cut * 1.1)
		var pg := _pan_gains(lerpf(0.75, -0.75, u))
		l[i] = lp_l * air_env * pg.x * 0.55
		r[i] = lp_r * air_env * pg.y * 0.55
	var spark_start := int(0.03 * float(SAMPLE_RATE))
	_add_rhodes_note(l, r, spark_start, 783.99, 0.19, 0.34, -0.25, 0.26, false)
	_add_rhodes_note(l, r, spark_start + int(0.025 * float(SAMPLE_RATE)), 1174.66, 0.21, 0.30, 0.25, 0.24, false)
	_add_stereo_delay(l, r, 38.0, 0.20, 0.16)
	_apply_edges(l, r, 2.5, 22.0)
	return _make_wav_stereo(l, r, false, 0.35)


func _make_powerup() -> AudioStreamWAV:
	# Lush rising synth triad bloom (Fmaj -> G6 -> Cmaj9 sparkle).
	var bufs := _alloc_stereo(0.72)
	var l: PackedFloat32Array = bufs[0]
	var r: PackedFloat32Array = bufs[1]
	var chord_a: Array[float] = [349.23, 440.00, 523.25]
	var chord_b: Array[float] = [392.00, 493.88, 659.25]
	var chord_c: Array[float] = [523.25, 659.25, 783.99, 1046.50]
	for idx in chord_a.size():
		var pan := lerpf(-0.45, 0.45, float(idx) / 2.0)
		_add_rhodes_note(l, r, 0, chord_a[idx], 0.28, 0.20, pan, 0.14, false)
	var sb := int(0.11 * float(SAMPLE_RATE))
	for idx in chord_b.size():
		var pan := lerpf(-0.50, 0.50, float(idx) / 2.0)
		_add_rhodes_note(l, r, sb, chord_b[idx], 0.30, 0.22, pan, 0.16, false)
	var sc := int(0.22 * float(SAMPLE_RATE))
	for idx in chord_c.size():
		var pan := lerpf(-0.60, 0.60, float(idx) / float(chord_c.size() - 1))
		_add_rhodes_note(l, r, sc + idx * 320, chord_c[idx], 0.46, 0.24, pan, 0.22, false)
	_add_stereo_delay(l, r, 76.0, 0.28, 0.22)
	_apply_edges(l, r, 4.0, 45.0)
	return _make_wav_stereo(l, r, false, 0.40)


func _make_board_on() -> AudioStreamWAV:
	# Magnetic hum-pop hoverboard activation.
	var bufs := _alloc_stereo(0.42)
	var l: PackedFloat32Array = bufs[0]
	var r: PackedFloat32Array = bufs[1]
	var n: int = bufs[2]
	var ph_pop := 0.0
	var ph_hum_l := 0.0
	var ph_hum_r := 0.0
	for i in n:
		var u := float(i) / float(n)
		# Elastic magnetic pop
		var pf := lerpf(118.0, 325.0, 1.0 - pow(1.0 - minf(u * 4.2, 1.0), 3.0))
		ph_pop += TAU * pf / float(SAMPLE_RATE)
		var pop_env := exp(-u * 10.5) * minf(u * 45.0, 1.0)
		var pop := sin(ph_pop) * pop_env * 0.55
		# Detuned warm hover hum swelling smoothly
		ph_hum_l += TAU * 130.81 / float(SAMPLE_RATE)
		ph_hum_r += TAU * 131.65 / float(SAMPLE_RATE)
		var hum_env := sin(minf(u * 1.15, 1.0) * PI) * (1.0 - u * 0.35)
		var hum_l := (sin(ph_hum_l) * 0.6 + sin(ph_hum_l * 2.0) * 0.25 + sin(ph_hum_l * 3.0) * 0.10) * hum_env * 0.26
		var hum_r := (sin(ph_hum_r) * 0.6 + sin(ph_hum_r * 2.0) * 0.25 + sin(ph_hum_r * 3.0) * 0.10) * hum_env * 0.26
		l[i] = pop + hum_l
		r[i] = pop + hum_r
	_add_rhodes_note(l, r, int(0.04 * float(SAMPLE_RATE)), 523.25, 0.32, 0.24, -0.35, 0.22, false)
	_add_rhodes_note(l, r, int(0.06 * float(SAMPLE_RATE)), 659.25, 0.30, 0.22, 0.35, 0.22, false)
	_apply_edges(l, r, 2.0, 32.0)
	return _make_wav_stereo(l, r, false, 0.36)


func _make_shield_break() -> AudioStreamWAV:
	# Glassy crystalline shimmer scatter + soft low relief pop (zero harsh shriek).
	var bufs := _alloc_stereo(0.50)
	var l: PackedFloat32Array = bufs[0]
	var r: PackedFloat32Array = bufs[1]
	var n: int = bufs[2]
	var shards: Array[float] = [1046.50, 1318.51, 1567.98, 1975.53, 2349.32, 2793.83, 3135.96]
	for idx in shards.size():
		var start := int((0.0 + float(idx) * 0.018 + _rng.randf_range(0.0, 0.015)) * float(SAMPLE_RATE))
		var detune := _rng.randf_range(0.985, 1.015)
		var pan := lerpf(-0.75, 0.75, float(idx) / float(shards.size() - 1))
		_add_rhodes_note(l, r, start, shards[idx] * detune, 0.28 + _rng.randf_range(0.0, 0.14), 0.16, pan, 0.30, false)
	var ph := 0.0
	var lp_l := 0.0
	var lp_r := 0.0
	var hp_l := 0.0
	var hp_r := 0.0
	for i in n:
		var u := float(i) / float(n)
		ph += TAU * lerpf(240.0, 72.0, minf(u * 3.5, 1.0)) / float(SAMPLE_RATE)
		var sub := sin(ph) * exp(-u * 11.0) * 0.32
		var nl := _rng.randf_range(-1.0, 1.0)
		var nr := _rng.randf_range(-1.0, 1.0)
		lp_l = lerpf(lp_l, nl, 0.22)
		hp_l = nl - lp_l
		lp_r = lerpf(lp_r, nr, 0.22)
		hp_r = nr - lp_r
		var hiss := exp(-u * 7.5) * 0.11
		l[i] += sub + hp_l * hiss
		r[i] += sub + hp_r * hiss
	_add_stereo_delay(l, r, 58.0, 0.26, 0.22)
	_apply_edges(l, r, 1.5, 36.0)
	return _make_wav_stereo(l, r, false, 0.36)


func _make_stumble() -> AudioStreamWAV:
	# Muted cushioned bass thump + brief low scuff rattle.
	var bufs := _alloc_stereo(0.24)
	var l: PackedFloat32Array = bufs[0]
	var r: PackedFloat32Array = bufs[1]
	var n: int = bufs[2]
	var ph := 0.0
	var lp_n := 0.0
	var lp_out := 0.0
	for i in n:
		var u := float(i) / float(n)
		var freq := lerpf(138.0, 42.0, minf(u * 2.2, 1.0))
		ph += TAU * freq / float(SAMPLE_RATE)
		var env := exp(-u * 6.2) * minf(u * 32.0, 1.0)
		lp_n = lerpf(lp_n, _rng.randf_range(-1.0, 1.0), 0.12)
		var scuff := lp_n * exp(-u * 12.0) * 0.34
		var sig := (sin(ph) * 0.92 + sin(ph * 1.5) * 0.14) * env + scuff
		lp_out = lerpf(lp_out, sig, 0.30)
		l[i] = lp_out * 0.96
		r[i] = lp_out
	_apply_edges(l, r, 1.5, 18.0)
	return _make_wav_stereo(l, r, false, 0.40, 1.25)


func _make_whistle() -> AudioStreamWAV:
	# Brief playful dual-note inspector pea-whistle (warmed & soft-limited so never piercing).
	var bufs := _alloc_stereo(0.42)
	var l: PackedFloat32Array = bufs[0]
	var r: PackedFloat32Array = bufs[1]
	var n: int = bufs[2]
	var ph := 0.0
	var lp_air := 0.0
	var lp_out := 0.0
	var split := int(0.17 * float(SAMPLE_RATE))
	for i in n:
		var t := float(i) / float(SAMPLE_RATE)
		var is_second := i >= split
		var local_i := i if not is_second else i - split
		var local_n := split if not is_second else (n - split)
		var u := float(local_i) / float(maxi(1, local_n))
		var base_f := 2150.0 if not is_second else 2420.0
		var warble := sin(TAU * 28.0 * t) * (32.0 if not is_second else 48.0)
		var amp_mod := 0.80 + 0.20 * sin(TAU * 28.0 * t + 0.5)
		ph += TAU * (base_f + warble) / float(SAMPLE_RATE)
		var env := sin(minf(u * 1.08, 1.0) * PI)
		if is_second:
			env *= 1.0 - u * 0.25
		lp_air = lerpf(lp_air, _rng.randf_range(-1.0, 1.0), 0.19)
		var tone := (sin(ph) * 0.78 + lp_air * 0.18) * env * amp_mod
		lp_out = lerpf(lp_out, tone, 0.46)
		l[i] = lp_out * 0.94
		r[i] = lp_out
	_apply_edges(l, r, 4.0, 26.0)
	return _make_wav_stereo(l, r, false, 0.22)


func _make_gameover() -> AudioStreamWAV:
	# Warm resolving sunset cadence (Am7 -> Fmaj7 -> Cmaj9), silky & inviting.
	var bufs := _alloc_stereo(1.22)
	var l: PackedFloat32Array = bufs[0]
	var r: PackedFloat32Array = bufs[1]
	# Step 1: Am7
	_add_rhodes_note(l, r, 0, 220.00, 0.48, 0.20, -0.35, 0.10, false)
	_add_rhodes_note(l, r, 0, 329.63, 0.48, 0.18, 0.15, 0.10, false)
	_add_rhodes_note(l, r, 0, 523.25, 0.46, 0.20, 0.35, 0.14, false)
	# Step 2: Fmaj7
	var s2 := int(0.24 * float(SAMPLE_RATE))
	_add_rhodes_note(l, r, s2, 174.61, 0.50, 0.22, -0.40, 0.10, false)
	_add_rhodes_note(l, r, s2, 261.63, 0.48, 0.18, 0.10, 0.10, false)
	_add_rhodes_note(l, r, s2, 493.88, 0.45, 0.19, 0.38, 0.14, false)
	# Step 3: Warm resolving Cmaj9
	var s3 := int(0.50 * float(SAMPLE_RATE))
	_add_rhodes_note(l, r, s3, 130.81, 0.72, 0.26, 0.0, 0.06, false)
	_add_rhodes_note(l, r, s3, 196.00, 0.70, 0.18, -0.38, 0.08, false)
	_add_rhodes_note(l, r, s3, 246.94, 0.68, 0.17, 0.38, 0.10, false)
	_add_rhodes_note(l, r, s3, 293.66, 0.68, 0.17, -0.22, 0.12, false)
	_add_rhodes_note(l, r, s3, 329.63, 0.68, 0.18, 0.24, 0.14, false)
	_add_stereo_delay(l, r, 92.0, 0.28, 0.20)
	_apply_edges(l, r, 6.0, 90.0)
	return _make_wav_stereo(l, r, false, 0.38)


# --- Sunlit 126 BPM lo-fi runner groove ---

func _make_ambient_loop() -> AudioStreamWAV:
	# 4-bar seamless loop at 126 BPM (Fmaj9 -> G6 -> Em7 -> Am9)
	# Modular wrap-around writing guarantees zero click/seam at loop boundary.
	var loop_dur := float(LOOP_BEATS) * BEAT_SEC
	var bufs := _alloc_stereo(loop_dur)
	var l: PackedFloat32Array = bufs[0]
	var r: PackedFloat32Array = bufs[1]
	var n: int = bufs[2]
	var sr := float(SAMPLE_RATE)

	var chords := [
		[174.61, 220.00, 261.63, 329.63, 392.00],  # Fmaj9
		[196.00, 246.94, 293.66, 329.63, 440.00],  # G6/9
		[164.81, 196.00, 246.94, 293.66, 392.00],  # Em7
		[220.00, 261.63, 329.63, 392.00, 493.88],  # Am9
	]
	var bass_roots: Array[float] = [87.31, 98.00, 82.41, 110.00]
	var bass_fifths: Array[float] = [130.81, 146.83, 123.47, 164.81]
	var kalimba_notes := [
		[523.25, 0.0, 659.25, 587.33, 523.25, 0.0, 783.99, 659.25],
		[587.33, 0.0, 783.99, 659.25, 587.33, 0.0, 880.00, 783.99],
		[493.88, 0.0, 587.33, 659.25, 587.33, 0.0, 783.99, 659.25],
		[523.25, 0.0, 659.25, 783.99, 880.00, 0.0, 783.99, 659.25],
	]

	# 1. Warm Rhodes-style electric piano chords (syncopated sunlit groove)
	var chord_offsets: Array[float] = [0.0, 1.5, 2.75]
	var chord_lens: Array[float] = [1.45, 1.2, 1.25]
	var chord_vels: Array[float] = [0.22, 0.16, 0.17]
	for bar in 4:
		var chord: Array = chords[bar]
		for hit in chord_offsets.size():
			var start := int(roundf((float(bar * 4) + chord_offsets[hit]) * BEAT_SEC * sr))
			var dur_s := chord_lens[hit] * BEAT_SEC
			var vel := chord_vels[hit]
			for v_idx in chord.size():
				var pan := lerpf(-0.55, 0.55, float(v_idx) / float(chord.size() - 1))
				if bar % 2 == 1:
					pan = -pan
				_add_rhodes_note(l, r, start, float(chord[v_idx]), dur_s, vel * 0.62, pan, 0.09, true)

	# 2. Bright pluck bassline (warm triangle-sine bounce)
	var bass_pattern := [
		[0.0, 0, 1.0],
		[0.75, 1, 0.65],
		[1.5, 0, 0.72],
		[2.0, 0, 0.92],
		[2.75, 2, 0.60],
		[3.5, 1, 0.68],
	]
	for bar in 4:
		var root := bass_roots[bar]
		var fifth := bass_fifths[bar]
		for ev in bass_pattern:
			var beat_pos: float = float(bar * 4) + float(ev[0])
			var kind: int = int(ev[1])
			var vel: float = float(ev[2])
			var freq := root if kind == 0 else (fifth if kind == 1 else root * 2.0)
			var start := int(roundf(beat_pos * BEAT_SEC * sr))
			var len_n := int(roundf(0.42 * BEAT_SEC * sr))
			var dp := TAU * freq / sr
			var c1 := cos(dp)
			var s1 := sin(dp)
			var r1 := 1.0
			var i1 := 0.0
			var dec := exp(-6.4 / (sr * BEAT_SEC * 0.42))
			var harm_dec := exp(-15.0 / sr)
			var env := 1.0
			var h_env := 1.0
			var idx := start % n
			var gain := vel * 0.34
			for j in len_n:
				var atk := minf(float(j) / 96.0, 1.0)
				# Chebyshev identities: sin(2x) = 2*r*i, sin(3x) = i*(4*r^2 - 1)
				var s2 := 2.0 * r1 * i1
				var s3 := i1 * (4.0 * r1 * r1 - 1.0)
				var sig := (i1 * 0.78 + s2 * 0.28 * h_env + s3 * 0.10 * h_env) * atk * env * gain
				l[idx] += sig
				r[idx] += sig
				var nr1 := r1 * c1 - i1 * s1
				i1 = r1 * s1 + i1 * c1
				r1 = nr1
				env *= dec
				h_env *= harm_dec
				idx += 1
				if idx >= n:
					idx = 0

	# 3. Delicate sunlit kalimba ostinato (gentle stereo sparkle)
	for bar in 4:
		var pat: Array = kalimba_notes[bar]
		for step in pat.size():
			var freq := float(pat[step])
			if freq <= 0.0:
				continue
			var swing := 0.03 if step % 2 == 1 else 0.0
			var start := int(roundf((float(bar * 4) + float(step) * 0.5 + swing) * BEAT_SEC * sr))
			var pan := -0.38 if step % 2 == 0 else 0.38
			_add_rhodes_note(l, r, start, freq, 0.28, 0.072, pan, 0.14, true)

	# 4. Punchy soft kick (warm four-on-the-floor + turnaround ghost kick)
	var kick_len := int(roundf(0.24 * sr))
	for beat in LOOP_BEATS:
		_add_soft_kick(l, r, int(roundf(float(beat) * BEAT_SEC * sr)), kick_len, 0.26 if beat % 2 == 0 else 0.22, n)
	# Gentle turnaround pick-up on last half-beat
	_add_soft_kick(l, r, int(roundf(15.5 * BEAT_SEC * sr)), int(roundf(0.18 * sr)), 0.14, n)

	# 5. Soft muted wood-snap backbeat on beats 1 and 3 of each bar
	for bar in 4:
		for off_beat in [1.0, 3.0]:
			var start := int(roundf((float(bar * 4) + off_beat) * BEAT_SEC * sr))
			_add_soft_snap(l, r, start, 0.16, n)

	# 6. Crisp brushed 16th-note shaker (light swing + alternating stereo accents)
	var sixteenth_sec := BEAT_SEC * 0.25
	var total_16ths := LOOP_BEATS * 4
	for s_idx in total_16ths:
		var swing := 0.075 * sixteenth_sec if (s_idx % 2 == 1) else 0.0
		var start := int(roundf(float(s_idx) * sixteenth_sec * sr + swing * sr)) % n
		var accent := 0.125 if (s_idx % 4 == 2) else (0.088 if s_idx % 2 == 0 else 0.052)
		var pan := lerpf(-0.32, 0.32, 0.5 + 0.5 * sin(float(s_idx) * 0.65))
		_add_shaker_brush(l, r, start, accent, pan, n)

	# 7. Gentle stereo shimmer delay on the mix for sunlit width (modular wrap).
	_add_stereo_delay(l, r, BEAT_SEC * 0.75 * 1000.0, 0.22, 0.14, true)

	# 8. Gentle master stereo autopan warmth + subtle DC trim
	var mean_l := 0.0
	var mean_r := 0.0
	for i in n:
		mean_l += l[i]
		mean_r += r[i]
	mean_l /= float(n)
	mean_r /= float(n)
	var trem_dp := TAU * 8.0 / float(n)  # exactly 8 half-note cycles across 16-beat loop
	var tc := cos(trem_dp)
	var ts := sin(trem_dp)
	var tr := 1.0
	var ti := 0.0
	for i in n:
		var sway := 0.94 + 0.06 * ti
		var sway_r := 0.94 + 0.06 * tr
		l[i] = (l[i] - mean_l) * sway
		r[i] = (r[i] - mean_r) * sway_r
		var ntr := tr * tc - ti * ts
		ti = tr * ts + ti * tc
		tr = ntr

	return _make_wav_stereo(l, r, true, 0.68, 1.35)


func _add_soft_kick(l: PackedFloat32Array, r: PackedFloat32Array, start: int, len_n: int, amp: float, n: int) -> void:
	var sr := float(SAMPLE_RATE)
	var ph := 0.0
	var dec := exp(-15.5 / sr)
	var env := 1.0
	for j in len_n:
		var u := float(j) / float(len_n)
		var freq := lerpf(134.0, 46.0, minf(u * 4.5, 1.0))
		ph += TAU * freq / sr
		var atk := minf(float(j) / 60.0, 1.0)
		var sig := sin(ph) * atk * env * amp
		var idx := (start + j) % n
		l[idx] += sig
		r[idx] += sig
		env *= dec


func _add_soft_snap(l: PackedFloat32Array, r: PackedFloat32Array, start: int, amp: float, n: int) -> void:
	var sr := float(SAMPLE_RATE)
	var len_n := int(0.085 * sr)
	var lp := 0.0
	var hp := 0.0
	var ph := 0.0
	for j in len_n:
		var u := float(j) / float(len_n)
		ph += TAU * lerpf(680.0, 320.0, u) / sr
		var white := _rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, white, 0.25)
		hp = white - lp
		var wood := sin(ph) * exp(-u * 20.0) * 0.45
		var brush := hp * exp(-u * 14.0) * 0.40
		var sig := (wood + brush) * minf(u * 30.0, 1.0) * amp
		var idx := (start + j) % n
		l[idx] += sig * 0.94
		r[idx] += sig


func _add_shaker_brush(l: PackedFloat32Array, r: PackedFloat32Array, start: int, amp: float, pan: float, n: int) -> void:
	var sr := float(SAMPLE_RATE)
	var len_n := int(0.052 * sr)
	var pg := _pan_gains(pan)
	var lp_hi := 0.0
	var lp_lo := 0.0
	for j in len_n:
		var u := float(j) / float(len_n)
		var env := sin(minf(u * 3.0, 1.0) * 0.5 * PI) * exp(-u * 7.2)
		var white := _rng.randf_range(-1.0, 1.0)
		# Gentle band-pass air (keeps crisp brush, removes harsh top hiss & muddy low).
		lp_hi = lerpf(lp_hi, white, 0.58)
		lp_lo = lerpf(lp_lo, lp_hi, 0.28)
		var sig := (lp_hi - lp_lo) * env * amp
		var idx := (start + j) % n
		l[idx] += sig * pg.x
		r[idx] += sig * pg.y
