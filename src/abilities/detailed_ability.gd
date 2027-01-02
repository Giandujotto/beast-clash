class_name DetailedAbility
extends FighterAbility
## Effetti dei combattenti con il set animato completo: archi, onde, polvere e fuoco a pixel interi.
## Sono solo grafica: aree e danni stanno in AttackData.

const RAGE_TINT := Color(1.35, 0.75, 0.68)
const GOLD := Color("ffb96a")
const PALE := Color("ffe8a6")
const DUST := Color("e1ac79")
## Durata delle onde del ruggito, piu' lunga del colpo.
const ROAR_TICKS := 18


## Chi mostra la Rage con fiamme o fumo dalla bocca tiene i suoi colori.
func tint() -> Color:
	var tinted := fighter.rage_left > 0 and fighter.is_alive() and fighter.data.rage_breath == null
	return RAGE_TINT if tinted else Color.WHITE


## Mosse disegnate con un giro completo attorno al corpo.
func spins(attack: AttackData) -> bool:
	return attack.slot == &"normal_backward"


func roars(attack: AttackData) -> bool:
	return attack.slot == &"special_neutral" and attack.projectile == null


func draw(canvas: CanvasItem) -> void:
	canvas.draw_set_transform(fighter.position.round(), 0.0, Vector2(fighter.facing, 1))
	if fighter.state == Fighter.State.RUN:
		_draw_dust(canvas, fighter.state_frame)
	elif fighter.state == Fighter.State.ATTACK:
		_draw_move(canvas, fighter.runner.attack, fighter.runner.frame - fighter.runner.attack.startup)
	canvas.draw_set_transform(Vector2.ZERO)


## "at" conta dal primo tick attivo.
func _draw_move(canvas: CanvasItem, attack: AttackData, at: int) -> void:
	var active := at >= 0 and at < attack.active
	if roars(attack):
		for ring in 3:
			var radius := 17 + at * 4 - ring * 14
			if at >= 0 and at < ROAR_TICKS and radius > 6:
				_arc(canvas, Vector2(3, -38), radius, 0.0, TAU, Color("fff5cd") if ring == 0 else GOLD, 2 if ring == 0 else 1)
	elif active and spins(attack):
		_arc(canvas, Vector2(0, -14), 54, at, at + 4.3, PALE, 3, 0.37)
		_arc(canvas, Vector2(0, -14), 61, at + 1, at + 3.4, Color("ffad52"), 1, 0.37)
	elif active and attack.slot == &"special_forward":
		_draw_dust(canvas, fighter.runner.frame)
	elif active and is_normal(attack):
		var height := -37 if attack.slot == &"normal_up" else (-5 if attack.slot == &"normal_down" else -21)
		_arc(canvas, Vector2(23, height), 30, -1.0, 0.72, Color("fff2be"), 2)


func _draw_dust(canvas: CanvasItem, time: int) -> void:
	for i in 8:
		canvas.draw_rect(Rect2(-30 - (i * 13 + time * 4) % 45, -(i * 7 + time) % 14, 2 + i % 4, 2), DUST)


## Arco di pixel interi; "squash" lo schiaccia in verticale.
func _arc(canvas: CanvasItem, center: Vector2, radius: float, from: float, to: float, color: Color,
		size: int, squash := 1.0) -> void:
	for i in int((to - from) * radius) + 1:
		var point := Vector2.from_angle(from + i / radius) * radius
		canvas.draw_rect(Rect2((center + Vector2(point.x, point.y * squash)).round(), Vector2.ONE * size), color)
