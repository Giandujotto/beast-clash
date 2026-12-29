extends SceneTree
## Porta i set animati completi alla stessa taglia, luce, contorno e linea dei piedi. Parte sempre dagli
## originali, quindi si puo' rilanciare. Dopo: build_icons.gd, --import e import_creatures.gd.
## Uso: godot --headless --script res://tools/art/unify_models.gd

const CELL := Vector2i(192, 128)
## Perno ai piedi: colonna 96, prima riga sotto il disegno 105.
const PIVOT := Vector2(96, 105)

# --- Attese fuori misura: solo le celle dell'attesa, copiate prima in concept/uniformi ---
const IDLES := {
	"storm_fang": {"atlas": "res://creatures/storm_fang/art/atlas.png", "clips": "res://creatures/storm_fang/art/clips.json", "scale": 0.9, "light": 1.03},
	"savage_rex": {"atlas": "res://creatures/savage_rex/art/atlas.png", "clips": "res://creatures/savage_rex/art/clips.json", "scale": 1.0, "light": 1.1},
}
const KEPT := "res://concept/uniformi/%s_attesa.png"

# --- Glavenus: ridisegnato dalle 25 pose grandi della V3 ---
const SOURCES := "res://concept/glavenus/sorgenti/"
const GLAVENUS := "res://creatures/inferno_blade/art/"
const SIZE := 0.84
const LIGHT := Vector3(1.34, 1.2, 1.22)
const SATURATION := 1.18
const OUTLINE := 0.2
const COLUMNS := 16
## Pose per clip; nelle mosse tre gruppi: avvio, colpo, recupero. Negativo = specchiata.
const POSES := {
	"idle": [24,24,0,0,0,1,1,1,1,0,0,0,24,24,24,24],
	"walk": [3,3,4,4,5,5,5,0,0,3], "run": [3,3,6,6,5,5,4,4,0,3],
	"jump": [9,3,6,7,7,7], "fall": [7,7,8,8,8], "land": [8,9,9,0,0], "dodge": [0,9,3,6,6,5,9,9,0],
	"charge": [0,9,9,12,12,12,12,12,12,12], "hit": [0,10,10,1,24,0], "ko": [10,10,2,1,9,11,11,11,11,11],
	"win": [0,24,1,2,2,2,2,10,10,2,2,1,1,24,0,0], "rage": [0,9,24,2,2,2,2,10,10,2,2,2,1,24,0],
	"normal_neutral": [[0,9,21],[21,22],[22,9,0]],
	"normal_forward": [[0,9,12,13,15],[15,16,16,17],[17,18,13,9,0]],
	"normal_up": [[0,9,13,18],[17,16,15],[15,13,12,0]],
	"normal_down": [[0,9,9,23],[18,18,17],[17,18,23,9,0]],
	# Le due mosse indietro sono girate complete: lama sul rivale, poi alle spalle.
	"normal_backward": [[0,9,12,14],[16,17,14,-17],[-17,3,1,0]],
	"special_neutral": [[0,9,13,13,14,14,23,23],[23],[14,13,2,1,24,0]],
	"special_forward": [[0,9,13,14,23,13,15],[15,16,16,17],[17,17,18,13,12,9,0]],
	"special_up": [[0,9,9,13,18],[17,16,19,19],[19,19,15,13,7,7,8]],
	"special_down": [[0,9,12,13,15,15,15],[15,16,17,17,17],[17,17,17,17,18,13,9,0]],
	"special_backward": [[0,13,14,23,9,15],[16,17,17,14,-17,-16],[12,13,14,13,9,0]],
	"chain_2": [[22,9,13],[23,14],[14,13,9]],
	"chain_3": [[9,13,15],[16,16,17],[17,18,13,9,0]],
	"air_down": [[7,13,19],[19,20,20],[20,20,8,9]],
}
## Per posa: perno, limiti della lama, punta e base della lama, testa (pixel del disegno grande).
const AREAS := [
	[278,226,217,183,22,116,188,144,435,160],[267,226,210,157,24,74,191,120,416,121],[271,226,220,174,21,89,193,129,433,61],
	[273,216,218,162,20,99,191,133,440,134],[270,219,218,157,17,82,179,128,430,119],[279,216,196,151,15,88,181,125,446,134],
	[262,205,186,148,16,102,191,110,440,140],[276,192,218,173,23,121,199,119,427,61],[271,211,216,120,26,109,170,71,392,161],
	[248,218,203,188,39,73,170,140,397,173],[252,217,210,167,25,90,183,128,379,60],[267,218,215,190,20,183,182,196,433,187],
	[256,244,218,175,82,10,187,144,414,195],[245,245,0,0,316,189,129,150,324,113],[250,243,0,0,394,142,146,153,335,126],
	[236,235,0,0,457,8,311,130,96,175],[224,232,0,0,498,110,321,135,62,171],[232,235,0,0,479,228,355,124,70,181],
	[241,225,0,0,143,197,362,157,111,161],[233,220,0,0,449,7,285,123,97,103],[235,190,0,0,406,248,327,105,125,86],
	[276,214,199,168,18,114,193,130,445,110],[270,213,215,174,14,119,196,128,421,152],[261,224,0,0,383,145,145,148,355,134],
	[1085,743,829,513,13,238,748,321,1796,435]]
## Contorno della lama nelle pose avvolte: x, alto, basso.
const BLADES := {
	13: [[83,127,204],[139,83,225],[155,95,228],[164,164,231],[196,180,232],[230,194,228],[265,196,220],[300,194,208],[326,186,191]],
	14: [[103,120,199],[144,72,206],[165,96,214],[170,153,222],[205,179,234],[285,185,225],[316,181,214],[352,172,196],[402,134,144]],
	18: [[138,193,201],[176,208,227],[235,209,249],[266,204,256],[301,191,254],[320,182,251],[325,142,250],[340,95,248],[417,118,215]],
	23: [[97,110,183],[127,78,192],[155,67,207],[161,140,210],[188,158,218],[230,168,225],[274,170,224],[328,163,210],[356,156,192],[389,139,147]],
}
const BLADE_FROM := {15: 304, 16: 298, 17: 327, 19: 280, 20: 287}

var _sheets: Array[Image] = []
var _poses := {}


func _initialize() -> void:
	for id: String in IDLES:
		_fix_idle(id, IDLES[id])
	_draw_glavenus()
	print("Modelli uniformati")
	quit()


func _open(path: String) -> Image:
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	image.convert(Image.FORMAT_RGBA8)
	return image


func _read(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _cell(index: int, columns: int) -> Rect2i:
	@warning_ignore("integer_division")
	return Rect2i(Vector2i(index % columns, index / columns) * CELL, CELL)


## Ridimensiona senza aloni: lavora sul colore premoltiplicato e tiene i bordi netti se "hard".
func _resized(source: Image, size: Vector2i, hard: bool) -> Image:
	var image := source.duplicate() as Image
	image.premultiply_alpha()
	image.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	for y in size.y:
		for x in size.x:
			var color := image.get_pixel(x, y)
			if color.a < (0.45 if hard else 0.02):
				image.set_pixel(x, y, Color(0, 0, 0, 0))
			else:
				image.set_pixel(x, y, Color(minf(color.r / color.a, 1), minf(color.g / color.a, 1), minf(color.b / color.a, 1), 1.0 if hard else color.a))
	return image


func _fix_idle(id: String, look: Dictionary) -> void:
	var atlas := _open(look.atlas)
	var columns := atlas.get_width() / CELL.x
	var cells: Array[int] = []
	for pose: Array in _read(look.clips).idle.frames:
		if int(pose[0]) not in cells:
			cells.append(int(pose[0]))
	var kept: String = KEPT % id
	if not FileAccess.file_exists(kept):
		var strip := Image.create_empty(CELL.x * cells.size(), CELL.y, false, Image.FORMAT_RGBA8)
		for i in cells.size():
			strip.blit_rect(atlas, _cell(cells[i], columns), Vector2i(i * CELL.x, 0))
		strip.save_png(kept)
	var originals := _open(kept)
	var ratio: float = look.scale
	for i in cells.size():
		var source := originals.get_region(Rect2i(i * CELL.x, 0, CELL.x, CELL.y))
		var tile := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
		if ratio == 1.0:
			tile = source
		else:
			var used := source.get_used_rect()
			var small := _resized(source.get_region(used), Vector2i((Vector2(used.size) * ratio).round()), true)
			_darken_edge(small)
			var at := Vector2(PIVOT.x + (used.position.x - PIVOT.x) * ratio, PIVOT.y - (PIVOT.y - used.end.y) * ratio - small.get_height())
			tile.blit_rect(small, Rect2i(Vector2i.ZERO, small.get_size()), Vector2i(at.round()))
		_light(tile, look.light)
		atlas.blit_rect(tile, Rect2i(Vector2i.ZERO, CELL), _cell(cells[i], columns).position)
	atlas.save_png(look.atlas)
	print("%s: %d celle dell'attesa" % [id, cells.size()])


func _light(image: Image, gain: float) -> void:
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			if color.a > 0.0:
				image.set_pixel(x, y, Color(minf(color.r * gain, 1), minf(color.g * gain, 1), minf(color.b * gain, 1), color.a))


func _is_edge(image: Image, x: int, y: int) -> bool:
	for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var near := Vector2i(x, y) + step
		if not Rect2i(Vector2i.ZERO, image.get_size()).has_point(near) or image.get_pixelv(near).a == 0.0:
			return true
	return false


func _darken_edge(image: Image) -> void:
	var before := image.duplicate() as Image
	for y in image.get_height():
		for x in image.get_width():
			var color := before.get_pixel(x, y)
			if color.a > 0.0 and _is_edge(before, x, y):
				image.set_pixel(x, y, Color(color.r * 0.7, color.g * 0.7, color.b * 0.7))


# --- Glavenus ---------------------------------------------------------------

func _draw_glavenus() -> void:
	for file: String in ["body", "attacks", "master"]:
		_sheets.append(_open(SOURCES + file + ".png"))
	var timings: Dictionary = _read(SOURCES + "timings.json")
	var frames: Array[Dictionary] = []
	var anchors: Array = timings.anchors
	for clip: String in timings.c:
		for n: int in timings.c[clip].frames.size():
			frames.append(_frame(clip, n, int(timings.c[clip].frames[n][0]), anchors))
	var old: Array = _read(SOURCES + "pose_v3.json")
	for heat in 3:
		var suffix := "" if heat == 0 else "_%d" % heat
		var atlas := Image.create_empty(CELL.x * COLUMNS, CELL.y * ceili(frames.size() / float(COLUMNS)), false, Image.FORMAT_RGBA8)
		var trails := Image.create_empty(atlas.get_width(), atlas.get_height(), false, Image.FORMAT_RGBA8)
		var original := _open(SOURCES + "fx%d.png" % heat)
		for frame in frames:
			atlas.blit_rect(_tile(frame, heat), Rect2i(Vector2i.ZERO, CELL), _cell(frame.cell, COLUMNS).position)
			_copy_trail(frame, frames, old, original, trails)
		atlas.save_png(GLAVENUS + "atlas%s.png" % suffix)
		trails.save_png(GLAVENUS + "fx%s.png" % suffix)
	var file := FileAccess.open(GLAVENUS + "anchors.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(anchors, "  ", false))
	file.close()
	_tile(frames[0], 0).save_png("res://creatures/inferno_blade/art/base.png")
	var large := frames[0].duplicate()
	large.shift = 6
	_tile(large, 0, 1.08).save_png("res://creatures/inferno_blade/large/base.png")
	print("inferno_blade: %d celle" % frames.size())


func _frame(clip: String, n: int, cell: int, anchors: Array) -> Dictionary:
	var order: Array = POSES[clip]
	var phase: float = anchors[cell].phase
	var pose := 0
	if order[0] is Array:
		var part := 0 if phase < 0.0 else 1 if phase <= 1.0 else 2
		var options: Array = order[part]
		pose = options[roundi(clampf(phase + 1.0 - part, 0.0, 1.0) * (options.size() - 1))]
	else:
		pose = order[n]
	var id := absi(pose)
	var side := -1 if pose < 0 else 1
	var area: Array = AREAS[id]
	var ratio := (0.084 if id == 24 else 0.355 if BLADES.has(id) else 0.332) * SIZE
	var shift := 5.0 if id in [21, 22] else 0.0
	if clip == "normal_neutral" and phase >= 0.0 and phase <= 1.0:
		shift = 8.0
	if clip == "special_down" and id == 17:
		shift = -9.0
	if clip == "special_neutral" and id == 23:
		shift = roundf(2.0 * sin(n * 1.7))
	shift = roundf(shift * SIZE)
	var rise := -roundi(1.7 * sin(n * 1.1) ** 2) if clip in ["rage", "win"] and id == 2 else 0
	var point := func(x: float, y: float) -> Array:
		return [roundi((x - area[0]) * ratio * side + shift), roundi((y - area[1]) * ratio + rise)]
	var head: Array = point.call(area[8], area[9])
	var data: Dictionary = anchors[cell]
	data.edge = point.call(area[4], area[5])
	data.root = point.call(area[6], area[7])
	data.pose = pose
	var up := func(value: float) -> int: return roundi(value * SIZE)
	data.body_boxes = [[up.call(-20) + shift, up.call(21) + shift, 0, up.call(26)],
		[up.call(-23) + shift, up.call(24) + shift, up.call(10), up.call(29 if id == 11 else 48)],
		[head[0] - 10, head[0] + 9, maxi(0, -head[1] - 9), maxi(9, -head[1] + 9)]]
	return {"clip": clip, "cell": cell, "pose": pose, "phase": phase, "ratio": ratio, "shift": int(shift), "rise": rise}


func _tile(frame: Dictionary, heat: int, extra := 1.0) -> Image:
	var id := absi(frame.pose)
	var ratio: float = frame.ratio * extra
	var drawing := _pose(id, ratio, heat).duplicate() as Image
	var pivot := roundi(AREAS[id][0] * ratio) + 1
	if frame.pose < 0:
		drawing.flip_x()
		pivot = drawing.get_width() - 1 - pivot
	var tile := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	var at := Vector2i(96 + frame.shift - pivot, 104 + frame.rise - roundi(AREAS[id][1] * ratio) - 1)
	var used := drawing.get_used_rect()
	assert(Rect2i(Vector2i.ZERO, CELL).encloses(Rect2i(used.position + at, used.size)), "%s: fuori dalla cella" % frame.clip)
	tile.blit_rect(drawing, used, at + used.position)
	return tile


## Posa rimpicciolita, con il calore sulla lama e un contorno scuro di un pixel.
func _pose(id: int, ratio: float, heat: int) -> Image:
	var key := [id, ratio, heat]
	if _poses.has(key):
		return _poses[key]
	@warning_ignore("integer_division")
	var sheet := _sheets[id / 12]
	@warning_ignore("integer_division")
	var region := Rect2i(Vector2i.ZERO, sheet.get_size()) if id == 24 else Rect2i(id % 3 * 512, id % 12 / 3 * 256, 512, 256)
	var small := _resized(sheet.get_region(region), Vector2i((Vector2(region.size) * ratio).round()), true)
	var size := small.get_size()
	var result := Image.create_empty(size.x + 2, size.y + 2, false, Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			var color := small.get_pixel(x, y)
			if color.a == 0.0:
				continue
			# Nitidezza: ogni pixel si stacca dalla media dei vicini opachi.
			var around := Vector3.ZERO
			var count := 0
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var near := Vector2i(x, y) + step
				if near.x >= 0 and near.y >= 0 and near.x < size.x and near.y < size.y and small.get_pixelv(near).a > 0.0:
					var other := small.get_pixelv(near)
					around += Vector3(other.r, other.g, other.b)
					count += 1
			var base := Vector3(color.r, color.g, color.b)
			var sharp := (base + (base - around / count) * 0.6).clamp(Vector3.ZERO, Vector3.ONE) if count else base
			var shade := sharp.x * 0.22 + sharp.y * 0.42 + sharp.z * 0.36
			var paint := (Vector3.ONE * shade).lerp(sharp, SATURATION) * LIGHT
			var blade := clampf(_blade(id, x / ratio, y / ratio) / 31.0, 0.0, 1.0)
			if sharp.x > sharp.z * 1.4:
				blade *= 0.2
			if heat > 0 and blade > 0.0:
				var hot := Vector3(45 + 440 * shade, 4 + 130 * shade * shade, 12 + 81 * shade) if heat == 1 \
					else Vector3(115 + 665 * shade, 15 + 476 * shade, 4 + 369 * shade * shade)
				paint = paint.lerp((hot / 255.0).min(Vector3.ONE), blade)
			paint = paint.clamp(Vector3.ZERO, Vector3.ONE)
			result.set_pixel(x + 1, y + 1, Color(paint.x, paint.y, paint.z))
	var inside := result.duplicate() as Image
	for y in size.y + 2:
		for x in size.x + 2:
			if inside.get_pixel(x, y).a > 0.0:
				continue
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var near := Vector2i(x, y) + step
				if near.x >= 0 and near.y >= 0 and near.x < size.x + 2 and near.y < size.y + 2 and inside.get_pixelv(near).a > 0.0:
					var color := inside.get_pixelv(near)
					result.set_pixel(x, y, Color(color.r * OUTLINE, color.g * OUTLINE, color.b * OUTLINE))
					break
	_poses[key] = result
	return result


## Quanto un punto del disegno grande appartiene alla lama; zero o meno = corpo.
func _blade(id: int, x: float, y: float) -> float:
	if BLADES.has(id):
		var line: Array = BLADES[id]
		for i in range(1, line.size()):
			var a: Array = line[i - 1]
			var b: Array = line[i]
			var part: float = (x - a[0]) / float(b[0] - a[0])
			if part >= 0.0 and part <= 1.0:
				return minf(minf((y - lerpf(a[1], b[1], part) + 3) * 7, (lerpf(a[2], b[2], part) - y + 3) * 7),
					(380 - x) * 0.85 if id == 18 else (x - 124) * 0.92)
		return 0.0
	if BLADE_FROM.has(id):
		return x - BLADE_FROM[id]
	return minf(AREAS[id][2] - x, (AREAS[id][3] - y) * 3.0) / (4.0 if id == 24 else 1.0)


## La scia segue la posa: se la mossa ora mostra un'altra posa, prende (e specchia) quella giusta.
func _copy_trail(frame: Dictionary, frames: Array[Dictionary], old: Array, original: Image, trails: Image) -> void:
	var from: int = frame.cell
	var mirrored := false
	if int(old[from]) != frame.pose:
		var best := INF
		from = -1
		for other in frames:
			if other.clip == frame.clip and absi(int(old[other.cell])) == absi(frame.pose) \
				and (other.phase >= 0.0 and other.phase <= 1.0) == (frame.phase >= 0.0 and frame.phase <= 1.0) and absf(other.phase - frame.phase) < best:
				best = absf(other.phase - frame.phase)
				from = other.cell
				mirrored = signi(int(old[from])) != signi(frame.pose)
	if from < 0:
		return
	var tile := original.get_region(_cell(from, COLUMNS))
	if tile.is_invisible():
		return
	if mirrored:
		# Specchio attorno alla colonna 96.
		var turned := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
		tile.flip_x()
		turned.blit_rect(tile, Rect2i(0, 0, CELL.x - 1, CELL.y), Vector2i(1, 0))
		tile = turned
	var small := _resized(tile, Vector2i((Vector2(CELL) * SIZE).round()), false)
	trails.blit_rect(small, Rect2i(Vector2i.ZERO, small.get_size()), _cell(frame.cell, COLUMNS).position + Vector2i((PIVOT * (1.0 - SIZE)).round()))
