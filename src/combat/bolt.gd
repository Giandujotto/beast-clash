class_name Bolt
extends Projectile
## Scarica elettrica: sfere, onde, lame e impulsi lasciati sul campo. Colpisce come un cerchio,
## una volta sola per gruppo (volley), e non si ferma contro altri proiettili.

enum Look { ORB, WAVE, BLADE, PULSE }

const ANGLE := 32.0
const PUSH := 0.65
const WARNING := Color("87efff")
const HALO := Color("1ad1ff")
const SPARK := Color("e8ffff")
const HEART := Color("a4fdff")
const IMPACT := preload("res://assets/sounds/impact.wav")

## Una sola mossa condivisa per ogni danno: contano solo danno, angolo e spinta.
static var _moves: Dictionary[float, AttackData] = {}

var look := Look.PULSE
var radius := 9.0
## Pixel per tick; y negativa verso l'alto.
var pace := Vector2.ZERO
var left := 1
var full := 1
var delay := 0
## Ampiezza dell'arco delle sfere: a meta' tragitto si allontanano, all'arrivo convergono.
var curve := 0.0

var _base := Vector2.ZERO
var _live := false


static func make(from: Fighter, kind: Look, at: Vector2, step: Vector2, ticks: int, size: float,
		damage: float, group: int) -> Bolt:
	var bolt := Bolt.new()
	bolt.shooter = from
	bolt.look = kind
	bolt.position = at
	bolt._base = at
	bolt.pace = step
	bolt.left = ticks
	bolt.full = ticks
	bolt.radius = size
	bolt.volley = group
	bolt.facing = 1 if step.x >= 0.0 else -1
	bolt.attack = _move(damage)
	return bolt


static func _move(damage: float) -> AttackData:
	if not _moves.has(damage):
		var move := AttackData.new()
		move.slot = &"bolt"
		move.display_name = "Scarica"
		move.damage = damage
		move.launch_angle = ANGLE
		move.launch_multiplier = PUSH
		move.effect_color = HALO
		move.hit_sound = IMPACT
		_moves[damage] = move
	return _moves[damage]


func tick() -> void:
	queue_redraw()
	if delay > 0:
		delay -= 1
		return
	_live = true
	age += 1
	left -= 1
	_base += pace
	position = _base - Vector2(0, curve * sin(PI * left / full))


func touches(box: Rect2) -> bool:
	return _live and position.distance_to(position.clamp(box.position, box.end)) <= radius


## Chi non si muove spinge lontano dal proprio centro.
func side_for(target: Fighter) -> int:
	if pace.x != 0.0:
		return int(signf(pace.x))
	return -1 if target.position.x < position.x else 1


func can_be_reflected() -> bool:
	return false


func stops_at_arena() -> bool:
	return false


func is_spent() -> bool:
	return left <= 0


func rect() -> Rect2:
	return Rect2(position - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)


func _draw() -> void:
	if delay > 0:
		# Preavviso: l'anello c'e', ma non colpisce ancora.
		_ring(radius, WARNING, 1, 0.3)
		draw_rect(Rect2(-1, -delay, 3, 3), Color("e1ffff"))
		return
	_ring(radius, HALO, 2, 1.5 if look == Look.BLADE else 1.0)
	for i in 6:
		draw_rect(Rect2((Vector2.from_angle(i + age) * radius * 0.7).round(), Vector2(3, 3)), SPARK)
	draw_rect(Rect2(-3, -3, 6, 6), HEART)


func _ring(size: float, color: Color, thick: int, squash: float) -> void:
	for i in int(TAU * size) + 1:
		var point := Vector2.from_angle(i / size) * size
		draw_rect(Rect2(Vector2(point.x, point.y * squash).round(), Vector2.ONE * thick), color)
