extends SceneTree
## Sagome temporanee dei combattenti senza disegni definitivi: una striscia PNG per animazione.
## Uso: godot --headless --script res://tools/generate_silhouettes.gd
## Sostituite dalle pose di modelli_base (tools/use_base_models.gd): servono solo per nuove creature senza disegni.
## Una cartella con un file "definitivo.txt" non viene toccata.

const CELL := Vector2i(128, 96)
const FEET := Vector2(64, 84)
const OUTLINE := Color("17101f")
const COUNTS := {"idle": 4, "walk": 4, "run": 4, "jump": 1, "fall": 1, "land": 2, "hurt": 1, "tumble": 4,
	"ko": 4, "stun": 2, "victory": 4}
const MOVES := ["neutral", "forward", "up", "down", "backward"]

## Parti: [gruppo, forma, dati, tinta]. Coordinate dai piedi, y negativa verso l'alto.
## Forme: e = ellisse [x, y, rx, ry, gradi], p = poligono [x, y, ...], l = segmento [x1, y1, x2, y2, spessore].
## Tinte: b base, d scura, l chiara, a accento, w bianco, k nero. L'ordine e' dal fondo al primo piano.
const LOOKS := {
	"gale_crown": {"accent": "f4f0c8", "pivots": {"head": [16, -20], "tail": [-16, -17], "wing": [0, -20]}, "parts": [
		["tail", "p", [-14, -20, -34, -26, -50, -16, -36, -20, -15, -14], "d"],
		["wing", "p", [-6, -20, -22, -40, -4, -52, 8, -24], "d"], ["wing", "p", [2, -20, 6, -46, 24, -44, 14, -20], "b"],
		["body", "e", [0, -17, 22, 9, 0], "b"], ["body", "p", [-12, -12, -20, 0, 2, -4, 8, -10], "l"],
		["body", "p", [2, -11, 10, 0, 20, -4, 14, -13], "l"], ["head", "e", [20, -20, 8, 7, 0], "b"],
		["head", "p", [26, -23, 36, -17, 26, -15], "a"], ["head", "l", [15, -26, 12, -36, 2], "a"],
		["head", "l", [19, -27, 18, -39, 2], "a"], ["head", "l", [23, -26, 25, -36, 2], "a"], ["head", "e", [22, -21, 1.6, 1.6, 0], "k"]]},
	"solar_ram": {"accent": "ffe08a", "pivots": {"head": [18, -26], "tail": [-20, -24], "wing": [0, -24]}, "parts": [
		["legb", "l", [-12, -14, -13, 0, 6], "d"], ["legf", "l", [14, -14, 15, 0, 6], "d"],
		["tail", "l", [-20, -24, -27, -18, 4], "b"], ["body", "e", [-1, -23, 23, 14, 0], "b"],
		["legf", "l", [-16, -14, -18, 0, 6], "b"], ["legb", "l", [10, -14, 10, 0, 6], "b"],
		["body", "p", [-14, -27, -8, -27, -8, -18, -14, -18], "a"], ["body", "p", [-5, -28, 1, -28, 1, -18, -5, -18], "a"],
		["body", "p", [4, -27, 10, -27, 10, -18, 4, -18], "a"], ["head", "e", [25, -28, 10, 8, 20], "b"],
		["head", "e", [18, -34, 11, 11, 0], "l"], ["head", "e", [18, -34, 7, 7, 0], "d"], ["head", "e", [18, -34, 3, 3, 0], "a"],
		["head", "e", [28, -30, 1.6, 1.6, 0], "k"]]},
	"savage_rex": {"accent": "fff0d0", "pivots": {"head": [14, -28], "tail": [-16, -26], "wing": [0, -34]}, "parts": [
		["legb", "l", [-8, -16, -12, 0, 8], "d"], ["legf", "l", [8, -16, 12, 0, 8], "d"],
		["tail", "l", [-16, -24, -28, -30, 3], "b"], ["body", "e", [0, -24, 19, 14, -15], "b"],
		["wing", "p", [-16, -30, -14, -46, -6, -38, 0, -52, 6, -40, 14, -48, 12, -32], "a"],
		["body", "e", [6, -30, 12, 10, 20], "l"], ["legf", "l", [-4, -14, -6, 0, 8], "b"],
		["head", "e", [20, -28, 11, 8, 10], "b"], ["head", "e", [30, -25, 5, 5, 0], "d"],
		["head", "l", [24, -22, 32, -30, 3], "w"], ["head", "l", [32, -30, 38, -29, 3], "w"], ["head", "l", [38, -29, 37, -35, 2], "w"],
		["head", "e", [21, -31, 1.6, 1.6, 0], "k"]]},
	"shadow_razor": {"accent": "e8d4ff", "pivots": {"head": [11, -22], "tail": [-13, -16], "wing": [12, -26]}, "parts": [
		["wing", "p", [10, -26, -4, -42, -22, -46, -8, -34, 6, -24], "d"], ["wing", "p", [14, -26, 8, -46, -6, -56, 14, -48, 19, -26], "a"],
		["legb", "l", [-10, -12, 2, 0, 5], "d"], ["tail", "e", [-16, -16, 4, 4, 0], "l"],
		["body", "e", [-2, -14, 14, 8, -15], "b"], ["legf", "l", [-8, -10, 4, -1, 6], "a"], ["legf", "l", [9, -10, 14, 0, 3], "b"],
		["head", "e", [14, -23, 8, 7, 0], "b"], ["head", "e", [21, -21, 3, 3, 0], "l"], ["head", "e", [16, -24, 2, 2, 0], "w"]]},
	"thunder_ape": {"accent": "c86a2c", "pivots": {"head": [8, -36], "tail": [-12, -20], "wing": [4, -32]}, "parts": [
		["legb", "l", [-8, -14, -11, 0, 7], "d"], ["wing", "l", [-6, -32, -18, -14, 6], "d"], ["wing", "l", [-18, -14, -14, 0, 6], "d"],
		["wing", "p", [-19, -7, -9, -7, -9, -3, -19, -3], "a"], ["body", "e", [-2, -26, 13, 14, 15], "b"], ["body", "e", [2, -23, 8, 9, 15], "l"],
		["legf", "l", [4, -14, 5, 0, 7], "b"], ["head", "e", [9, -39, 10, 9, 0], "b"], ["head", "p", [6, -47, 18, -44, 17, -32, 8, -31], "a"],
		["head", "e", [13, -40, 2, 2, 0], "w"], ["wing", "l", [8, -32, 24, -20, 7], "b"], ["wing", "l", [24, -20, 22, -2, 7], "b"],
		["wing", "p", [17, -10, 28, -10, 28, -5, 17, -5], "a"]]},
	"abyss_leviathan": {"accent": "c8f8ff", "pivots": {"head": [18, -18], "tail": [-18, -9], "wing": [0, -14]}, "parts": [
		["tail", "p", [-16, -14, -34, -12, -46, -26, -44, -8, -50, 0, -34, -3, -16, -4], "b"],
		["wing", "p", [-12, -14, -20, -34, -8, -30, 0, -40, 6, -28, 14, -30, 8, -14], "a"],
		["body", "e", [-2, -9, 24, 9, 0], "b"], ["body", "e", [0, -5, 20, 4, 0], "l"], ["body", "l", [12, -10, 24, -24, 9], "b"],
		["wing", "p", [2, -7, -6, 0, 14, -1, 12, -8], "a"], ["head", "e", [27, -26, 10, 6, 10], "b"], ["head", "p", [34, -30, 46, -24, 34, -21], "d"],
		["head", "p", [18, -30, 12, -42, 26, -31], "a"], ["head", "e", [22, -17, 4, 4, 0], "a"], ["head", "e", [28, -17, 4, 4, 0], "a"],
		["head", "e", [29, -28, 1.6, 1.6, 0], "k"]]},
	"bubble_spirit": {"accent": "d8f6ff", "pivots": {"head": [6, -22], "tail": [-12, -10], "wing": [4, -30]}, "parts": [
		["legb", "l", [-10, -8, -18, -14, 6], "d"], ["legb", "l", [-18, -14, -14, 0, 5], "d"], ["body", "e", [-2, -13, 15, 12, -10], "b"],
		["body", "e", [2, -9, 11, 8, 0], "l"], ["legf", "l", [8, -10, 13, 0, 4], "b"], ["legf", "e", [14, -1.5, 5, 2, 0], "a"], ["legb", "e", [-13, -1.5, 6, 2, 0], "a"],
		["wing", "l", [4, -30, -4, -50, 1.6], "d"], ["wing", "l", [10, -30, 18, -50, 1.6], "d"], ["wing", "e", [-4, -51, 3, 3, 0], "a"], ["wing", "e", [18, -51, 3, 3, 0], "a"],
		["head", "e", [7, -26, 13, 8, 0], "b"], ["head", "e", [2, -33, 4.5, 4.5, 0], "w"], ["head", "e", [13, -33, 4.5, 4.5, 0], "w"],
		["head", "e", [3, -33, 2, 2.6, 0], "k"], ["head", "e", [14, -33, 2, 2.6, 0], "k"], ["body", "e", [-6, -19, 4, 4, 0], "a"], ["body", "e", [2, -17, 4, 4, 0], "a"], ["body", "e", [10, -18, 4, 4, 0], "a"]]},
	"blast_fist": {"accent": "8a4fb8", "pivots": {"head": [2, -36], "tail": [-14, -20], "wing": [2, -26]}, "parts": [
		["legb", "l", [-10, -14, -18, 0, 4], "a"], ["legf", "l", [-4, -14, -7, 0, 4], "a"], ["legb", "l", [5, -14, 6, 0, 4], "a"], ["legf", "l", [10, -14, 17, 0, 4], "a"],
		["wing", "l", [-8, -26, -20, -34, 5], "a"], ["wing", "e", [-23, -39, 9, 8, 0], "l"], ["wing", "e", [-23, -39, 4, 4, 0], "b"],
		["body", "e", [0, -23, 16, 14, 0], "a"], ["body", "p", [-10, -30, 10, -30, 6, -14, -6, -14], "d"],
		["head", "l", [-3, -35, -4, -43, 2], "a"], ["head", "l", [5, -35, 7, -43, 2], "a"], ["head", "e", [-4, -44, 2.6, 2.6, 0], "w"], ["head", "e", [7, -44, 2.6, 2.6, 0], "w"],
		["wing", "l", [10, -26, 21, -28, 5], "a"], ["wing", "e", [28, -30, 11, 9, 0], "l"], ["wing", "p", [32, -40, 42, -35, 34, -31], "l"], ["wing", "e", [27, -30, 5, 5, 0], "b"]]},
	"inferno_blade": {"accent": "fff0a0", "pivots": {"head": [12, -40], "tail": [-10, -22], "wing": [8, -30]}, "parts": [
		["legb", "l", [-4, -20, -18, 0, 4], "d"], ["legf", "l", [0, -20, 4, 0, 4], "d"], ["legb", "l", [4, -20, 18, 0, 4], "b"],
		["tail", "l", [-8, -22, -24, -36, 5], "b"], ["tail", "p", [-28, -34, -34, -64, 10, -70, -18, -58, -20, -36], "k"], ["tail", "l", [-31, -60, 2, -68, 2], "a"],
		["body", "e", [-4, -22, 13, 8, -20], "b"], ["body", "l", [2, -26, 11, -40, 7], "b"],
		["wing", "l", [8, -34, 20, -24, 4], "l"], ["wing", "p", [18, -25, 32, -40, 26, -20], "l"],
		["head", "p", [6, -46, 22, -46, 15, -34], "b"], ["head", "e", [9, -45, 3, 3, 0], "a"], ["head", "e", [19, -45, 3, 3, 0], "a"]]},
	"spike_tyrant": {"accent": "c4a0ff", "pivots": {"head": [22, -18], "tail": [-24, -12], "wing": [0, -28]}, "parts": [
		["legb", "l", [-14, -10, -15, 0, 9], "d"], ["legf", "l", [15, -10, 16, 0, 9], "d"], ["tail", "p", [-20, -16, -40, -8, -44, -16, -46, -3, -20, -6], "b"],
		["wing", "p", [-18, -28, -20, -46, -14, -50, -8, -46, -8, -30], "a"], ["wing", "p", [-6, -32, -6, -54, 0, -59, 6, -54, 6, -32], "a"], ["wing", "p", [8, -30, 9, -45, 14, -49, 19, -44, 18, -26], "a"],
		["body", "e", [-1, -21, 26, 15, 0], "d"], ["body", "p", [-20, -20, -12, -31, 0, -34, 12, -31, 20, -20], "b"], ["body", "p", [-24, -12, 24, -12, 18, -6, -18, -6], "l"],
		["legf", "l", [-9, -8, -9, 0, 9], "b"], ["legb", "l", [9, -8, 10, 0, 9], "b"], ["head", "e", [28, -19, 9, 7, 0], "b"], ["head", "p", [34, -23, 42, -17, 33, -14], "l"], ["head", "e", [30, -21, 1.6, 1.6, 0], "k"]]},
	"plague_eclipse": {"accent": "f6e8a8", "pivots": {"head": [8, -30], "tail": [-6, -14], "wing": [0, -26]}, "parts": [
		["wing", "p", [0, -28, -14, -58, -38, -56, -34, -34, -4, -20], "d"], ["wing", "p", [-2, -22, -34, -28, -28, -6, -10, -8], "b"],
		["wing", "e", [-22, -46, 6, 6, 0], "a"], ["wing", "e", [-22, -46, 3, 3, 0], "k"], ["wing", "e", [-21, -19, 5, 5, 0], "a"], ["wing", "e", [-21, -19, 2.4, 2.4, 0], "k"],
		["tail", "e", [-4, -12, 6, 11, 25], "d"], ["legb", "l", [0, -16, -4, 0, 2], "d"], ["legf", "l", [5, -16, 9, 0, 2], "d"], ["body", "e", [3, -23, 8, 10, 15], "l"],
		["head", "e", [9, -34, 7, 6, 0], "b"], ["head", "l", [10, -39, 15, -52, 2], "a"], ["head", "l", [15, -52, 24, -54, 2], "a"], ["head", "l", [6, -39, 5, -53, 2], "a"], ["head", "l", [5, -53, 12, -58, 2], "a"],
		["head", "e", [12, -35, 2.4, 2.4, 0], "k"]]},
}


func _initialize() -> void:
	var colors := {}
	for entry: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://concept/kit/data/roster.json")):
		colors[entry.id] = Color(entry.color)
	var only := OS.get_cmdline_user_args()
	for id: String in LOOKS:
		var folder := "res://assets/creatures/%s" % id
		if (not only.is_empty() and id not in only) or FileAccess.file_exists(folder + "/definitivo.txt"):
			continue
		DirAccess.make_dir_recursive_absolute(folder)
		_generate(LOOKS[id], colors[id], folder)
		print(id)
	quit()


func _generate(look: Dictionary, base: Color, folder: String) -> void:
	var tints := {"b": base, "d": base.darkened(0.35), "l": base.lightened(0.3), "a": Color(look.accent),
		"w": Color("fbf6ea"), "k": Color("2a1d33")}
	for anim: String in COUNTS:
		_strip(look, tints, anim, COUNTS[anim]).save_png("%s/%s.png" % [folder, anim])
	for button: String in ["normal", "special"]:
		for move: String in MOVES:
			_strip(look, tints, "%s_%s" % [button, move], 6).save_png("%s/%s_%s.png" % [folder, button, move])


func _strip(look: Dictionary, tints: Dictionary, anim: String, count: int) -> Image:
	var strip := Image.create_empty(CELL.x * count, CELL.y, false, Image.FORMAT_RGBA8)
	for i in count:
		strip.blit_rect(_frame(look, tints, anim, i, count), Rect2i(Vector2i.ZERO, CELL), Vector2i(i * CELL.x, 0))
	return strip


## Rotazioni e spostamenti di ogni gruppo per un fotogramma.
func _pose(anim: String, index: int, count: int) -> Dictionary:
	var phase := float(index) / count * TAU
	var pose := {"shift": Vector2.ZERO, "tilt": 0.0, "legs": 0.0, "head": 0.0, "head_shift": Vector2.ZERO, "tail": 0.0, "wing": 0.0}
	match anim:
		"idle":
			pose.merge({"head_shift": Vector2(0, roundf(sin(phase))), "tail": sin(phase) * 0.08, "wing": sin(phase) * 0.05}, true)
		"walk":
			pose.merge({"legs": sin(phase) * 0.3, "tail": sin(phase) * 0.12, "wing": -sin(phase) * 0.12}, true)
		"run":
			pose.merge({"legs": sin(phase) * 0.6, "tilt": 0.1, "shift": Vector2(0, -absf(sin(phase)) * 3.0), "wing": -sin(phase) * 0.25}, true)
		"jump":
			pose.merge({"tilt": -0.25, "legs": 0.4, "wing": -0.3}, true)
		"fall":
			pose.merge({"tilt": 0.15, "legs": -0.3, "wing": 0.3}, true)
		"land":
			pose.merge({"shift": Vector2(0, 3 - index * 2), "head_shift": Vector2(0, 3 - index)}, true)
		"hurt":
			pose.merge({"tilt": -0.25, "head": -0.35, "shift": Vector2(-3, 0)}, true)
		"stun":
			pose.merge({"head": 0.3 if index == 0 else 0.15, "head_shift": Vector2(0, 3)}, true)
		"tumble", "ko":
			pose.merge({"tilt": -phase, "legs": 0.4}, true)
		"victory":
			pose.merge({"head": -0.3 - 0.15 * sin(phase), "wing": -0.35 * absf(sin(phase))}, true)
		_:
			var power: float = [-0.5, -0.8, 1.0, 1.15, 0.6, 0.2][index]
			if anim.begins_with("special"):
				power *= 1.3
			match anim.get_slice("_", 1):
				"neutral":
					pose.merge({"head_shift": Vector2(6, 1) * power, "wing": -0.2 * power}, true)
				"forward":
					pose.merge({"shift": Vector2(6, 0) * power, "tilt": 0.12 * power, "head_shift": Vector2(4, 1) * power, "wing": -0.5 * power}, true)
				"up":
					pose.merge({"tilt": -0.35 * power, "head": -0.4 * power, "wing": -0.6 * power}, true)
				"down":
					pose.merge({"tilt": 0.15 * power, "head": 0.45 * power, "head_shift": Vector2(2, 5) * power, "wing": 0.4 * power}, true)
				"backward":
					pose.merge({"shift": Vector2(-4, 0) * power, "tail": 0.5 * power, "tilt": 0.12 * power}, true)
	return pose


func _frame(look: Dictionary, tints: Dictionary, anim: String, index: int, count: int) -> Image:
	var pose := _pose(anim, index, count)
	var image := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	var around := Vector2(0, -20)
	var whole := Transform2D(pose.tilt, FEET + around + (pose.shift as Vector2)) * Transform2D(0.0, -around)
	# In piedi le zampe restano a terra: l'inclinazione riguarda solo il corpo.
	var airborne := anim in ["jump", "fall", "tumble", "ko"]
	var planted := whole if airborne else Transform2D(0.0, FEET + Vector2((pose.shift as Vector2).x, minf((pose.shift as Vector2).y, 0.0)))
	for part: Array in look.parts:
		var place := whole
		match part[0]:
			"head":
				place = whole * Transform2D(0.0, pose.head_shift) * _turn(look.pivots.head, pose.head)
			"tail":
				place = whole * _turn(look.pivots.tail, pose.tail)
			"wing":
				place = whole * _turn(look.pivots.wing, pose.wing)
			"legf", "legb":
				var data: Array = part[2]
				place = planted * _turn([data[0], data[1]], pose.legs * (1.0 if part[0] == "legf" else -1.0))
		_draw_part(image, part, place, tints[part[3]])
	_outline(image)
	return image


func _turn(pivot: Array, angle: float) -> Transform2D:
	var at := Vector2(pivot[0], pivot[1])
	return Transform2D(angle, at) * Transform2D(0.0, -at)


func _draw_part(image: Image, part: Array, place: Transform2D, color: Color) -> void:
	var data: Array = part[2]
	var points := PackedVector2Array()
	match part[1]:
		"e":
			for i in 20:
				var edge := Vector2.from_angle(i * TAU / 20.0) * Vector2(data[2], data[3])
				points.append(place * (Vector2(data[0], data[1]) + edge.rotated(deg_to_rad(data[4]))))
		"p":
			for i in range(0, data.size(), 2):
				points.append(place * Vector2(data[i], data[i + 1]))
		"l":
			var a := Vector2(data[0], data[1])
			var b := Vector2(data[2], data[3])
			var side: Vector2 = (b - a).normalized().orthogonal() * data[4] * 0.5
			var cap: Vector2 = (b - a).normalized() * data[4] * 0.25
			for corner: Vector2 in [a - cap + side, b + cap + side, b + cap - side, a - cap - side]:
				points.append(place * corner)
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	var area := Rect2i(bounds.grow(1.0)).intersection(Rect2i(Vector2i.ZERO, CELL))
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if not Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), points):
				continue
			# Luce dall'alto a tre toni.
			var height := (y + 0.5 - bounds.position.y) / maxf(bounds.size.y, 1.0)
			var tone := color
			if bounds.size.y > 6.0:
				tone = color.lightened(0.18) if height < 0.28 else color.darkened(0.22) if height > 0.74 else color
			image.set_pixel(x, y, tone)


func _outline(image: Image) -> void:
	var source := image.duplicate() as Image
	for y in CELL.y:
		for x in CELL.x:
			if source.get_pixel(x, y).a > 0.0:
				continue
			for near: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var at := Vector2i(x, y) + near
				if at.x >= 0 and at.y >= 0 and at.x < CELL.x and at.y < CELL.y and source.get_pixelv(at).a > 0.0:
					image.set_pixel(x, y, OUTLINE)
					break
