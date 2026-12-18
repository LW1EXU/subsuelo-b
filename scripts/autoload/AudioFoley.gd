extends Node
## 100% procedural open-source (MIT) archival foley synthesizer using AudioStreamGenerator.
## Requires zero external WAV/MP3 assets and pushes short non-blocking buffers (0.06-0.22s).

const MIX_RATE: float = 22050.0
const BUFFER_LENGTH: float = 0.28
const POOL_SIZE: int = 4

var _players: Array[AudioStreamPlayer] = []
var _player_stop_timers: Array[float] = []
var _next_player_idx: int = 0
var _muted: bool = false
var _master_gain: float = 0.75
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	for i in range(POOL_SIZE):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "FoleyPlayer_%d" % i
		var gen: AudioStreamGenerator = AudioStreamGenerator.new()
		gen.mix_rate = MIX_RATE
		gen.buffer_length = BUFFER_LENGTH
		player.stream = gen
		player.volume_db = -3.0
		add_child(player)
		_players.append(player)
		_player_stop_timers.append(0.0)


func _process(delta: float) -> void:
	for i in range(_player_stop_timers.size()):
		if _player_stop_timers[i] > 0.0:
			_player_stop_timers[i] -= delta
			if _player_stop_timers[i] <= 0.0:
				_player_stop_timers[i] = 0.0
				if i < _players.size() and is_instance_valid(_players[i]) and _players[i].playing:
					_players[i].stop()


func _exit_tree() -> void:
	for p in _players:
		if is_instance_valid(p):
			if p.playing:
				p.stop()
			p.stream = null
	_players.clear()
	_player_stop_timers.clear()


func toggle_mute() -> bool:
	_muted = not _muted
	if _muted:
		for p in _players:
			if p.playing:
				p.stop()
	return _muted


func is_muted() -> bool:
	return _muted


func set_muted(mute_state: bool) -> void:
	_muted = mute_state
	if _muted:
		for p in _players:
			if p.playing:
				p.stop()


func play_paper() -> void:
	# Soft archival paper slide across wood desk (~0.14s)
	var duration: float = 0.14
	var playback: AudioStreamGeneratorPlayback = _acquire_playback(duration)
	if playback == null:
		return

	var frames: int = _calc_frames(duration, playback)
	var lp_fast: float = 0.0
	var lp_slow: float = 0.0

	for i in range(frames):
		var t: float = float(i) / MIX_RATE
		var progress: float = float(i) / float(maxi(frames, 1))
		var noise: float = _rng.randf_range(-1.0, 1.0)

		# Cheap band-pass via difference of two 1-pole low-pass filters
		lp_fast += (noise - lp_fast) * 0.36
		lp_slow += (noise - lp_slow) * 0.07
		var band: float = (lp_fast - lp_slow) * 1.45

		# Gentle arch envelope with slight grain modulation
		var env: float = sin(progress * PI) * pow(1.0 - progress, 0.45)
		var grain: float = 0.85 + 0.15 * sin(TAU * 42.0 * t)
		var sample: float = clampf(band * env * grain * 0.42 * _master_gain, -0.95, 0.95)
		playback.push_frame(Vector2(sample, sample))

	_push_silence_tail(playback, 48)


func play_flip() -> void:
	# Crisp sheet flip / page turn snap (~0.10s)
	var duration: float = 0.10
	var playback: AudioStreamGeneratorPlayback = _acquire_playback(duration)
	if playback == null:
		return

	var frames: int = _calc_frames(duration, playback)
	var lp_fast: float = 0.0
	var lp_slow: float = 0.0

	for i in range(frames):
		var t: float = float(i) / MIX_RATE
		var progress: float = float(i) / float(maxi(frames, 1))
		var noise: float = _rng.randf_range(-1.0, 1.0)

		lp_fast += (noise - lp_fast) * 0.58
		lp_slow += (noise - lp_slow) * 0.16
		var crisp: float = (lp_fast - lp_slow) * 1.7

		var env_noise: float = exp(-progress * 5.2) * minf(1.0, progress * 18.0)
		var pop: float = sin(TAU * (460.0 - 200.0 * progress) * t) * exp(-t * 85.0) * 0.28
		var sample: float = clampf((crisp * env_noise * 0.52 + pop) * _master_gain, -0.95, 0.95)
		playback.push_frame(Vector2(sample, sample))

	_push_silence_tail(playback, 48)


func play_stamp(action: String = "exhibit") -> void:
	# Heavy rubber/wood archival stamp thud with action-distinct tonal signature (~0.18s)
	var duration: float = 0.18
	var playback: AudioStreamGeneratorPlayback = _acquire_playback(duration)
	if playback == null:
		return

	var norm: String = action.strip_edges().to_lower()
	var frames: int = _calc_frames(duration, playback)

	var f_start: float = 148.0
	var f_end: float = 46.0
	var ring_freq: float = 820.0
	var ring_amp: float = 0.16
	var grit_amp: float = 0.28

	if norm == "destroy" or norm == "destruir":
		f_start = 115.0
		f_end = 34.0
		ring_freq = 210.0
		ring_amp = 0.22
		grit_amp = 0.44
	elif norm == "reserve" or norm == "reserva" or norm == "duda":
		f_start = 165.0
		f_end = 62.0
		ring_freq = 392.0
		ring_amp = 0.20
		grit_amp = 0.22

	var phase_body: float = 0.0
	var lp_noise: float = 0.0

	for i in range(frames):
		var t: float = float(i) / MIX_RATE
		var progress: float = float(i) / float(maxi(frames, 1))

		# Rapid pitch-drop thud
		var freq: float = lerpf(f_start, f_end, minf(1.0, progress * 3.0))
		phase_body += TAU * freq / MIX_RATE
		var attack: float = minf(1.0, t / 0.003)
		var body: float = sin(phase_body) * exp(-t * 24.0) * attack * 0.80

		# Woody/ink impact burst
		var raw_n: float = _rng.randf_range(-1.0, 1.0)
		lp_noise += (raw_n - lp_noise) * 0.45
		var knock: float = lp_noise * exp(-t * 68.0) * grit_amp

		# Subtle signature overtone (brass latch / heavy crunch / hollow reserve knock)
		var ring: float = sin(TAU * ring_freq * t) * exp(-t * 32.0) * ring_amp

		var fade_out: float = 1.0 - maxf(0.0, (progress - 0.85) / 0.15)
		var sample: float = clampf((body + knock + ring) * fade_out * _master_gain, -0.95, 0.95)
		playback.push_frame(Vector2(sample, sample))

	_push_silence_tail(playback, 48)


func play_clue(is_anomaly: bool = false) -> void:
	# Archival magnifier discovery chime (~0.18s)
	var duration: float = 0.19 if is_anomaly else 0.16
	var playback: AudioStreamGeneratorPlayback = _acquire_playback(duration)
	if playback == null:
		return

	var frames: int = _calc_frames(duration, playback)
	var half: int = int(float(frames) * 0.5)

	var f1: float = 587.33 if is_anomaly else 523.25
	var f2: float = 622.25 if is_anomaly else 659.25 # Minor 2nd tension vs warm major 3rd
	var f_sub: float = 415.30 if is_anomaly else 783.99

	for i in range(frames):
		var t: float = float(i) / MIX_RATE
		var progress: float = float(i) / float(maxi(frames, 1))
		var freq: float = f1 if i < half else f2
		var seg_t: float = t if i < half else float(i - half) / MIX_RATE

		var env_seg: float = minf(1.0, seg_t / 0.005) * exp(-seg_t * 16.0)
		var tone: float = sin(TAU * freq * t) * 0.42
		var harmonic: float = sin(TAU * f_sub * t) * (0.18 if is_anomaly else 0.12)
		var fade_out: float = 1.0 - maxf(0.0, (progress - 0.82) / 0.18)

		var sample: float = clampf((tone + harmonic) * env_seg * fade_out * _master_gain, -0.95, 0.95)
		playback.push_frame(Vector2(sample, sample))

	_push_silence_tail(playback, 48)


func play_click() -> void:
	# Tactile mechanical button / desk lamp / tab click (~0.06s)
	var duration: float = 0.06
	var playback: AudioStreamGeneratorPlayback = _acquire_playback(duration)
	if playback == null:
		return

	var frames: int = _calc_frames(duration, playback)
	var lp: float = 0.0

	for i in range(frames):
		var t: float = float(i) / MIX_RATE
		var noise: float = _rng.randf_range(-1.0, 1.0)
		lp += (noise - lp) * 0.55
		var impulse: float = lp * exp(-t * 140.0) * 0.55
		var ping: float = sin(TAU * 1180.0 * t) * exp(-t * 120.0) * 0.30
		var sample: float = clampf((impulse + ping) * _master_gain, -0.95, 0.95)
		playback.push_frame(Vector2(sample, sample))

	_push_silence_tail(playback, 32)


func play_slip(is_good: bool = true) -> void:
	# Pneumatic tube / teleprinter memo receipt (~0.20s)
	var duration: float = 0.20
	var playback: AudioStreamGeneratorPlayback = _acquire_playback(duration)
	if playback == null:
		return

	var frames: int = _calc_frames(duration, playback)
	var split: int = int(float(frames) * 0.48)
	var lp: float = 0.0

	var f1: float = 440.0 if is_good else 290.0
	var f2: float = 587.33 if is_good else 205.0

	for i in range(frames):
		var t: float = float(i) / MIX_RATE
		var progress: float = float(i) / float(maxi(frames, 1))
		var freq: float = f1 if i < split else f2
		var local_t: float = t if i < split else float(i - split) / MIX_RATE

		var raw_n: float = _rng.randf_range(-1.0, 1.0)
		lp += (raw_n - lp) * 0.30
		var feed: float = lp * exp(-progress * 3.8) * 0.14

		var beep_env: float = minf(1.0, local_t / 0.004) * exp(-local_t * 18.0)
		var wave: float = sin(TAU * freq * t)
		if not is_good:
			# Add dry bureaucratic buzz overtone for fines/warnings
			wave = wave * 0.72 + sin(TAU * freq * 2.0 * t) * 0.20 + sin(TAU * freq * 3.0 * t) * 0.08

		var fade_out: float = 1.0 - maxf(0.0, (progress - 0.85) / 0.15)
		var sample: float = clampf((wave * beep_env * 0.42 + feed) * fade_out * _master_gain, -0.95, 0.95)
		playback.push_frame(Vector2(sample, sample))

	_push_silence_tail(playback, 48)


func play_box_drop() -> void:
	# Heavy cardboard/metal archive crate hitting the desk with a subtle bounce (~0.22s)
	var duration: float = 0.22
	var playback: AudioStreamGeneratorPlayback = _acquire_playback(duration)
	if playback == null:
		return

	var frames: int = _calc_frames(duration, playback)
	var bounce_start: float = 0.095
	var phase_main: float = 0.0
	var phase_bounce: float = 0.0
	var lp: float = 0.0

	for i in range(frames):
		var t: float = float(i) / MIX_RATE
		var progress: float = float(i) / float(maxi(frames, 1))

		# Primary heavy thud
		var f_main: float = lerpf(98.0, 32.0, minf(1.0, t / 0.07))
		phase_main += TAU * f_main / MIX_RATE
		var thud: float = sin(phase_main) * minf(1.0, t / 0.004) * exp(-t * 22.0) * 0.78

		# Muffled cardboard/paper rattle
		var noise: float = _rng.randf_range(-1.0, 1.0)
		lp += (noise - lp) * 0.22
		var rattle: float = lp * exp(-t * 28.0) * 0.34

		# Secondary micro-bounce at ~95ms
		var bounce: float = 0.0
		if t >= bounce_start:
			var bt: float = t - bounce_start
			var f_b: float = lerpf(82.0, 40.0, minf(1.0, bt / 0.04))
			phase_bounce += TAU * f_b / MIX_RATE
			bounce = sin(phase_bounce) * minf(1.0, bt / 0.003) * exp(-bt * 40.0) * 0.30

		var fade_out: float = 1.0 - maxf(0.0, (progress - 0.85) / 0.15)
		var sample: float = clampf((thud + rattle + bounce) * fade_out * _master_gain, -0.95, 0.95)
		playback.push_frame(Vector2(sample, sample))

	_push_silence_tail(playback, 48)


func play_footstep(step_idx: int = 0) -> void:
	# Damp concrete staircase footstep with subtle basement echo (~0.13s)
	var duration: float = 0.13
	var playback: AudioStreamGeneratorPlayback = _acquire_playback(duration)
	if playback == null:
		return

	var frames: int = _calc_frames(duration, playback)
	var pitch_shift: float = 1.0 if (step_idx % 2 == 0) else 0.91
	var phase: float = 0.0
	var lp: float = 0.0

	for i in range(frames):
		var t: float = float(i) / MIX_RATE
		var progress: float = float(i) / float(maxi(frames, 1))
		var freq: float = lerpf(118.0 * pitch_shift, 44.0, minf(1.0, t / 0.05))
		phase += TAU * freq / MIX_RATE
		var heel: float = sin(phase) * minf(1.0, t / 0.004) * exp(-t * 32.0) * 0.56
		var grit_n: float = _rng.randf_range(-1.0, 1.0)
		lp += (grit_n - lp) * 0.26
		var scuff: float = lp * exp(-t * 36.0) * 0.28
		var echo: float = 0.0
		if t >= 0.065:
			var et: float = t - 0.065
			echo = sin(TAU * 68.0 * et) * exp(-et * 42.0) * 0.18
		var fade_out: float = 1.0 - maxf(0.0, (progress - 0.84) / 0.16)
		var sample: float = clampf((heel + scuff + echo) * fade_out * _master_gain, -0.95, 0.95)
		playback.push_frame(Vector2(sample, sample))

	_push_silence_tail(playback, 40)


func play_door_thud() -> void:
	# Heavy metallic Subsuelo B basement door closing (~0.24s)
	var duration: float = 0.24
	var playback: AudioStreamGeneratorPlayback = _acquire_playback(duration)
	if playback == null:
		return

	var frames: int = _calc_frames(duration, playback)
	var phase: float = 0.0
	var lp: float = 0.0

	for i in range(frames):
		var t: float = float(i) / MIX_RATE
		var progress: float = float(i) / float(maxi(frames, 1))
		var freq: float = lerpf(86.0, 28.0, minf(1.0, t / 0.09))
		phase += TAU * freq / MIX_RATE
		var slam: float = sin(phase) * minf(1.0, t / 0.005) * exp(-t * 15.0) * 0.72
		var clang: float = sin(TAU * 235.0 * t) * exp(-t * 28.0) * 0.16
		var raw_n: float = _rng.randf_range(-1.0, 1.0)
		lp += (raw_n - lp) * 0.18
		var rumble: float = lp * exp(-t * 22.0) * 0.28
		var fade_out: float = 1.0 - maxf(0.0, (progress - 0.85) / 0.15)
		var sample: float = clampf((slam + clang + rumble) * fade_out * _master_gain, -0.95, 0.95)
		playback.push_frame(Vector2(sample, sample))

	_push_silence_tail(playback, 48)


# --- Internal Helpers ---

func _acquire_playback(duration: float = 0.20) -> AudioStreamGeneratorPlayback:
	if _muted or _players.is_empty():
		return null

	var idx: int = _next_player_idx
	var player: AudioStreamPlayer = _players[idx]
	_next_player_idx = (_next_player_idx + 1) % _players.size()

	if player.playing:
		player.stop()
	player.play()
	if idx < _player_stop_timers.size():
		_player_stop_timers[idx] = duration + 0.06

	var playback: AudioStreamGeneratorPlayback = player.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		return null

	return playback


func _calc_frames(duration: float, playback: AudioStreamGeneratorPlayback) -> int:
	var target: int = int(round(duration * MIX_RATE))
	var available: int = playback.get_frames_available()
	return mini(target, maxi(0, available - 64))


func _push_silence_tail(playback: AudioStreamGeneratorPlayback, count: int) -> void:
	var to_push: int = mini(count, playback.get_frames_available())
	for _i in range(to_push):
		playback.push_frame(Vector2.ZERO)
