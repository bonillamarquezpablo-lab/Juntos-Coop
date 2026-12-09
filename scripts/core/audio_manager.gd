extends Node

const SAMPLE_RATE: int = 22050
const MASTER_GAIN: float = 0.18

var _player: AudioStreamPlayer
var _ready_audio: bool = false

func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.name = "GameSFX"
	_player.bus = "Master"
	add_child(_player)
	_ready_audio = true

func play_ui() -> void:
	_play_tone([740.0], 0.045, 0.12)

func play_confirm() -> void:
	_play_tone([523.25, 783.99], 0.12, 0.16)

func play_pickup() -> void:
	_play_tone([659.25, 880.0, 1174.66], 0.18, 0.19)

func play_checkpoint() -> void:
	_play_tone([392.0, 587.33, 783.99], 0.24, 0.17)

func play_victory() -> void:
	_play_tone([523.25, 659.25, 783.99, 1046.5], 0.42, 0.18)

func _play_tone(frequencies: Array[float], duration: float, gain: float) -> void:
	if not _ready_audio or not is_instance_valid(_player):
		return
	var sample_count := maxi(int(SAMPLE_RATE * duration), 1)
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)
	for index: int in range(sample_count):
		var time := float(index) / float(SAMPLE_RATE)
		var phase := 0.0
		for frequency: float in frequencies:
			phase += sin(TAU * frequency * time)
		phase /= float(frequencies.size())
		var attack := minf(float(index) / 180.0, 1.0)
		var release := pow(maxf(1.0 - float(index) / float(sample_count), 0.0), 1.7)
		var sample := clampf(phase * attack * release * gain * MASTER_GAIN * 32767.0, -32767.0, 32767.0)
		pcm.encode_s16(index * 2, int(sample))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = pcm
	_player.stop()
	_player.stream = stream
	_player.play()
