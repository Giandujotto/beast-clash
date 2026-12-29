extends SceneTree
## Ricava le icone di selezione e battaglia (creatures/<id>/icon.png, 28x28, e large/icon.png, 84x84) dai
## disegni grandi: ritaglia la testa, la riduce, accende i colori e aggiunge il contorno scuro.
## La voce "icon" del data.json indica il disegno ("drawing") e il ritaglio ("head"): x, y e lato in frazioni
## della larghezza del disegno, poi centro e raggi dell'ellisse che separa la testa dal corpo, in frazioni del
## ritaglio. Con "portrait": true rifa' anche il ritratto 36x36.
## Uso: godot --headless --script res://tools/art/build_icons.gd [-- id ...]   (poi --import)

const Files := preload("res://tools/lib/creature_files.gd")
const OUTLINE := Color("120c14")

func _initialize() -> void:
	var failed := 0
	var count := 0
	for id in Files.ids(Array(OS.get_cmdline_user_args())):
		var look: Dictionary = Files.read(id).get("icon", {})
		if look.is_empty():
			continue
		var folder := Files.folder(id)
		DirAccess.make_dir_recursive_absolute(folder + "large")
		failed += int(_icon(look, 28).save_png(folder + "icon.png") != OK)
		failed += int(_icon(look, 84).save_png(folder + "large/icon.png") != OK)
		if look.get("portrait", false):
			failed += int(_icon(look, 36).save_png(folder + "portrait.png") != OK)
		count += 1
	print("Icone create: %d, %d errori" % [count, failed])
	quit(1 if failed else 0)


func _icon(look: Dictionary, side: int) -> Image:
	var drawing := Image.load_from_file(ProjectSettings.globalize_path(look.drawing))
	drawing.convert(Image.FORMAT_RGBA8)
	var inner := side - 2
	var icon := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	var small := _shrink(_head(drawing, look.head), inner)
	_keep_largest(small)
	var levels := _levels(small)
	for y in inner:
		for x in inner:
			var color := small.get_pixel(x, y)
			if color.a > 0.0:
				var light := clampf(remap(color.v, levels.x, levels.y, 0.1, 1.0), 0.06, 1.0)
				icon.set_pixel(x + 1, y + 1, Color.from_hsv(color.h, minf(color.s * 1.3, 1.0), light))
	var outlined: Image = icon.duplicate()
	for y in side:
		for x in side:
			if icon.get_pixel(x, y).a == 0.0:
				for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var near := Vector2i(x, y) + step
					if Rect2i(0, 0, side, side).has_point(near) and icon.get_pixelv(near).a > 0.0:
						outlined.set_pixel(x, y, OUTLINE)
	return outlined


func _head(drawing: Image, crop: Array) -> Image:
	var used := drawing.get_used_rect()
	var side := int(crop[2] * used.size.x)
	var from := used.position + Vector2i(int(crop[0] * used.size.x), int(crop[1] * used.size.x))
	var head := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	for y in side:
		for x in side:
			var at := from + Vector2i(x, y)
			var out := (Vector2(x, y) / side - Vector2(crop[3], crop[4])) / Vector2(crop[5], crop[6])
			# Il bordo ondulato fa sembrare il taglio del collo un ciuffo invece di una curva netta.
			if used.has_point(at) and out.length() < 1.0 + 0.07 * sin(out.angle() * 17.0):
				head.set_pixel(x, y, drawing.get_pixelv(at))
	return head


## Media dei pixel di partenza pesata sull'opacita', con bordo netto.
func _shrink(from: Image, side: int) -> Image:
	var to := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	var ratio := from.get_width() / float(side)
	for y in side:
		for x in side:
			var sum := Vector3.ZERO
			var solid := 0.0
			var count := 0
			for yy in range(int(y * ratio), maxi(int((y + 1) * ratio), int(y * ratio) + 1)):
				for xx in range(int(x * ratio), maxi(int((x + 1) * ratio), int(x * ratio) + 1)):
					var color := from.get_pixel(mini(xx, from.get_width() - 1), mini(yy, from.get_height() - 1))
					sum += Vector3(color.r, color.g, color.b) * color.a
					solid += color.a
					count += 1
			if solid / count > 0.45:
				sum /= solid
				to.set_pixel(x, y, Color(sum.x, sum.y, sum.z))
	return to


## Toglie baffi, punte d'ala e altri frammenti staccati dalla testa.
func _keep_largest(image: Image) -> void:
	var bounds := Rect2i(Vector2i.ZERO, image.get_size())
	var seen := {}
	var largest: Array[Vector2i] = []
	for y in bounds.size.y:
		for x in bounds.size.x:
			var start := Vector2i(x, y)
			if seen.has(start) or image.get_pixelv(start).a == 0.0:
				continue
			var part: Array[Vector2i] = [start]
			seen[start] = true
			var next := 0
			while next < part.size():
				for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var near := part[next] + step
					if bounds.has_point(near) and not seen.has(near) and image.get_pixelv(near).a > 0.0:
						seen[near] = true
						part.append(near)
				next += 1
			if part.size() > largest.size():
				largest = part
	var kept := {}
	for at in largest:
		kept[at] = true
	for at: Vector2i in seen:
		if not kept.has(at):
			image.set_pixelv(at, Color.TRANSPARENT)


## Luminosita' piu' bassa e piu' alta, senza gli estremi.
func _levels(image: Image) -> Vector2:
	var values: Array[float] = []
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.0:
				values.append(image.get_pixel(x, y).v)
	values.sort()
	return Vector2(values[int(values.size() * 0.05)], values[int(values.size() * 0.96)])
