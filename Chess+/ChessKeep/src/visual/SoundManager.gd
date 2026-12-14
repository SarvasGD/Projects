extends Node

## Lightweight procedural audio for Chess Keep. No imported sound files are required.
signal enabled_changed(enabled: bool)

const SAMPLE_RATE: int = 22050

class ToneVoice:
	var frequency_start: float = 440.0
	var frequency_end: float = 440.0
	var phase: float = 0.0
	var age: float = 0.0
	var duration: float = 0.1
	var delay: float = 0.0
	var gain: float = 0.1


var enabled: bool = true
var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _voices: Array[ToneVoice] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name().to_lower() == "headless":
		return
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = SAMPLE_RATE
	generator.buffer_length = 0.18
	_player = AudioStreamPlayer.new()
	_player.name = "ProceduralAudioPlayer"
	_player.stream = generator
	_player.volume_db = -4.0
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback


func _exit_tree() -> void:
	if _player != null:
		_player.stop()
	_playback = null
	_voices.clear()
	_player = null


func set_enabled(value: bool) -> void:
	if enabled == value:
		return
	enabled = value
	if not enabled:
		_voices.clear()
	enabled_changed.emit(enabled)


func toggle_enabled() -> bool:
	set_enabled(not enabled)
	return enabled


func play_piece_place() -> void:
	_queue_tone(1320.0, 780.0, 0.065, 0.14)
	_queue_tone(880.0, 650.0, 0.055, 0.075, 0.008)


func play_board_impact() -> void:
	_queue_tone(118.0, 48.0, 0.26, 0.25)
	_queue_tone(210.0, 92.0, 0.17, 0.11, 0.012)


func play_check_alarm() -> void:
	_queue_tone(880.0, 760.0, 0.105, 0.14)
	_queue_tone(1120.0, 940.0, 0.105, 0.13, 0.12)
	_queue_tone(880.0, 760.0, 0.105, 0.14, 0.24)


func play_timer_tick() -> void:
	_queue_tone(1540.0, 1080.0, 0.042, 0.095)


func play_victory() -> void:
	_queue_tone(523.25, 523.25, 0.44, 0.12)
	_queue_tone(659.25, 659.25, 0.44, 0.11, 0.07)
	_queue_tone(783.99, 783.99, 0.5, 0.11, 0.14)
	_queue_tone(1046.5, 988.0, 0.42, 0.075, 0.42)


func play_defeat() -> void:
	_queue_tone(392.0, 330.0, 0.32, 0.12)
	_queue_tone(311.0, 262.0, 0.42, 0.13, 0.22)
	_queue_tone(220.0, 196.0, 0.54, 0.11, 0.48)


func play_draw() -> void:
	_queue_tone(440.0, 440.0, 0.34, 0.10)
	_queue_tone(554.37, 554.37, 0.38, 0.09, 0.08)


func _queue_tone(
	frequency_start: float,
	frequency_end: float,
	duration: float,
	gain: float,
	delay: float = 0.0
) -> void:
	if not enabled or duration <= 0.0:
		return
	var voice := ToneVoice.new()
	voice.frequency_start = frequency_start
	voice.frequency_end = frequency_end
	voice.duration = duration
	voice.gain = gain
	voice.delay = delay
	_voices.append(voice)


func _process(_delta: float) -> void:
	if _player == null:
		return
	if _playback == null:
		_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback
	if _playback == null:
		return

	var available_frames: int = _playback.get_frames_available()
	for _frame_index in range(available_frames):
		var mixed_sample: float = 0.0
		if enabled:
			for voice_index in range(_voices.size() - 1, -1, -1):
				var voice: ToneVoice = _voices[voice_index]
				voice.age += 1.0 / float(SAMPLE_RATE)
				var elapsed: float = voice.age - voice.delay
				if elapsed < 0.0:
					continue
				if elapsed >= voice.duration:
					_voices.remove_at(voice_index)
					continue
				var progress: float = clampf(elapsed / voice.duration, 0.0, 1.0)
				var attack_duration: float = maxf(0.004, minf(0.018, voice.duration * 0.22))
				var attack: float = clampf(elapsed / attack_duration, 0.0, 1.0)
				var release: float = pow(1.0 - progress, 1.65)
				var frequency: float = lerpf(voice.frequency_start, voice.frequency_end, progress)
				var sample: float = sin(voice.phase) * voice.gain * attack * release
				voice.phase = fposmod(voice.phase + TAU * frequency / float(SAMPLE_RATE), TAU)
				mixed_sample += sample
		mixed_sample = clampf(mixed_sample, -0.92, 0.92)
		_playback.push_frame(Vector2(mixed_sample, mixed_sample))
