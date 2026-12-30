extends Node
## Suoni: quelli dei menu sono sintetizzati all'avvio, quelli della battaglia sono file in assets/sounds
## (i primi generati da tools/make_sounds.gd: si possono sostituire con registrazioni, stesso nome).

const RATE := 22050
const VOICES := 16
const FOLDER := "res://assets/sounds/"
## Danno minimo di ogni peso, dal piu' leggero, con tre varianti ciascuno.
const WEIGHTS := {&"light": 0.0, &"medium": 6.0, &"heavy": 9.0, &"crush": 13.0}
const VARIANTS := 3
## Voce dell'elemento, suonata sopra il colpo e all'inizio delle mosse.
const ELEMENTS := {
	AttackData.Effect.SLASH: &"slash", AttackData.Effect.BITE: &"bite", AttackData.Effect.FIRE: &"fire",
	AttackData.Effect.FLAME: &"fire", AttackData.Effect.LIGHTNING: &"lightning", AttackData.Effect.IMPACT: &"rock",
	AttackData.Effect.ROCK: &"rock", AttackData.Effect.SPIKES: &"spikes", AttackData.Effect.QUILL: &"spikes",
	AttackData.Effect.WIND: &"wind", AttackData.Effect.SAND: &"sand", AttackData.Effect.SHOCKWAVE: &"shock",
	AttackData.Effect.ORB: &"orb",
}

var _streams: Dictionary[StringName, AudioStreamWAV] = {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
## Suoni della battaglia per nome, e ultima variante usata di ogni gruppo.
var _files: Dictionary[StringName, AudioStream] = {}
var _last: Dictionary[StringName, int] = {}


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
	for weight: StringName in WEIGHTS:
		_load_group("hit_" + weight)
	for group: String in ["swing_light", "swing_heavy", "growl"]:
		_load_group(group)
	for element: StringName in ELEMENTS.values():
		_files[element] = load(FOLDER + "element_%s.wav" % element)
	for sound: StringName in [&"ko", &"guard", &"guard_perfect", &"guard_break"]:
		_files[sound] = load(FOLDER + "%s.wav" % sound)
	# Un colpo forte somma piu' voci: il limitatore evita che gracchi.
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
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


## Colpo a segno: peso secondo i danni, piu' la voce dell'elemento.
func play_hit(damage: float, effect: AttackData.Effect, pitch := 1.0) -> void:
	var weight := weight_of(damage)
	_play_variant("hit_" + weight, -3.0 if weight == &"light" else 0.0, pitch * randf_range(0.96, 1.04))
	if ELEMENTS.has(effect):
		play_stream(_files[ELEMENTS[effect]], -7.0, randf_range(0.95, 1.08))


## Inizio di una mossa: il fendente dipende dal peso, il tono dalla creatura; le speciali hanno anche elemento e verso.
func play_attack(attack: AttackData, voice_pitch: float) -> void:
	_play_variant("swing_heavy" if attack.damage >= WEIGHTS[&"heavy"] else "swing_light", -8.0, voice_pitch * randf_range(0.95, 1.05))
	if String(attack.slot).begins_with("special"):
		_play_variant("growl", -9.0, voice_pitch * randf_range(0.97, 1.03))
		if ELEMENTS.has(attack.effect):
			play_stream(_files[ELEMENTS[attack.effect]], -11.0, voice_pitch)


func play_ko() -> void:
	play_stream(_files[&"ko"], 0.0)


func play_guard(sound: StringName) -> void:
	play_stream(_files[sound], -2.0, randf_range(0.95, 1.06))


static func weight_of(damage: float) -> StringName:
	var found := &"light"
	for weight: StringName in WEIGHTS:
		if damage >= WEIGHTS[weight]:
			found = weight
	return found


func _load_group(group: String) -> void:
	for i in VARIANTS:
		_files[StringName("%s_%d" % [group, i + 1])] = load(FOLDER + "%s_%d.wav" % [group, i + 1])


## Mai la stessa variante due volte di fila.
func _play_variant(group: String, volume_db: float, pitch: float) -> void:
	var pick := (_last.get(StringName(group), 0) as int + randi_range(1, VARIANTS - 1)) % VARIANTS
	_last[StringName(group)] = pick
	play_stream(_files[StringName("%s_%d" % [group, pick + 1])], volume_db, pitch)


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
