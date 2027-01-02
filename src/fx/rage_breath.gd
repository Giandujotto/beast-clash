class_name RageBreath
extends Resource
## Accessorio visivo della Rage. I punti sono nelle celle degli atlanti, non nelle
## hitbox: x/y in pixel, z e' l'angolo del muso (gradi, rivolto verso l'esterno).
## Una cella con x < 0 non ha una bocca visibile. Nessuna particella ha collisioni.

enum Style { FIRE, SMOKE }

@export var style: Style = Style.FIRE
@export var anchors: Dictionary[String, PackedVector3Array] = {}

const NO_MOUTH := Vector3(-1, -1, 0)
const FIRE_EDGE := Color("bd3829")
const FIRE_BODY := Color("ff792b")
const FIRE_CORE := Color("ffdf80")
const SMOKE_EDGE := Color("29252c")
const SMOKE_BODY := Color("40383d")
const SMOKE_LIGHT := Color("62535a")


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
	var outward := Vector2.from_angle(deg_to_rad(socket.z))
	outward.x *= side
	if style == Style.FIRE:
		_draw_fire(canvas, root, outward, tick)
	else:
		_draw_smoke(canvas, root, outward, tick)


static func _pixel(canvas: CanvasItem, at: Vector2, size: Vector2, color: Color) -> void:
	canvas.draw_rect(Rect2((at - size * 0.5).round(), size), color)


## Una brace presso la mandibola e lingue brevi, animate in pixel interi.
## Non usare i proiettili: l'effetto non si stacca dal mostro e non infligge danni.
func _draw_fire(canvas: CanvasItem, root: Vector2, outward: Vector2, tick: int) -> void:
	var normal := outward.orthogonal()
	for i in 4:
		var age := float(posmod(tick + i * 5, 20)) / 20.0
		var sway := sin((tick + i * 11) * 0.32) * (1.0 + age * 2.0)
		var at := root + outward * (2.0 + age * 12.0) + normal * sway + Vector2.UP * age * 5.0
		var size := maxf(2.0, roundf(6.0 * (1.0 - age)))
		_pixel(canvas, at, Vector2(size + 2.0, size), FIRE_EDGE)
		_pixel(canvas, at + Vector2.UP, Vector2(size, maxf(1.0, size - 1.0)), FIRE_BODY)
		if age < 0.5:
			_pixel(canvas, at, Vector2(3, 2), FIRE_CORE)
		else:
			_pixel(canvas, at + normal * 2.0, Vector2.ONE, FIRE_BODY)
	_pixel(canvas, root + outward, Vector2(4, 3), FIRE_BODY)
	_pixel(canvas, root + outward, Vector2(2, 2), FIRE_CORE)


## Sbuffi scuri, stretti alla bocca, che crescono e si dissolvono verso l'alto.
func _draw_smoke(canvas: CanvasItem, root: Vector2, outward: Vector2, tick: int) -> void:
	var breath := 0.75 + 0.25 * sin(tick * 0.12)
	for i in range(4, -1, -1):
		var age := float(posmod(tick + i * 7, 35)) / 35.0
		var at := root + outward * (2.0 + age * 13.0) + Vector2.UP * (age * age * 17.0)
		at += outward.orthogonal() * sin(i * 2.3 + tick * 0.09) * age * 2.0
		var size := roundf((4.0 + age * 7.0) * breath)
		var alpha := (1.0 - age) * 0.92
		_pixel(canvas, at, Vector2(size + 2, size - 1), Color(SMOKE_EDGE, alpha))
		_pixel(canvas, at + Vector2.UP, Vector2(size, size + 1), Color(SMOKE_BODY, alpha))
		_pixel(canvas, at + Vector2(-1, -2), Vector2(maxf(size - 3, 1), 2), Color(SMOKE_LIGHT, alpha * 0.7))
	_pixel(canvas, root + outward, Vector2(3, 3), SMOKE_EDGE)
