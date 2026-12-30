extends SceneTree
## Genera i suoni di battaglia in assets/sounds. Serve solo per rifarli da zero:
##   godot --headless --script res://tools/make_sounds.gd [-- --tutti]
## Senza --tutti scrive solo i file mancanti, cosi' le registrazioni messe a mano restano.
## Poi: godot --headless --import

const RATE := 22050
const OUT := "res://assets/sounds/"

## Uno strato: onda, frequenza iniziale e finale, durata, attacco, curva di spegnimento, volume, inizio.
## "noise" tiene ogni valore per RATE/frequenza campioni: piu' bassa la frequenza, piu' cupo il rumore.
enum { SINE, SQUARE, NOISE }

var _all := false
var _written := 0


func _initialize() -> void:
	_all = "--tutti" in OS.get_cmdline_user_args()
	for i in 3:
		var k: float = [1.0, 1.12, 0.9][i]
		# Colpi: schiocco, corpo e, salendo di peso, un tonfo piu' lungo e basso.
		_save("hit_light_%d" % (i + 1), i, [
			[NOISE, 9000, 5000, 0.03, 0.0, 1.0, 0.5, 0.0], [SQUARE, 420 * k, 170 * k, 0.08, 0.0, 2.0, 0.35, 0.0]], 0.55)
		_save("hit_medium_%d" % (i + 1), i, [
			[NOISE, 8000, 2500, 0.06, 0.0, 1.5, 0.5, 0.0], [SQUARE, 300 * k, 95 * k, 0.12, 0.0, 2.0, 0.3, 0.0],
			[SINE, 170 * k, 60 * k, 0.16, 0.002, 1.6, 0.8, 0.0]], 0.7)
		_save("hit_heavy_%d" % (i + 1), i, [
			[NOISE, 9000, 1500, 0.11, 0.0, 1.8, 0.6, 0.0], [SQUARE, 210 * k, 55 * k, 0.18, 0.0, 2.0, 0.3, 0.0],
			[SINE, 150 * k, 42 * k, 0.30, 0.002, 1.5, 1.0, 0.0]], 0.82)
		_save("hit_crush_%d" % (i + 1), i, [
			[NOISE, 10000, 900, 0.20, 0.0, 1.8, 0.7, 0.0], [SQUARE, 170 * k, 38 * k, 0.28, 0.0, 1.8, 0.3, 0.0],
			[SINE, 135 * k, 32 * k, 0.50, 0.002, 1.3, 1.1, 0.0], [NOISE, 1800, 500, 0.35, 0.02, 2.0, 0.35, 0.06]], 0.92)
		# Fendenti: solo aria, il volume sale e scende.
		_save("swing_light_%d" % (i + 1), i, [[NOISE, 3500 * k, 9000 * k, 0.11, 0.045, 1.5, 0.6, 0.0]], 0.4)
		_save("swing_heavy_%d" % (i + 1), i, [
			[NOISE, 1400 * k, 5200 * k, 0.20, 0.09, 1.5, 0.7, 0.0], [SINE, 90 * k, 160 * k, 0.18, 0.08, 1.5, 0.35, 0.0]], 0.5)
		# Versi: onda ruvida che vibra e scende.
		_save("growl_%d" % (i + 1), i, [
			[SQUARE, 150 * k, 82 * k, 0.32, 0.05, 1.2, 0.5, 0.0, 27.0], [SQUARE, 226 * k, 120 * k, 0.28, 0.05, 1.4, 0.25, 0.0, 31.0],
			[NOISE, 1300, 700, 0.30, 0.06, 1.3, 0.35, 0.0, 27.0]], 0.5)
	_save("element_slash", 1, [[NOISE, 11000, 11000, 0.09, 0.0, 2.2, 0.6, 0.0], [SINE, 2900, 1700, 0.12, 0.0, 2.0, 0.35, 0.0]], 0.6)
	_save("element_bite", 2, [[NOISE, 6000, 3000, 0.035, 0.0, 1.2, 0.8, 0.0], [NOISE, 4200, 1800, 0.06, 0.0, 1.4, 0.8, 0.055],
		[SQUARE, 240, 110, 0.05, 0.0, 1.5, 0.3, 0.055]], 0.65)
	_save("element_fire", 3, [[NOISE, 1500, 3800, 0.42, 0.05, 1.5, 0.8, 0.0, 19.0], [SINE, 95, 60, 0.35, 0.03, 1.4, 0.5, 0.0]], 0.6)
	_save("element_lightning", 4, [[NOISE, 11000, 7000, 0.22, 0.0, 1.4, 0.6, 0.0, 43.0], [SQUARE, 1500, 240, 0.20, 0.0, 1.6, 0.4, 0.0, 61.0]], 0.55)
	_save("element_rock", 5, [[NOISE, 2600, 700, 0.24, 0.0, 1.6, 0.8, 0.0], [NOISE, 1900, 900, 0.10, 0.0, 1.6, 0.5, 0.11],
		[SINE, 110, 50, 0.22, 0.0, 1.5, 0.7, 0.0]], 0.7)
	_save("element_spikes", 6, [[SINE, 3400, 3100, 0.16, 0.0, 2.4, 0.4, 0.0], [SINE, 4700, 4300, 0.12, 0.0, 2.4, 0.3, 0.02],
		[NOISE, 10000, 6000, 0.05, 0.0, 1.6, 0.5, 0.0]], 0.55)
	_save("element_wind", 7, [[NOISE, 2200, 6500, 0.34, 0.12, 1.5, 0.8, 0.0]], 0.5)
	_save("element_sand", 8, [[NOISE, 7500, 4200, 0.30, 0.02, 1.7, 0.7, 0.0, 33.0]], 0.5)
	_save("element_shock", 9, [[SINE, 210, 36, 0.48, 0.004, 1.4, 1.0, 0.0], [NOISE, 900, 400, 0.34, 0.01, 1.7, 0.4, 0.0]], 0.75)
	_save("element_orb", 10, [[SINE, 330, 940, 0.17, 0.01, 1.4, 0.7, 0.0], [SINE, 640, 1500, 0.12, 0.01, 1.6, 0.4, 0.07]], 0.5)
	# Parata: tonfo sordo; perfetta: rintocco chiaro; rotta: schianto che cade.
	_save("guard", 12, [[NOISE, 3200, 900, 0.07, 0.0, 1.6, 0.6, 0.0], [SQUARE, 190, 120, 0.09, 0.0, 1.8, 0.35, 0.0],
		[SINE, 240, 130, 0.12, 0.0, 1.6, 0.7, 0.0]], 0.6)
	_save("guard_perfect", 13, [[SINE, 1320, 1300, 0.42, 0.0, 2.0, 0.6, 0.0], [SINE, 1980, 1960, 0.34, 0.0, 2.2, 0.4, 0.02],
		[NOISE, 11000, 8000, 0.04, 0.0, 1.5, 0.5, 0.0]], 0.65)
	_save("guard_break", 14, [[NOISE, 9000, 1200, 0.32, 0.0, 1.5, 0.8, 0.0], [SQUARE, 620, 70, 0.38, 0.0, 1.5, 0.35, 0.0],
		[SINE, 180, 45, 0.40, 0.0, 1.4, 0.8, 0.0]], 0.85)
	# KO: botto, coda bassa e lungo sfogo d'aria sotto il rallentatore.
	_save("ko", 11, [[NOISE, 10000, 1200, 0.30, 0.0, 1.6, 0.8, 0.0], [SQUARE, 190, 34, 0.45, 0.0, 1.6, 0.3, 0.0],
		[SINE, 150, 28, 1.25, 0.002, 1.2, 1.2, 0.0], [NOISE, 1500, 350, 1.20, 0.10, 1.5, 0.35, 0.05]], 0.95)
	print("%d suoni scritti in %s" % [_written, OUT])
	quit()


func _save(name: String, seed_value: int, layers: Array, peak: float) -> void:
	var path := OUT + name + ".wav"
	if FileAccess.file_exists(path) and not _all:
		return
	var seconds := 0.0
	for layer: Array in layers:
		seconds = maxf(seconds, layer[3] + layer[7])
	var mix := PackedFloat32Array()
	mix.resize(int(RATE * (seconds + 0.01)))
	var random := RandomNumberGenerator.new()
	random.seed = 100 + seed_value
	for layer: Array in layers:
		_add(mix, layer, random)
	var top := 0.0001
	for sample in mix:
		top = maxf(top, absf(sample))
	var data := PackedByteArray()
	data.resize(mix.size() * 2)
	for i in mix.size():
		data.encode_s16(i * 2, int(mix[i] / top * peak * 32000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	stream.save_to_wav(path)
	_written += 1


func _add(mix: PackedFloat32Array, layer: Array, random: RandomNumberGenerator) -> void:
	var length: float = layer[3]
	var attack: float = layer[4]
	var first := int(layer[7] * RATE)
	var phase := 0.0
	var held := 0.0
	var smooth := 0.0
	for i in int(length * RATE):
		var t := i / (length * RATE)
		var frequency: float = lerpf(layer[1], layer[2], sqrt(t))
		phase += frequency / RATE
		var value := 0.0
		match int(layer[0]):
			SINE:
				value = sin(phase * TAU)
			SQUARE:
				value = 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
			NOISE:
				if phase >= 1.0:
					phase = fmod(phase, 1.0)
					held = random.randf_range(-1.0, 1.0)
				# Toglie lo sfrigolio dei gradini.
				smooth = lerpf(smooth, held, 0.6)
				value = smooth
		var envelope := pow(1.0 - t, layer[5])
		if attack > 0.0:
			envelope *= minf(i / (attack * RATE), 1.0)
		if layer.size() > 8: # Vibrazione, in cicli al secondo.
			envelope *= 0.65 + 0.35 * sin(i * TAU * layer[8] / RATE)
		mix[first + i] += value * envelope * layer[6]
