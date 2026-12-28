extends SceneTree
## Genera le immagini: segnaposto delle creature, font, sfondo, icona.
## Uso: godot --headless --script res://tools/generate_assets.gd [-- --overwrite-creatures]
## Gli sprite delle creature gia' presenti NON vengono toccati senza --overwrite-creatures.

const Layout := preload("res://tools/sheet_layout.gd")

## Segnaposto per nuove creature: id -> aspetto, con le stesse chiavi di ICON_LOOK.
const PLACEHOLDERS := {}
const ICON_LOOK := {"color": Color("d8483a"), "accent": Color("ffb347"), "body": Vector2(13, 9), "leg": 14,
	"head": Vector2(17, -14), "head_size": 6, "snout": 8, "feature": "wings"}
const OUTLINE := Color("1a1424")

var _image: Image


func _initialize() -> void:
	var overwrite := "--overwrite-creatures" in OS.get_cmdline_user_args()
	for id: String in PLACEHOLDERS:
		var path := "res://creatures/%s/sprites.png" % id
		if DirAccess.dir_exists_absolute("res://creatures/%s/frames" % id):
			continue # Ha gia' i fotogrammi definitivi.
		if overwrite or not FileAccess.file_exists(path):
			DirAccess.make_dir_recursive_absolute(path.get_base_dir())
			_creature_sheet(PLACEHOLDERS[id]).save_png(path)
	_background().save_png("res://assets/background.png")
	_ground().save_png("res://assets/ground.png")
	_icon().save_png("res://assets/icon.png")
	_font()
	quit()


# --- Creature segnaposto -------------------------------------------------

func _creature_sheet(look: Dictionary) -> Image:
	var sheet := Image.create_empty(Layout.CELL.x * Layout.COLUMNS, Layout.CELL.y * Layout.ROWS.size(),
		false, Image.FORMAT_RGBA8)
	for row in Layout.ROWS.size():
		for column: int in Layout.ROWS[row][1]:
			_image = Image.create_empty(Layout.CELL.x, Layout.CELL.y, false, Image.FORMAT_RGBA8)
			_draw_creature(look, _pose(Layout.ROWS[row][0], column, Layout.ROWS[row][1]))
			_outline()
			sheet.blit_rect(_image, Rect2i(Vector2i.ZERO, Layout.CELL),
				Vector2i(column, row) * Layout.CELL)
	return sheet


func _pose(anim: String, index: int, count: int) -> Dictionary:
	var pose := {"offset": Vector2.ZERO, "tilt": 0.0, "stride": 0.0, "tail": 0.0, "wing": 0.3,
		"air": false, "head": Vector2.ZERO, "fade": 0.0}
	var phase := float(index) / count * TAU
	match anim:
		"idle":
			pose.offset.y = roundf(sin(phase))
			pose.tail = sin(phase) * 0.2
		"walk":
			pose.stride = sin(phase) * 5.0
		"run":
			pose.stride = sin(phase) * 9.0
			pose.tilt = 0.1 * sin(phase)
			pose.offset.y = -absf(sin(phase)) * 3.0
		"jump":
			pose.merge({"tilt": -0.35, "air": true, "wing": -0.5}, true)
		"fall":
			pose.merge({"tilt": 0.2, "air": true, "wing": 1.2}, true)
		"land":
			pose.offset.y = 4.0 - index * 2.0
		"hurt":
			pose.merge({"tilt": -0.3, "offset": Vector2(-3, 0)}, true)
		"tumble":
			pose.merge({"tilt": -phase, "air": true}, true)
		"ko":
			pose.merge({"tilt": -phase, "air": true, "fade": float(index) / count}, true)
		_:
			# Attacchi: due fotogrammi di carica, due di colpo, due di rientro.
			var power: float = [-0.4, -0.7, 1.0, 1.1, 0.6, 0.2][index]
			var reach := 1.4 if anim.begins_with("special") else 1.0
			if anim.ends_with("neutral"):
				pose.head = Vector2(7, 1) * power * reach
			elif anim.ends_with("up"):
				pose.merge({"tilt": -0.6 * power * reach, "head": Vector2(0, -6) * power, "air": true}, true)
			elif anim.ends_with("down"):
				pose.merge({"tilt": 0.5 * power * reach, "head": Vector2(2, 5) * power}, true)
			elif anim.ends_with("forward"):
				pose.merge({"offset": Vector2(7, 0) * power * reach, "tilt": 0.15 * power}, true)
			else:
				pose.merge({"offset": Vector2(-5, 0) * power * reach, "tail": -1.0 * power}, true)
			pose.wing = -0.6 * power
	return pose


func _draw_creature(look: Dictionary, pose: Dictionary) -> void:
	var color: Color = look.color
	var dark := color.darkened(0.35)
	var accent: Color = look.accent
	var body: Vector2 = look.body
	var leg: float = look.leg
	var tilt: float = pose.tilt
	var center := Vector2(Layout.FEET) + Vector2(0, -leg - body.y) + (pose.offset as Vector2)
	var place := func(local: Vector2) -> Vector2: return center + local.rotated(tilt)
	# Zampe
	for i in 4:
		var front := i % 2 == 0
		var hip := Vector2(body.x * (0.6 if front else -0.6), body.y * 0.4)
		var swing: float = pose.stride * (1.0 if i in [0, 3] else -1.0)
		var foot: Vector2
		if pose.air:
			foot = place.call(hip + Vector2(-3 if front else -5, leg * 0.9))
		else:
			foot = Vector2(center.x + hip.x + swing, Layout.FEET.y - 2 - maxf(0.0, swing) * 0.3)
		_line(place.call(hip), foot, 3.0, dark if i >= 2 else color)
		_circle(foot, 2.5, accent)
	# Coda
	var tail_angle: float = PI + 0.35 + pose.tail
	var tail_end := Vector2(-body.x, 0) + Vector2.from_angle(tail_angle) * 16.0
	_line(place.call(Vector2(-body.x * 0.7, 0)), place.call(tail_end), 2.5, color)
	_circle(place.call(tail_end), 3.0, accent)
	# Corpo, collo e testa
	_ellipse(center, body, tilt, color)
	_ellipse(place.call(Vector2(1, body.y * 0.45)), body * Vector2(0.7, 0.4), tilt, color.lightened(0.3))
	var head: Vector2 = (look.head as Vector2) + (pose.head as Vector2)
	_line(place.call(Vector2(body.x * 0.6, -2)), place.call(head), 4.0, color)
	_line(place.call(head), place.call(head + Vector2(look.snout, 2)), look.head_size * 0.55, color)
	_circle(place.call(head), look.head_size, color)
	# Tratto distintivo
	match look.feature:
		"wings":
			var root := Vector2(-1, -body.y * 0.7)
			var up := Vector2.from_angle(-2.2 + pose.wing) * 24.0
			_triangle(place.call(root + Vector2(5, 0)), place.call(root + up),
				place.call(root + Vector2(-11, 1)), accent)
		"bolts":
			for x: float in [-3.0, 3.0]:
				_triangle(place.call(head + Vector2(x - 2, -4)), place.call(head + Vector2(x - 5, -15)),
					place.call(head + Vector2(x + 2, -4)), accent)
		"horn":
			_triangle(place.call(head + Vector2(4, -5)), place.call(head + Vector2(16, -15)),
				place.call(head + Vector2(10, 0)), accent)
			for x: float in [-10.0, -1.0, 8.0]:
				_circle(place.call(Vector2(x, -body.y * 0.75)), 5.0, dark)
		"spikes":
			for x: float in [-11.0, -5.0, 1.0, 7.0]:
				_triangle(place.call(Vector2(x - 3, -body.y * 0.6)), place.call(Vector2(x - 4, -body.y - 9)),
					place.call(Vector2(x + 3, -body.y * 0.7)), accent)
	var eye: Vector2 = place.call(head + Vector2(2, -1))
	_circle(eye, 1.8, Color.WHITE)
	_circle(eye + Vector2(1, 0), 0.9, OUTLINE)
	if pose.fade > 0.0:
		for y in _image.get_height():
			for x in _image.get_width():
				if fmod(x * 0.37 + y * 0.61, 1.0) < pose.fade:
					_image.set_pixel(x, y, Color.TRANSPARENT)


func _paint(area: Rect2, color: Color, inside: Callable) -> void:
	var bounds := Rect2i(area.grow(1.0)).intersection(Rect2i(Vector2i.ZERO, _image.get_size()))
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			if inside.call(Vector2(x + 0.5, y + 0.5)):
				_image.set_pixel(x, y, color)


func _circle(at: Vector2, radius: float, color: Color) -> void:
	_paint(Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), color,
		func(p: Vector2) -> bool: return p.distance_to(at) <= radius)


func _ellipse(at: Vector2, radii: Vector2, tilt: float, color: Color) -> void:
	var reach := maxf(radii.x, radii.y)
	_paint(Rect2(at - Vector2.ONE * reach, Vector2.ONE * reach * 2.0), color,
		func(p: Vector2) -> bool: return ((p - at).rotated(-tilt) / radii).length() <= 1.0)


func _line(from: Vector2, to: Vector2, radius: float, color: Color) -> void:
	_paint(Rect2(from, Vector2.ZERO).expand(to).grow(radius), color, func(p: Vector2) -> bool:
		return p.distance_to(Geometry2D.get_closest_point_to_segment(p, from, to)) <= radius)


func _triangle(a: Vector2, b: Vector2, c: Vector2, color: Color) -> void:
	_paint(Rect2(a, Vector2.ZERO).expand(b).expand(c), color, func(p: Vector2) -> bool:
		return Geometry2D.point_is_inside_triangle(p, a, b, c))


func _outline() -> void:
	var source := _image.duplicate() as Image
	for y in range(1, source.get_height() - 1):
		for x in range(1, source.get_width() - 1):
			if source.get_pixel(x, y).a > 0.0:
				continue
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if source.get_pixel(x + step.x, y + step.y).a > 0.0:
					_image.set_pixel(x, y, OUTLINE)
					break


# --- Arena ---------------------------------------------------------------

func _background() -> Image:
	var image := Image.create_empty(480, 270, false, Image.FORMAT_RGBA8)
	var sky: Array[Color] = [Color("1b1435"), Color("2d1b4e"), Color("52265f"), Color("8a3560"),
		Color("c4505a"), Color("ee8456")]
	const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
	for y in 270:
		for x in 480:
			var level := clampf(y / 200.0, 0.0, 1.0) * (sky.size() - 1)
			var threshold: float = (BAYER[(y % 4) * 4 + x % 4] + 0.5) / 16.0
			var index := mini(int(level) + (1 if fmod(level, 1.0) > threshold else 0), sky.size() - 1)
			var pixel := sky[index]
			var sun := Vector2(x - 330, y - 128).length()
			if sun < 34.0 and not (y > 128 and y % 6 < (y - 122) / 9):
				pixel = Color("ffd98a")
			for ridge: Array in [[158.0, 24.0, 0.021, Color("6d2f5e")], [180.0, 17.0, 0.037, Color("43214d")],
					[206.0, 12.0, 0.053, Color("26163a")]]:
				var height: float = ridge[0] - absf(sin(x * ridge[2])) * ridge[1] \
					- absf(sin(x * ridge[2] * 2.7 + 1.0)) * ridge[1] * 0.5
				if y > height:
					pixel = ridge[3]
			image.set_pixel(x, y, pixel)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 60:
		image.set_pixel(rng.randi_range(0, 479), rng.randi_range(0, 70), Color("d9c8ff"))
	return image


func _ground() -> Image:
	# Larghezza uguale a Arena.GROUND.size.x
	var image := Image.create_empty(376, 70, false, Image.FORMAT_RGBA8)
	for y in 70:
		var inset := int(y * 0.12 + 2.0 * absf(sin(y * 0.4))) if y > 8 else 0
		for x in range(inset, 376 - inset):
			var brick := (x + (9 if (y / 10) % 2 == 0 else 0)) % 24
			var color := Color("4a3658")
			if y % 10 == 9 or brick == 0:
				color = Color("2c1f3b")
			elif y % 10 == 0 or brick == 1:
				color = Color("6a4c74")
			if y > 34:
				color = color.darkened((y - 34) * 0.012)
			if y < 5 + int(2.0 * absf(sin(x * 0.7))):
				color = Color("58a05a") if y > 1 else Color("a5dd74")
			if x == inset or x == 375 - inset:
				color = Color("1a1424")
			image.set_pixel(x, y, color)
	return image


func _icon() -> Image:
	_image = Image.create_empty(Layout.CELL.x, Layout.CELL.y, false, Image.FORMAT_RGBA8)
	_draw_creature(ICON_LOOK, _pose("normal_neutral", 2, 6))
	_outline()
	var icon := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	icon.fill(Color("52265f"))
	icon.blend_rect(_image, Rect2i(36, 24, 64, 64), Vector2i(0, 2))
	icon.resize(128, 128, Image.INTERPOLATE_NEAREST)
	return icon


# --- Font ----------------------------------------------------------------

## Glifi 5x7, una colonna per byte, bit basso in alto.
const GLYPHS := {
	" ": "0000000000", "!": "00005F0000", "\"": "0007000700", "#": "147F147F14", "%": "2313086462",
	"&": "3649562050", "'": "0008070300", "(": "001C224100", ")": "0041221C00", "*": "2A1C7F1C2A",
	"+": "08083E0808", ",": "0080703000", "-": "0808080808", ".": "0000606000", "/": "2010080402",
	"0": "3E5149453E", "1": "00427F4000", "2": "7249494946", "3": "2141494D33", "4": "1814127F10",
	"5": "2745454539", "6": "3C4A494931", "7": "4121110907", "8": "3649494936", "9": "464949291E",
	":": "0000140000", ";": "0040340000", "<": "0008142241", "=": "1414141414", ">": "0041221408",
	"?": "0201590906", "A": "7C1211127C", "B": "7F49494936", "C": "3E41414122", "D": "7F4141413E",
	"E": "7F49494941", "F": "7F09090901", "G": "3E41415173", "H": "7F0808087F", "I": "00417F4100",
	"J": "2040413F01", "K": "7F08142241", "L": "7F40404040", "M": "7F021C027F", "N": "7F0408107F",
	"O": "3E4141413E", "P": "7F09090906", "Q": "3E4151215E", "R": "7F09192946", "S": "2649494932",
	"T": "03017F0103", "U": "3F4040403F", "V": "1F2040201F", "W": "3F4038403F", "X": "6314081463",
	"Y": "0304780403", "Z": "6159494D43", "[": "007F414141", "]": "004141417F", "_": "4040404040",
	"→": "08082A1C08", "←": "081C2A0808", "↑": "04027F0204", "↓": "10207F2010",
}
const ACCENTED := {"À": "A", "È": "E", "É": "E", "Ì": "I", "Ò": "O", "Ù": "U"}


func _font() -> void:
	var characters: Array = GLYPHS.keys() + ACCENTED.keys()
	var image := Image.create_empty(128, 64, false, Image.FORMAT_RGBA8)
	var lines := PackedStringArray()
	for i in characters.size():
		var character: String = characters[i]
		@warning_ignore("integer_division")
		var cell := Vector2i(i % 16 * 8, i / 16 * 12)
		var hex: String = GLYPHS[ACCENTED.get(character, character)]
		for x in 5:
			var bits := hex.substr(x * 2, 2).hex_to_int()
			for y in 8:
				if bits & (1 << y):
					image.set_pixel(cell.x + x, cell.y + y + 3, Color.WHITE)
		if ACCENTED.has(character):
			var rising := character == "É"
			image.set_pixel(cell.x + (2 if rising else 2), cell.y + 1, Color.WHITE)
			image.set_pixel(cell.x + (3 if rising else 1), cell.y, Color.WHITE)
		var codes: Array[int] = [character.unicode_at(0)]
		if character.to_lower() != character:
			codes.append(character.to_lower().unicode_at(0))
		for code in codes:
			lines.append("char id=%d x=%d y=%d width=5 height=11 xoffset=0 yoffset=0 xadvance=6 page=0 chnl=15"
				% [code, cell.x, cell.y])
	image.save_png("res://assets/pixel_font.png")
	var file := FileAccess.open("res://assets/pixel_font.fnt", FileAccess.WRITE)
	file.store_string("info face=\"BeastPixel\" size=10 bold=0 italic=0 charset=\"\" unicode=1 stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=1,1\n"
		+ "common lineHeight=12 base=10 scaleW=128 scaleH=64 pages=1 packed=0\n"
		+ "page id=0 file=\"pixel_font.png\"\nchars count=%d\n" % lines.size() + "\n".join(lines) + "\n")
