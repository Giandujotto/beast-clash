extends SceneTree
## Ricava da un'immagine di riferimento i fotogrammi individuali di una creatura.
## Ogni PNG ha la stessa tela, la stessa palette e i piedi sempre nello stesso punto.
## Uso: godot --headless --script res://tools/art/extract_frames.gd -- res://concept/estrazioni/dragon_frames.json
##
## Nel manifest ogni posa indica: rect (area nel sorgente), pivot (punto tra i piedi, nel
## sorgente), scale, erase (poligono da cancellare). Ogni animazione elenca le pose da usare.
##
## Opzioni per sorgenti piccole o con sfondo irregolare:
## min_chroma: separa la creatura per tinta calda invece che per colore di sfondo; vicino alla
## sagoma recupera anche i dettagli chiari quasi grigi (corna, artigli).
## scale3x: ingrandisce le pose con Scale3x, che mantiene i bordi netti. outline: contorno di 1 pixel.
## baseline (nella posa, al posto di pivot): quota dei piedi; la x e' il baricentro della sagoma.
## min_alpha: separa la creatura per opacita' (sorgenti con canale alfa).
## anchor "body" (nella posa): per le pose in aria allinea il corpo alla quota della posa "reference".
## strips: una striscia PNG per animazione invece di un file per fotogramma.
## effects: strisce di effetti; di ogni area si tengono i pixel della tinta indicata in keep.
## match_area: area in pixel sorgente a cui uniformare la taglia della posa.

const SAMPLES := 4
const NONE := -1

var _palette: Array[Color] = []
var _body_height := 0.0
var _index_cache := {}


func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.is_empty():
		printerr("Manca il percorso del manifest")
		quit(1)
		return
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(arguments[0]))
	var source := Image.load_from_file(manifest.source)
	source.convert(Image.FORMAT_RGBA8)
	var poses := {}
	if manifest.has("reference"):
		# La posa di riferimento va misurata per prima.
		_cut_out(source, manifest.poses[manifest.reference], manifest)
		_body_height = manifest.poses[manifest.reference].final_pivot.y - manifest.poses[manifest.reference].center_y
	for id: String in manifest.poses:
		poses[id] = _cut_out(source, manifest.poses[id], manifest)
	_build_palette(poses.values(), int(manifest.colors))
	var indexed := {}
	var sizes := {}
	for id: String in poses:
		indexed[id] = _to_indices(poses[id])
		if manifest.get("scale3x", false):
			indexed[id] = _scale3x(indexed[id], poses[id].get_size())
			manifest.poses[id].final_scale /= 3.0
			manifest.poses[id].final_pivot *= 3.0
			sizes[id] = poses[id].get_size() * 3
		else:
			sizes[id] = poses[id].get_size()
	DirAccess.make_dir_recursive_absolute(manifest.output)
	var rendered := {}
	var count := 0
	for anim: String in manifest.animations:
		var frames: Array = manifest.animations[anim]
		var strip: Image = null
		if manifest.get("strips", false):
			strip = Image.create_empty(int(manifest.canvas[0]) * frames.size(), int(manifest.canvas[1]), false, Image.FORMAT_RGBA8)
		for i in frames.size():
			var frame: Dictionary = frames[i]
			if not rendered.has(frame):
				rendered[frame] = _render(indexed[frame.pose], sizes[frame.pose],
					manifest.poses[frame.pose], frame, manifest)
			if strip:
				strip.blit_rect(rendered[frame], Rect2i(Vector2i.ZERO, rendered[frame].get_size()), Vector2i(i * int(manifest.canvas[0]), 0))
			else:
				(rendered[frame] as Image).save_png("%s/%s_%02d.png" % [manifest.output, anim, i])
			count += 1
		if strip:
			strip.save_png("%s/%s.png" % [manifest.output, anim])
	_save_effects(source, manifest)
	print("%d fotogrammi in %s" % [count, manifest.output])
	quit()


## Ritaglia la posa: toglie lo sfondo e tiene solo la sagoma connessa piu' grande.
func _cut_out(source: Image, pose: Dictionary, manifest: Dictionary) -> Image:
	var background := Color(manifest.get("background", "000000"))
	var min_chroma: float = manifest.get("min_chroma", 0.0)
	var rect := Rect2i(pose.rect[0], pose.rect[1], pose.rect[2], pose.rect[3])
	var image := source.get_region(rect)
	var width := image.get_width()
	var height := image.get_height()
	var polygon := PackedVector2Array()
	for point: Array in pose.get("erase", []):
		polygon.append(Vector2(point[0], point[1]) - Vector2(rect.position))
	var group := PackedInt32Array()
	group.resize(width * height)
	for y in height:
		for x in width:
			var color := image.get_pixel(x, y)
			var distance := absi(color.r8 - background.r8) + absi(color.g8 - background.g8) \
				+ absi(color.b8 - background.b8)
			var solid: bool = color.a8 >= int(manifest.min_alpha) if manifest.has("min_alpha") \
				else distance > manifest.get("tolerance", 0.0) if min_chroma <= 0.0 \
				else color.r8 - mini(color.g8, color.b8) > min_chroma
			if solid and not polygon.is_empty() and Geometry2D.is_point_in_polygon(Vector2(x, y), polygon):
				solid = false
			group[y * width + x] = 0 if solid else NONE
	if min_chroma > 0.0:
		_recover_highlights(image, group)
	var best := 0
	var best_size := 0
	var next := 0
	for start in group.size():
		if group[start] != 0:
			continue
		next += 1
		var size := 0
		var stack := PackedInt32Array([start])
		group[start] = next
		while not stack.is_empty():
			var at := stack[stack.size() - 1]
			stack.remove_at(stack.size() - 1)
			size += 1
			@warning_ignore("integer_division")
			var cell := Vector2i(at % width, at / width)
			for y in range(maxi(cell.y - 1, 0), mini(cell.y + 2, height)):
				for x in range(maxi(cell.x - 1, 0), mini(cell.x + 2, width)):
					if group[y * width + x] == 0:
						group[y * width + x] = next
						stack.append(y * width + x)
		if size > best_size:
			best_size = size
			best = next
	if min_chroma > 0.0:
		_fill_holes(group, best, width, height)
	var center_x := 0.0
	var center_y := 0.0
	var area := 0
	for i in group.size():
		if group[i] == best:
			center_x += i % width
			@warning_ignore("integer_division")
			center_y += i / width
			area += 1
	# Valori finali in pixel dell'immagine ritagliata, usati da _render.
	var scale: float = pose.scale
	if pose.has("match_area"):
		scale *= clampf(sqrt(pose.match_area / area), 0.85, 1.2)
	pose.final_scale = scale
	pose.center_y = center_y / area
	pose.final_pivot = Vector2(center_x / area, pose.baseline - rect.position.y) \
		if pose.has("baseline") \
		else Vector2(pose.pivot[0], pose.pivot[1]) - Vector2(rect.position)
	if pose.get("anchor", "") == "body":
		pose.final_pivot = Vector2(center_x / area, center_y / area + _body_height)
	if scale == 1.0:
		# Alla misura originale il perno intero permette una copia pixel per pixel.
		pose.final_pivot = (pose.final_pivot as Vector2).round()
	if manifest.has("sharpen"):
		_sharpen(image, manifest.sharpen)
	for i in group.size():
		if group[i] != best:
			@warning_ignore("integer_division")
			image.set_pixel(i % width, i / width, Color.TRANSPARENT)
		elif manifest.has("min_alpha"):
			var opaque := image.get_pixel(i % width, i / width)
			opaque.a = 1.0
			image.set_pixel(i % width, i / width, opaque)
	return image


## Aggiunge alla sagoma i pixel che spiccano sullo sfondo sfocato, partendo da quelli caldi.
func _recover_highlights(image: Image, group: PackedInt32Array) -> void:
	const REACH := 3
	const CONTRAST := 48
	const PASSES := 7
	var width := image.get_width()
	var height := image.get_height()
	var candidates: Array[Vector2i] = []
	for y in height:
		for x in width:
			if group[y * width + x] != NONE:
				continue
			var light := _brightness(image.get_pixel(x, y))
			var darkest := 255
			for ny in range(maxi(y - REACH, 0), mini(y + REACH + 1, height)):
				for nx in range(maxi(x - REACH, 0), mini(x + REACH + 1, width)):
					darkest = mini(darkest, _brightness(image.get_pixel(nx, ny)))
			if light - darkest > CONTRAST:
				candidates.append(Vector2i(x, y))
	for step in PASSES:
		var added: Array[Vector2i] = []
		for cell in candidates:
			if group[cell.y * width + cell.x] != NONE:
				continue
			for near: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN,
					Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
				var at := cell + near
				if at.x >= 0 and at.y >= 0 and at.x < width and at.y < height \
						and group[at.y * width + at.x] != NONE:
					added.append(cell)
					break
		for cell in added:
			group[cell.y * width + cell.x] = 0


func _brightness(color: Color) -> int:
	return maxi(color.r8, maxi(color.g8, color.b8))


func _sharpen(image: Image, amount: float) -> void:
	var source := image.duplicate() as Image
	for y in range(1, image.get_height() - 1):
		for x in range(1, image.get_width() - 1):
			var color := source.get_pixel(x, y)
			var mean := (source.get_pixel(x - 1, y) + source.get_pixel(x + 1, y)
				+ source.get_pixel(x, y - 1) + source.get_pixel(x, y + 1)) / 4.0
			var result := (color + (color - mean) * amount).clamp()
			result.a = color.a
			image.set_pixel(x, y, result)


## Algoritmo Scale3x: triplica i pixel smussando le diagonali, senza creare colori nuovi.
func _scale3x(source: PackedInt32Array, size: Vector2i) -> PackedInt32Array:
	var result := PackedInt32Array()
	result.resize(source.size() * 9)
	var at := func(x: int, y: int) -> int:
		return source[clampi(y, 0, size.y - 1) * size.x + clampi(x, 0, size.x - 1)]
	for y in size.y:
		for x in size.x:
			var a: int = at.call(x - 1, y - 1)
			var b: int = at.call(x, y - 1)
			var c: int = at.call(x + 1, y - 1)
			var d: int = at.call(x - 1, y)
			var e: int = at.call(x, y)
			var f: int = at.call(x + 1, y)
			var g: int = at.call(x - 1, y + 1)
			var h: int = at.call(x, y + 1)
			var i: int = at.call(x + 1, y + 1)
			var cells := [e, e, e, e, e, e, e, e, e]
			if b != h and d != f:
				if d == b: cells[0] = d
				if (d == b and e != c) or (b == f and e != a): cells[1] = b
				if b == f: cells[2] = f
				if (d == b and e != g) or (d == h and e != a): cells[3] = d
				if (b == f and e != i) or (h == f and e != c): cells[5] = f
				if d == h: cells[6] = d
				if (d == h and e != i) or (h == f and e != g): cells[7] = h
				if h == f: cells[8] = f
			for cell in 9:
				@warning_ignore("integer_division")
				result[(y * 3 + cell / 3) * size.x * 3 + x * 3 + cell % 3] = cells[cell]
	return result


## Ombre e contorni scuri interni sono quasi grigi: si recuperano riempiendo i piccoli buchi.
## Quelli grandi (tra le zampe o tra le corna) sono sfondo e restano trasparenti.
func _fill_holes(group: PackedInt32Array, best: int, width: int, height: int) -> void:
	var outside := PackedByteArray()
	outside.resize(group.size())
	var stack := PackedInt32Array()
	for x in width:
		stack.append(x)
		stack.append((height - 1) * width + x)
	for y in height:
		stack.append(y * width)
		stack.append(y * width + width - 1)
	while not stack.is_empty():
		var at := stack[stack.size() - 1]
		stack.remove_at(stack.size() - 1)
		if outside[at] == 1 or group[at] == best:
			continue
		outside[at] = 1
		var x := at % width
		if x > 0: stack.append(at - 1)
		if x < width - 1: stack.append(at + 1)
		if at >= width: stack.append(at - width)
		if at < group.size() - width: stack.append(at + width)
	const MAX_HOLE := 14
	for start in group.size():
		if outside[start] == 1 or group[start] == best:
			continue
		var hole := PackedInt32Array([start])
		outside[start] = 1
		var index := 0
		while index < hole.size():
			for step: int in [-1, 1, -width, width]:
				var near := hole[index] + step
				if outside[near] == 0 and group[near] != best:
					outside[near] = 1
					hole.append(near)
			index += 1
		if hole.size() <= MAX_HOLE:
			for at in hole:
				group[at] = best


## Palette comune a tutte le pose (k-means), cosi' i colori non cambiano tra un fotogramma e l'altro.
func _build_palette(images: Array, size: int) -> void:
	var samples: Array[Vector3] = []
	for image: Image in images:
		for y in range(0, image.get_height(), 3):
			for x in range(0, image.get_width(), 3):
				var color := image.get_pixel(x, y)
				if color.a > 0.0:
					samples.append(Vector3(color.r, color.g, color.b))
	samples.sort_custom(func(a: Vector3, b: Vector3) -> bool:
		return a.dot(Vector3(0.3, 0.6, 0.1)) < b.dot(Vector3(0.3, 0.6, 0.1)))
	var centers: Array[Vector3] = []
	for i in size:
		centers.append(samples[int((i + 0.5) / size * samples.size())])
	for iteration in 7:
		var sums: Array[Vector3] = []
		var counts: Array[int] = []
		sums.resize(size)
		counts.resize(size)
		for sample in samples:
			var index := _nearest(sample, centers)
			sums[index] += sample
			counts[index] += 1
		for i in size:
			if counts[i] > 0:
				centers[i] = sums[i] / counts[i]
	for center in centers:
		_palette.append(Color(center.x, center.y, center.z))


func _nearest(value: Vector3, centers: Array[Vector3]) -> int:
	var best := 0
	var best_distance := INF
	for i in centers.size():
		var distance := value.distance_squared_to(centers[i])
		if distance < best_distance:
			best_distance = distance
			best = i
	return best


func _to_indices(image: Image) -> PackedInt32Array:
	var centers: Array[Vector3] = []
	for color in _palette:
		centers.append(Vector3(color.r, color.g, color.b))
	var result := PackedInt32Array()
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			if color.a <= 0.0:
				result.append(NONE)
				continue
			var key := color.to_rgba32()
			if not _index_cache.has(key):
				_index_cache[key] = _nearest(Vector3(color.r, color.g, color.b), centers)
			result.append(_index_cache[key])
	return result


## Per ogni pixel della tela sceglie il colore di palette piu' frequente nell'area del sorgente:
## niente sfocature e niente mezze trasparenze.
func _render(indices: PackedInt32Array, size: Vector2i, pose: Dictionary, frame: Dictionary,
		manifest: Dictionary) -> Image:
	var canvas := Vector2i(manifest.canvas[0], manifest.canvas[1])
	var feet := Vector2(manifest.feet[0], manifest.feet[1])
	var pivot: Vector2 = pose.final_pivot
	var angle := deg_to_rad(frame.get("rotate", 0.0))
	var shift := Vector2(frame.offset[0], frame.offset[1]) if frame.has("offset") else Vector2.ZERO
	# Si ruota attorno al centro del corpo, non ai piedi.
	var center := feet - Vector2(0, manifest.body_center)
	var image := Image.create_empty(canvas.x, canvas.y, false, Image.FORMAT_RGBA8)
	# Solo la parte di tela che la posa puo' coprire, anche ruotata.
	var reach := Rect2(feet - pivot * float(pose.final_scale), Vector2(size) * float(pose.final_scale))
	if angle != 0.0:
		var radius := 0.0
		for corner: Vector2 in [reach.position, reach.end, Vector2(reach.position.x, reach.end.y), Vector2(reach.end.x, reach.position.y)]:
			radius = maxf(radius, corner.distance_to(center))
		reach = Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
	reach.position += shift
	var area := Rect2i(reach.grow(2.0)).intersection(Rect2i(Vector2i.ZERO, canvas))
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var votes := {}
			var solid := 0
			for sample in SAMPLES * SAMPLES:
				@warning_ignore("integer_division")
				var inner := Vector2(sample % SAMPLES + 0.5, sample / SAMPLES + 0.5) / SAMPLES
				var at := Vector2(x, y) + inner - shift
				at = center + (at - center).rotated(angle)
				var from := Vector2i(((at - feet) / float(pose.final_scale) + pivot).floor())
				if from.x < 0 or from.y < 0 or from.x >= size.x or from.y >= size.y:
					continue
				var index := indices[from.y * size.x + from.x]
				if index != NONE:
					solid += 1
					votes[index] = votes.get(index, 0) + 1
			if solid * 2 < SAMPLES * SAMPLES:
				continue
			var best: int = votes.keys()[0]
			for index: int in votes:
				if votes[index] > votes[best]:
					best = index
			image.set_pixel(x, y, _palette[best])
	if manifest.has("outline"):
		_add_outline(image, Color(manifest.outline))
	return image


func _save_effects(source: Image, manifest: Dictionary) -> void:
	var folder: String = manifest.output + "/effects"
	for id: String in manifest.get("effects", {}):
		var effect: Dictionary = manifest.effects[id]
		DirAccess.make_dir_recursive_absolute(folder)
		var cell := Vector2i(effect.canvas[0], effect.canvas[1])
		var scale: float = effect.scale
		var strip := Image.create_empty(cell.x * effect.rects.size(), cell.y, false, Image.FORMAT_RGBA8)
		for i: int in effect.rects.size():
			var rect := Rect2i(effect.rects[i][0], effect.rects[i][1], effect.rects[i][2], effect.rects[i][3])
			var middle := Vector2(rect.get_center())
			for y in cell.y:
				for x in cell.x:
					var from := Vector2i(((Vector2(x + 0.5, y + 0.5) - Vector2(cell) * 0.5) / scale + middle).floor())
					if not rect.has_point(from) or from.x < 0 or from.y < 0 \
							or from.x >= source.get_width() or from.y >= source.get_height():
						continue
					var color := source.get_pixelv(from)
					if color.a8 >= int(effect.get("min_alpha", manifest.min_alpha)) and _has_tint(color, effect.keep):
						color.a = 1.0
						strip.set_pixel(i * cell.x + x, y, color)
		strip.save_png("%s/%s.png" % [folder, id])


static func _has_tint(color: Color, tint: String) -> bool:
	match tint:
		"fire":
			return color.r8 > 215 and color.g8 > 95 and (color.g8 - color.b8 > 45 or color.g8 > 235)
		"bright":
			return color.r8 > 190 and color.g8 > 140
		"electric":
			return color.b8 > 150 and color.b8 - color.r8 > 35
	return true


func _add_outline(image: Image, color: Color) -> void:
	var source := image.duplicate() as Image
	var bounds := Rect2i(Vector2i.ZERO, source.get_size())
	for y in bounds.size.y:
		for x in bounds.size.x:
			if source.get_pixel(x, y).a > 0.0:
				continue
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var near := Vector2i(x, y) + step
				if bounds.has_point(near) and source.get_pixelv(near).a > 0.0:
					image.set_pixel(x, y, color)
					break
