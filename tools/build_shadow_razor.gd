extends SceneTree
## Monta il set animato di Shadow Razor dalle sei tavole in concept/nargacuga/sorgenti: ritaglia le 36 pose,
## le porta alla taglia degli altri set e scrive atlante, clip, SpriteFrames, zone del corpo e modelli di base.
## Parte sempre dalle tavole, quindi si puo' rilanciare.
## Uso: godot --headless --script res://tools/build_shadow_razor.gd
## Dopo: build_icons.gd, --import, import_roster.gd, detailed_art.gd.

const SOURCES := "res://concept/nargacuga/sorgenti/"
const FOLDER := "res://bc_beta/shadow_razor/"
const CELL := Vector2i(192, 128)
const COLUMNS := 8
## Colonna del perno e prima riga sotto i piedi.
const PIVOT := Vector2i(96, 105)
const SCALE := 0.195
const LIGHT := Vector3(1.24, 1.2, 1.2)
const SATURATION := 1.12
const SHARPNESS := 0.5
const OUTLINE := 0.2
## Larghezza massima delle zone di zampe e corpo, come negli altri set.
const BODY_WIDTH := 50

## Una riga per posa, in pixel del riquadro 768x341 della tavola: colonna del perno, correzione di taglia
## (le pose piu' lunghe hanno la testa disegnata piu' piccola), corpo [sinistra, destra, alto, basso], testa [x, y].
const POSES := {
	1: [385, 1.0, [230, 560, 130, 321], [620, 250]], 2: [385, 1.0, [230, 560, 125, 321], [622, 250]],
	3: [420, 1.0, [250, 620, 120, 321], [655, 215]], 4: [397, 1.0, [290, 580, 95, 321], [632, 222]],
	5: [400, 1.15, [230, 560, 180, 321], [578, 242]], 6: [385, 1.0, [290, 570, 95, 321], [602, 222]],
	7: [390, 1.0, [225, 560, 180, 321], [605, 285]], 8: [440, 1.0, [330, 620, 60, 240], [647, 60]],
	9: [400, 1.0, [240, 590, 100, 321], [630, 174]], 10: [400, 1.15, [290, 600, 200, 321], [637, 279]],
	11: [440, 1.0, [340, 620, 100, 321], [540, 62]], 12: [400, 1.05, [230, 640, 200, 321], [682, 287]],
	13: [385, 1.08, [240, 560, 105, 321], [610, 215]], 14: [365, 1.05, [230, 560, 125, 321], [582, 200]],
	15: [350, 1.06, [200, 520, 105, 321], [560, 174]], 16: [400, 1.06, [270, 570, 85, 321], [607, 139]],
	17: [335, 1.09, [230, 500, 125, 321], [525, 197]], 18: [390, 1.03, [300, 520, 110, 321], [522, 182]],
	19: [400, 1.15, [220, 560, 190, 321], [570, 250]], 20: [330, 1.0, [220, 500, 135, 321], [317, 135]],
	21: [285, 1.02, [130, 460, 145, 321], [90, 229]], 22: [385, 1.0, [245, 480, 150, 321], [457, 269]],
	23: [430, 1.0, [220, 520, 150, 321], [185, 215]], 24: [437, 1.0, [170, 460, 140, 321], [87, 190]],
	25: [380, 1.06, [215, 520, 170, 321], [560, 250]], 26: [330, 1.04, [140, 470, 195, 321], [477, 280]],
	27: [400, 1.1, [230, 520, 130, 300], [518, 174]], 28: [380, 1.08, [290, 460, 60, 321], [422, 44]],
	29: [400, 1.06, [260, 580, 115, 321], [545, 202]], 30: [370, 1.05, [150, 430, 100, 321], [447, 250]],
	31: [420, 1.08, [320, 520, 20, 170], [520, 130]], 32: [385, 1.0, [230, 530, 30, 321], [452, 125]],
	33: [340, 1.05, [180, 480, 135, 321], [495, 165]], 34: [440, 1.0, [170, 450, 130, 321], [112, 225]],
	35: [420, 1.0, [320, 640, 90, 321], [605, 60]], 36: [385, 1.0, [290, 480, 60, 321], [432, 47]],
}
## [posa, tick, spostamento x, spostamento y]; gli ultimi due si possono omettere. Nelle mosse i tre gruppi sono
## avvio, colpo e recupero e devono durare quanto dice la scheda.
const CLIPS := {
	"idle": [[1, 36], [2, 34]],
	"walk": [[3, 6], [1, 6], [4, 6], [1, 6]],
	"run": [[5, 11, 0, -2], [6, 11]],
	"jump": [[7, 3], [8, 12]], "fall": [[9, 13]], "land": [[7, 6], [1, 4]],
	"dodge": [[7, 3], [10, 14], [1, 5]],
	"charge": [[16, 8], [16, 8, -1], [16, 8, -2], [16, 6, -3], [16, 6, -2]],
	"hit": [[11, 11], [1, 4]], "ko": [[11, 10], [12, 28]],
	"win": [[35, 45], [36, 45]], "rage": [[7, 12], [35, 36], [1, 6]],
	"normal_neutral": [[[13, 4]], [[14, 4]], [[14, 4], [1, 6]]],
	"chain_2": [[[14, 5]], [[15, 4]], [[15, 5], [1, 7]]],
	"chain_3": [[[32, 4], [20, 4]], [[21, 5]], [[21, 6], [32, 6], [1, 9]]],
	"normal_forward": [[[16, 5], [16, 3, -2]], [[17, 5]], [[17, 5], [1, 10]]],
	"normal_up": [[[7, 7]], [[18, 5]], [[18, 6], [1, 10]]],
	"normal_down": [[[7, 8]], [[19, 5]], [[19, 5], [7, 10]]],
	"normal_backward": [[[32, 4], [20, 4]], [[21, 5]], [[21, 5], [32, 6], [1, 7]]],
	"air_down": [[[28, 8]], [[31, 6]], [[31, 5], [9, 12]]],
	"special_neutral": [[[25, 6], [25, 5, -2]], [[26, 1]], [[26, 10], [1, 9]]],
	"special_forward": [[[10, 8], [7, 4]], [[27, 7]], [[27, 4], [9, 8], [1, 12]]],
	"special_up": [[[7, 8]], [[28, 4], [30, 4]], [[30, 9], [9, 16]]],
	"special_down": [[[7, 6], [22, 3, 0, -12], [22, 4, 0, -24], [22, 4, 0, -30], [22, 3, 0, -20]], [[23, 5]],
		[[24, 12], [34, 10], [1, 12]]],
	"special_backward": [[[29, 4]], [[29, 14]], [[29, 14], [1, 12]]],
	"counter": [[[33, 1]], [[33, 5]], [[33, 6], [1, 9]]],
}
const LOOPING := ["idle", "walk", "run"]

var _drawings := {}
## Pose ritagliate: riquadro occupato e disegno ridotto.
var _tiles: Array[Image] = []
var _anchors: Array[Dictionary] = []
var _cells := {}


func _initialize() -> void:
	var clips := {}
	for clip: String in CLIPS:
		var frames := []
		var total := 0
		for step: Array in _steps(CLIPS[clip]):
			frames.append([_cell_of(step), step[1]])
			total += step[1]
		clips[clip] = {"frames": frames, "ticks": total, "loop": clip in LOOPING}
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var rows := ceili(_tiles.size() / float(COLUMNS))
	var atlas := Image.create_empty(CELL.x * COLUMNS, CELL.y * rows, false, Image.FORMAT_RGBA8)
	for i in _tiles.size():
		atlas.blit_rect(_tiles[i], Rect2i(Vector2i.ZERO, CELL), _region(i).position)
	atlas.save_png(FOLDER + "atlas.png")
	_write("clips.json", JSON.stringify(clips, "  ", false))
	_write("anchors.json", JSON.stringify(_anchors, "  ", false))
	_write("frames.tres", _sprite_frames(clips))
	_save_models()
	print("shadow_razor: %d celle, %d clip" % [_tiles.size(), clips.size()])
	quit()


func _steps(clip: Array) -> Array:
	if clip[0][0] is Array:
		return clip[0] + clip[1] + clip[2]
	return clip


func _region(index: int) -> Rect2i:
	@warning_ignore("integer_division")
	return Rect2i(Vector2i(index % COLUMNS, index / COLUMNS) * CELL, CELL)


func _write(file: String, text: String) -> void:
	var out := FileAccess.open(FOLDER + file, FileAccess.WRITE)
	out.store_string(text)
	out.close()


func _open(path: String) -> Image:
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	image.convert(Image.FORMAT_RGBA8)
	return image


## Pose uguali con lo stesso spostamento condividono la cella.
func _cell_of(step: Array) -> int:
	var shift := Vector2i(step[2] if step.size() > 2 else 0, step[3] if step.size() > 3 else 0)
	var key := [step[0], shift]
	if _cells.has(key):
		return _cells[key]
	_cells[key] = _tiles.size()
	_tiles.append(_tile(step[0], shift, 1.0))
	_anchors.append(_areas(step[0], shift))
	return _cells[key]


func _tile(pose: int, shift: Vector2i, extra: float) -> Image:
	var drawing := _drawing(pose, extra)
	var image: Image = drawing.image
	var at := PIVOT + shift + Vector2i(drawing.left, -image.get_height())
	assert(Rect2i(Vector2i.ZERO, CELL).encloses(Rect2i(at, image.get_size())), "Posa %d fuori dalla cella: %s" % [pose, Rect2i(at, image.get_size())])
	var tile := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	tile.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), at)
	return tile


## Disegno ridotto con contorno e distanza del suo bordo sinistro dal perno.
func _drawing(pose: int, extra: float) -> Dictionary:
	var key := [pose, extra]
	if _drawings.has(key):
		return _drawings[key]
	var data: Array = POSES[pose]
	var source := _cut(pose)
	var used := source.get_used_rect()
	var ratio: float = SCALE * data[1] * extra
	var small := _resized(source.get_region(used), Vector2i((Vector2(used.size) * ratio).round()))
	_drawings[key] = {"image": _finished(small), "left": roundi((used.position.x - data[0]) * ratio) - 1}
	return _drawings[key]


## Riquadro della posa nella sua tavola, senza i pixel quasi trasparenti.
func _cut(pose: int) -> Image:
	@warning_ignore("integer_division")
	var sheet: String = SOURCES + "tavola_%d.png" % ((pose - 1) / 6 + 1)
	if not _drawings.has(sheet):
		_drawings[sheet] = _open(sheet)
	var slot := (pose - 1) % 6
	var rows := [0, 341, 683, 1024]
	@warning_ignore("integer_division")
	var row := slot / 2
	var piece := (_drawings[sheet] as Image).get_region(Rect2i(slot % 2 * 768, rows[row], 768, rows[row + 1] - rows[row]))
	return _hard(piece)


func _hard(image: Image) -> Image:
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a < 0.5:
				image.set_pixel(x, y, Color(0, 0, 0, 0))
	return image


## Riduzione sul colore premoltiplicato, con bordo netto e senza aloni.
func _resized(source: Image, size: Vector2i) -> Image:
	source.premultiply_alpha()
	source.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	for y in size.y:
		for x in size.x:
			var color := source.get_pixel(x, y)
			source.set_pixel(x, y, Color(0, 0, 0, 0) if color.a < 0.45 else
				Color(minf(color.r / color.a, 1), minf(color.g / color.a, 1), minf(color.b / color.a, 1)))
	return source


func _neighbours(image: Image, x: int, y: int) -> Array[Color]:
	var result: Array[Color] = []
	for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var near := Vector2i(x, y) + step
		if Rect2i(Vector2i.ZERO, image.get_size()).has_point(near) and image.get_pixelv(near).a > 0.0:
			result.append(image.get_pixelv(near))
	return result


## Nitidezza, luce e contorno scuro di un pixel, come negli altri set.
func _finished(small: Image) -> Image:
	var size := small.get_size()
	var painted := Image.create_empty(size.x + 2, size.y + 1, false, Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			var color := small.get_pixel(x, y)
			if color.a == 0.0:
				continue
			var base := Vector3(color.r, color.g, color.b)
			var near := _neighbours(small, x, y)
			if near:
				var around := Vector3.ZERO
				for other in near:
					around += Vector3(other.r, other.g, other.b)
				base = (base + (base - around / near.size()) * SHARPNESS).clamp(Vector3.ZERO, Vector3.ONE)
			var shade := base.x * 0.22 + base.y * 0.42 + base.z * 0.36
			var paint := ((Vector3.ONE * shade).lerp(base, SATURATION) * LIGHT).clamp(Vector3.ZERO, Vector3.ONE)
			painted.set_pixel(x + 1, y + 1, Color(paint.x, paint.y, paint.z))
	var result := painted.duplicate() as Image
	for y in result.get_height():
		for x in result.get_width():
			if painted.get_pixel(x, y).a == 0.0:
				var near := _neighbours(painted, x, y)
				if near:
					result.set_pixel(x, y, Color(near[0].r * OUTLINE, near[0].g * OUTLINE, near[0].b * OUTLINE))
	return result


## Zampe, corpo e testa: [sinistra, destra, basso, alto] rispetto ai piedi. La coda e le lame restano fuori.
func _areas(pose: int, shift: Vector2i) -> Dictionary:
	var data: Array = POSES[pose]
	var ratio: float = SCALE * data[1]
	var body: Array = data[2]
	var middle: float = ((body[0] + body[1]) * 0.5 - data[0]) * ratio + shift.x
	var half := minf((body[1] - body[0]) * ratio, BODY_WIDTH) * 0.5
	var low := roundi((321 - body[3]) * ratio) - shift.y
	var high := roundi((321 - body[2]) * ratio) - shift.y
	var head := Vector2i(roundi((data[3][0] - data[0]) * ratio) + shift.x, roundi((321 - data[3][1]) * ratio) - shift.y)
	return {"pose": pose, "body_boxes": [
		[roundi(middle - half) + 2, roundi(middle + half) - 2, low, low + roundi((high - low) * 0.45)],
		[roundi(middle - half), roundi(middle + half), low + roundi((high - low) * 0.35), high],
		[head.x - 9, head.x + 9, maxi(head.y - 8, 0), head.y + 8]]}


func _sprite_frames(clips: Dictionary) -> String:
	var lines := PackedStringArray(["[gd_resource type=\"SpriteFrames\" load_steps=%d format=3]\n" % (_tiles.size() + 2),
		"[ext_resource type=\"Texture2D\" path=\"%satlas.png\" id=\"1_narga\"]\n" % FOLDER])
	for i in _tiles.size():
		var at := _region(i).position
		lines.append("[sub_resource type=\"AtlasTexture\" id=\"Pose_%d\"]\natlas = ExtResource(\"1_narga\")\nregion = Rect2(%d, %d, %d, %d)\n" % [i, at.x, at.y, CELL.x, CELL.y])
	var animations := PackedStringArray()
	for clip: String in clips:
		var frames := PackedStringArray()
		for frame: Array in clips[clip].frames:
			frames.append("{\n\"duration\": %.1f,\n\"texture\": SubResource(\"Pose_%d\")\n}" % [frame[1], frame[0]])
		animations.append("{\n\"frames\": [%s],\n\"loop\": %s,\n\"name\": &\"%s\",\n\"speed\": 60.0\n}" % [", ".join(frames), clips[clip].loop, clip])
	lines.append("[resource]\nanimations = [%s]\n" % ", ".join(animations))
	return "\n".join(lines)


## Modello di base nelle due taglie e disegno grande ripulito, da cui build_icons.gd ricava l'icona.
func _save_models() -> void:
	_tile(1, Vector2i.ZERO, 1.0).save_png("res://modelli_base/standard/shadow_razor.png")
	_tile(1, Vector2i(5, 0), 1.4).save_png("res://modelli_base/grande/shadow_razor.png")
	_hard(_open(SOURCES + "master.png")).save_png("res://concept/nargacuga/icona.png")
