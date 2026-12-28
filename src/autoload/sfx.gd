extends Node
## Effetti sonori a 8 bit sintetizzati all'avvio, piu' i suoni registrati di singole mosse.

const RATE := 22050
const VOICES := 10

var _streams: Dictionary[StringName, AudioStreamWAV] = {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# nome: frequenza iniziale, finale, durata, quota di rumore, volume
	_streams[&"jump"] = _synth(260, 620, 0.13, 0.0, 0.30)
	_streams[&"land"] = _synth(150, 60, 0.08, 0.5, 0.30)
	_streams[&"swing"] = _synth(520, 180, 0.09, 0.8, 0.22)
	_streams[&"special"] = _synth(180, 760, 0.20, 0.25, 0.30)
	_streams[&"hit"] = _synth(330, 90, 0.13, 0.55, 0.45)
	_streams[&"heavy"] = _synth(220, 38, 0.30, 0.6, 0.60)
	_streams[&"roar"] = _synth(150, 48, 0.55, 0.5, 0.60)
	_streams[&"ko"] = _synth(700, 35, 0.85, 0.45, 0.60)
	_streams[&"move"] = _synth(440, 520, 0.05, 0.0, 0.22)
	_streams[&"select"] = _synth(520, 1040, 0.14, 0.0, 0.28)
	_streams[&"count"] = _synth(440, 440, 0.14, 0.0, 0.30)
	_streams[&"fight"] = _synth(660, 990, 0.38, 0.05, 0.35)
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)


func play(sound: StringName, pitch_variation := 0.06) -> void:
	if not _streams.has(sound):
		return
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = _streams[sound]
	voice.volume_db = 0.0
	voice.pitch_scale = randf_range(1.0 - pitch_variation, 1.0 + pitch_variation)
	voice.play()


## Suono registrato di una mossa.
func play_stream(stream: AudioStream, volume_db := -4.0, pitch := 1.0) -> void:
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = stream
	voice.volume_db = volume_db
	voice.pitch_scale = pitch
	voice.play()


func _synth(from: float, to: float, seconds: float, noise: float, volume: float) -> AudioStreamWAV:
	var count := int(RATE * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	var noise_value := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in count:
		var t := float(i) / count
		phase += lerpf(from, to, sqrt(t)) / RATE
		if i % 5 == 0:
			noise_value = rng.randf_range(-1.0, 1.0)
		var square := 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
		var sample := lerpf(square, noise_value, noise) * pow(1.0 - t, 1.6) * volume
		data.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 32000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream
