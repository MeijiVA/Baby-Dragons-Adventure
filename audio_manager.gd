extends Node

const MIX_RATE := 44100.0

var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _tones: Array[Dictionary] = []
var _music_notes: Array[float] = []
var _music_index := 0
var _music_timer := 0.0
var _music_enabled := false


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_player = AudioStreamPlayer.new()
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = MIX_RATE
	stream.buffer_length = 0.12
	_player.stream = stream
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback


func _exit_tree() -> void:
	if is_instance_valid(_player):
		_player.stop()
		_player.stream = null
		_player.free()
	_playback = null
	_player = null


func _process(delta: float) -> void:
	if _playback == null:
		return
	if _music_enabled:
		_music_timer -= delta
		if _music_timer <= 0.0:
			play_tone(_music_notes[_music_index], 0.30, 0.025, 0)
			_music_index = (_music_index + 1) % _music_notes.size()
			_music_timer = 0.34
	var frames_available := _playback.get_frames_available()
	var expired_tones: Dictionary = {}
	for frame_index in range(frames_available):
		var sample := 0.0
		for tone_index in range(_tones.size()):
			var tone: Dictionary = _tones[tone_index]
			var elapsed := float(tone["elapsed"])
			var duration := float(tone["duration"])
			var frequency := float(tone["frequency"])
			var end_frequency := float(tone["end_frequency"])
			if duration > 0.0:
				frequency = lerpf(frequency, end_frequency, clampf(elapsed / duration, 0.0, 1.0))
			var phase := float(tone["phase"]) + TAU * frequency / MIX_RATE
			var wave_sample := sin(phase)
			match int(tone["wave"]):
				1:
					wave_sample = 1.0 if wave_sample >= 0.0 else -1.0
				2:
					wave_sample = fmod(phase / TAU, 1.0) * 2.0 - 1.0
			var attack := minf(1.0, elapsed / 0.012)
			var release := minf(1.0, (duration - elapsed) / 0.045)
			var envelope := maxf(0.0, attack * release)
			sample += wave_sample * float(tone["volume"]) * envelope
			tone["phase"] = phase
			tone["elapsed"] = elapsed + 1.0 / MIX_RATE
			if elapsed + 1.0 / MIX_RATE >= duration:
				expired_tones[tone_index] = true
		_playback.push_frame(Vector2(sample, sample))
	var expired_indices := expired_tones.keys()
	expired_indices.sort()
	expired_indices.reverse()
	for tone_index in expired_indices:
		if tone_index >= 0 and tone_index < _tones.size():
			_tones.remove_at(tone_index)


func play_tone(
	frequency: float,
	duration: float,
	volume: float,
	wave: int,
	end_frequency: float = -1.0
) -> void:
	if _playback == null:
		return
	if end_frequency < 0.0:
		end_frequency = frequency
	_tones.append({
		"frequency": frequency,
		"end_frequency": end_frequency,
		"duration": duration,
		"volume": volume,
		"wave": wave,
		"elapsed": 0.0,
		"phase": 0.0
	})


func play_sfx(sound_name: String) -> void:
	match sound_name:
		"jump":
			play_tone(380.0, 0.11, 0.12, 0, 560.0)
		"dash":
			play_tone(260.0, 0.16, 0.13, 2, 78.0)
		"shoot":
			play_tone(720.0, 0.10, 0.11, 1, 520.0)
		"coin":
			play_tone(880.0, 0.08, 0.12, 0)
			play_tone(1320.0, 0.10, 0.10, 0)
		"stomp":
			play_tone(180.0, 0.10, 0.20, 1, 90.0)
		"hurt":
			play_tone(115.0, 0.24, 0.22, 2, 72.0)
		"enemy_hit":
			play_tone(220.0, 0.08, 0.10, 1, 150.0)
		"enemy_defeat":
			play_tone(310.0, 0.12, 0.15, 0, 470.0)
		"boss_hit":
			play_tone(150.0, 0.13, 0.18, 2, 110.0)
		"boss_defeat":
			play_tone(260.0, 0.16, 0.16, 0, 520.0)
			play_tone(520.0, 0.20, 0.13, 0, 780.0)
		"boss_intro":
			play_tone(130.0, 0.18, 0.16, 2, 92.0)
			play_tone(196.0, 0.24, 0.12, 0, 260.0)
		"boss_windup":
			play_tone(155.0, 0.50, 0.12, 2, 390.0)
		"boss_swing":
			play_tone(520.0, 0.20, 0.15, 2, 96.0)
		"cage_release":
			play_tone(392.0, 0.14, 0.13, 0, 523.0)
			play_tone(523.0, 0.18, 0.14, 0, 784.0)
		"checkpoint":
			play_tone(660.0, 0.10, 0.10, 0)
			play_tone(880.0, 0.14, 0.10, 0)
		"shop":
			play_tone(520.0, 0.10, 0.10, 0)
			play_tone(780.0, 0.12, 0.10, 0)
		"level_complete":
			play_tone(440.0, 0.16, 0.12, 0, 660.0)
			play_tone(660.0, 0.18, 0.12, 0, 880.0)


func play_music(level: int) -> void:
	var patterns := [
		[220.0, 277.0, 330.0, 277.0],
		[196.0, 247.0, 294.0, 247.0],
		[165.0, 196.0, 247.0, 196.0],
		[130.0, 165.0, 196.0, 165.0]
	]
	var pattern: Array[float] = []
	for note in patterns[clampi(level, 1, 4) - 1]:
		pattern.append(float(note))
	_music_notes = pattern
	_music_index = 0
	_music_timer = 0.0
	_music_enabled = true


func play_menu_music() -> void:
	_music_notes = [
		261.63, 329.63, 392.0, 329.63,
		293.66, 349.23, 440.0, 349.23
	]
	_music_index = 0
	_music_timer = 0.0
	_music_enabled = true


func stop_music() -> void:
	_music_enabled = false
