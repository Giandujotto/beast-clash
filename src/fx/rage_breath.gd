class_name RageBreath
extends Resource
## Accessorio visivo della Rage. I punti sono nelle celle degli atlanti, non nelle
## hitbox: x/y in pixel, z e' l'angolo del muso (gradi, rivolto verso l'esterno).
## Una cella con x < 0 non ha una bocca visibile. Nessuna particella ha collisioni.

enum Style { FIRE, SMOKE }

@export var style: Style = Style.FIRE
@export var anchors: Dictionary[String, PackedVector3Array] = {}

const NO_MOUTH := Vector3(-1, -1, 0)
const FIRE_EDGE := Color("c4311f")
const FIRE_BODY := Color("ff7a1f")
const FIRE_HOT := Color("ffc23d")
const FIRE_CORE := Color("fff3b8")
## Le forme cambiano ogni tre tick, come un'animazione disegnata a mano.
const FIRE_STEP := 3
const FIRE_LENGTH := 18.0
const SMOKE_EDGE := Color("17141b")
const SMOKE_BODY := Color("3a353f")
const SMOKE_LIGHT := Color("77707c")
const SMOKE_PUFFS := 5
const SMOKE_LIFE := 50


## Legge il fotogramma effettivo: le versioni a terra e in aria possono usare celle diverse.
func socket_for(texture: Texture2D) -> Vector3:
	var cell := texture as AtlasTexture
	if cell == null or cell.atlas == null:
		return NO_MOUTH
	var size := cell.region.size
	if size.x <= 0.0 or size.y <= 0.0:
		return NO_MOUTH
	var points: PackedVector3Array = anchors.get(cell.atlas.resource_path.get_file(), PackedVector3Array())
	var columns := int(cell.atlas.get_width() / size.x)
	var index := int(cell.region.position.y / size.y) * columns + int(cell.region.position.x / size.x)
	return points[index] if index >= 0 and index < points.size() else NO_MOUTH


## Trasforma la cella in coordinate locali rispetto ai piedi; specchia anche la direzione.
func draw_pose(canvas: CanvasItem, texture: Texture2D, origin: Vector2, side: int, tick: int) -> void:
	var socket := socket_for(texture)
	if socket.x < 0.0:
		return
	var root := Vector2((socket.x - origin.x) * side, socket.y - origin.y)
	# Le forme si calcolano rivolte a destra e si specchiano un pixel alla volta.
	var outward := Vector2.from_angle(deg_to_rad(socket.z))
	if outward.x < 0.0:
		# Testa girata all'indietro nel disegno: si specchia ancora.
		outward.x = -outward.x
		side = -side
	if style == Style.FIRE:
		_draw_fire(canvas, root, outward, side, tick)
	else:
		_draw_smoke(canvas, root, outward, side, tick)


static func _pixel(canvas: CanvasItem, root: Vector2, at: Vector2, side: int, color: Color, width := 1) -> void:
	var x := roundf(at.x)
	# Specchiata, la riga occupa le stesse colonne lette da destra.
	var left := x if side > 0 else -x - width
	canvas.draw_rect(Rect2(root.round() + Vector2(left, roundf(at.y)), Vector2(width, 1)), color)


## Una lingua di fuoco che esce dalle fauci e si piega verso l'alto, con qualche scintilla.
## Non usare i proiettili: l'effetto non si stacca dal mostro e non infligge danni.
func _draw_fire(canvas: CanvasItem, root: Vector2, outward: Vector2, side: int, tick: int) -> void:
	var time := floori(float(tick) / FIRE_STEP)
	var normal := outward.orthogonal()
	# orthogonal() punta verso l'alto per un muso rivolto a destra: la fiamma sale da quella parte.
	var reach := FIRE_LENGTH + 3.0 * sin(time * 1.9) + 1.5 * sin(time * 3.1)
	for y in range(floori(minf(outward.y * reach, 0.0)) - 9, ceili(maxf(outward.y * reach, 0.0)) + 7):
		for x in range(-6, ceili(reach) + 4):
			var point := Vector2(x, y)
			var along := point.dot(outward) + 2.0
			if along < 0.0 or along > reach:
				continue
			var t := along / reach
			var centre := t * t * 6.0 + sin(along * 0.55 - time * 1.3) * t * 1.8
			var half := lerpf(2.4, 4.6, minf(t * 4.0, 1.0)) * pow(1.0 - t, 0.75) + 0.6 * sin(along * 1.1 - time * 2.1) * t
			var off := absf(point.dot(normal) - centre)
			if off > half:
				continue
			var heat := (1.0 - off / maxf(half, 0.5)) * (1.0 - t * 0.85)
			var color := FIRE_EDGE
			if heat > 0.62:
				color = FIRE_CORE
			elif heat > 0.4:
				color = FIRE_HOT
			elif heat > 0.16:
				color = FIRE_BODY
			_pixel(canvas, root, point, side, color)
	for i in 3:
		var age := float(posmod(tick + i * 9, 27)) / 27.0
		var spark := outward * (8.0 + age * 12.0) + Vector2(sin(i * 2.1 + age * 6.0) * 2.0, -age * 13.0 - 2.0)
		_pixel(canvas, root, spark, side, FIRE_HOT if age < 0.45 else (FIRE_BODY if age < 0.75 else FIRE_EDGE))


## Sbuffi tondi di fumo nero: escono dalla bocca, rallentano, si gonfiano e salgono.
func _draw_smoke(canvas: CanvasItem, root: Vector2, outward: Vector2, side: int, tick: int) -> void:
	@warning_ignore("integer_division")
	var gap := SMOKE_LIFE / SMOKE_PUFFS
	var puffs := []
	for i in SMOKE_PUFFS:
		var clock := tick + i * gap
		var age := float(posmod(clock, SMOKE_LIFE)) / SMOKE_LIFE
		# Ogni sbuffo nuovo ha la sua deriva, costante finche' dura.
		var drift := sin(floorf(float(clock) / SMOKE_LIFE) * 2.7 + i * 1.9)
		var slowing := 1.0 - (1.0 - age) * (1.0 - age)
		var at := outward * (1.0 + slowing * 15.0) + Vector2(drift * age * 4.0, -age * age * 24.0)
		puffs.append([age, at.round(), 1.2 + 3.0 * sqrt(age)])
	puffs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	# Prima tutti i contorni, poi i corpi: gli sbuffi vicini si fondono in una sola nuvola.
	for puff: Array in puffs:
		_disc(canvas, root, puff[1], puff[2] + 1.0, side, Color(SMOKE_EDGE, _smoke_alpha(puff[0])))
	for puff: Array in puffs:
		_disc(canvas, root, puff[1], puff[2], side, Color(SMOKE_BODY, _smoke_alpha(puff[0])))
	for puff: Array in puffs:
		if puff[2] > 2.0:
			_pixel(canvas, root, puff[1] + Vector2(-1, -2), side, Color(SMOKE_LIGHT, _smoke_alpha(puff[0])), 2)


## Pieno per meta' della vita, poi si dirada a gradini.
static func _smoke_alpha(age: float) -> float:
	return 0.9 if age < 0.5 else (0.65 if age < 0.7 else (0.4 if age < 0.86 else 0.2))


static func _disc(canvas: CanvasItem, root: Vector2, center: Vector2, radius: float, side: int, color: Color) -> void:
	for y in range(-ceili(radius), ceili(radius) + 1):
		if absf(y) > radius:
			continue
		var half := roundf(sqrt(radius * radius - y * y))
		_pixel(canvas, root, center + Vector2(-half, y), side, color, int(half) * 2 + 1)
