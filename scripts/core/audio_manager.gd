extends Node

const SAMPLE_RATE: int = 22050
const MASTER_GAIN: float = 0.18

var _player: AudioStreamPlayer
var _footstep_streams: Array[AudioStreamWAV] = []
var _footstep_serial: int = 0
var _ready_audio: bool = false

func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.name = "GameSFX"
	_player.bus = "Master"
	add_child(_player)
	_footstep_streams.append(_build_footstep_stream(0))
	_footstep_streams.append(_build_footstep_stream(1))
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


func play_footstep(world_position: Vector3, intensity: float, side: int = 0) -> void:
	if not _ready_audio or _footstep_streams.size() < 2:
		return
	_footstep_serial += 1
	var emitter := AudioStreamPlayer3D.new()
	emitter.name = "Footstep3D_%d" % _footstep_serial
	emitter.bus = "Master"
	emitter.unit_size = 8.0
	emitter.max_distance = 28.0
	emitter.volume_db = linear_to_db(clampf(intensity * 0.48, 0.07, 0.46))
	emitter.pitch_scale = 0.97 if side < 0 else 1.035
	emitter.stream = _footstep_streams[0 if side < 0 else 1]
	add_child(emitter)
	emitter.global_position = world_position
	emitter.finished.connect(emitter.queue_free)
	emitter.play()

func get_footstep_report() -> Dictionary:
	return {
		"variants": _footstep_streams.size(),
		"emitter_count": _footstep_serial,
		"sample_rate": SAMPLE_RATE
	}

func _build_footstep_stream(variant: int) -> AudioStreamWAV:
	var duration := 0.112
	var sample_count := int(SAMPLE_RATE * duration)
	var random := RandomNumberGenerator.new()
	random.seed = 20261220 + variant * 997
	var low_frequency := 72.0 if variant == 0 else 84.0
	var mid_frequency := 138.0 if variant == 0 else 164.0
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)
	for index: int in range(sample_count):
		var time := float(index) / float(SAMPLE_RATE)
		var attack := minf(time * 760.0, 1.0)
		var body_envelope := exp(-time * (34.0 if variant == 0 else 39.0))
		var transient_envelope := exp(-time * 92.0)
		var body_thump := sin(TAU * low_frequency * time) * 0.56
		var mid_thud := sin(TAU * mid_frequency * time + 0.28) * 0.17
		var heel_tick := sin(TAU * (620.0 if variant == 0 else 790.0) * time) * 0.055 * transient_envelope
		var surface_grain := random.randf_range(-1.0, 1.0) * 0.24 * transient_envelope
		var sample_value := (body_thump + mid_thud) * body_envelope
		sample_value = (sample_value + heel_tick + surface_grain) * attack
		var sample := clampf(sample_value * 0.76 * 32767.0, -32767.0, 32767.0)
		pcm.encode_s16(index * 2, int(sample))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = pcm
	return stream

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
