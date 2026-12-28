class_name FieldZone
extends Node2D
## Elemento lasciato sul campo da una creatura: pozza, pista di schiuma o miccia.

enum Kind { POOL, FOAM, FUSE }

const WARNING := 20

var kind := Kind.POOL
var source: Fighter
## Se impostato la miccia segue questo lottatore.
var bearer: Fighter
var attack: AttackData
var width := 44.0
var duration := 0
var left := 0
var exploding := false
var expired := false


func tick() -> void:
	left -= 1
	if bearer:
		position = bearer.center()
	if left <= 0:
		if kind == Kind.FUSE:
			exploding = true
		expired = true
	queue_redraw()


func covers(x: float) -> bool:
	return absf(x - position.x) <= width * 0.5


## Tratto effettivo, ritagliato ai bordi del terreno.
func span() -> Vector2:
	return Vector2(maxf(position.x - width * 0.5, source.ground_limits.x),
		minf(position.x + width * 0.5, source.ground_limits.y))


func _draw() -> void:
	var color := source.data.theme_color
	var ends := span() - Vector2.ONE * position.x
	match kind:
		Kind.POOL:
			draw_rect(Rect2(ends.x, -2, ends.y - ends.x, 4), color)
			draw_rect(Rect2(ends.x + 5, -3, ends.y - ends.x - 10, 1), color.lightened(0.6))
		Kind.FOAM:
			# Bordo tratteggiato, leggibile anche senza colore.
			var x := ends.x
			while x < ends.y:
				draw_rect(Rect2(x, -3, minf(5.0, ends.y - x), 3), color.lightened(0.35))
				draw_rect(Rect2(x + 1, -5, 2, 2), Color.WHITE)
				x += 8.0
		Kind.FUSE:
			var warning := left <= WARNING
			var radius := 3.0 + 4.0 * left / maxf(duration, 1.0)
			var at := Vector2(0, -18 if bearer else -5)
			draw_rect(Rect2((at - Vector2(4, 4)).round(), Vector2(8, 8)), Color("4a2c66"))
			draw_rect(Rect2((at - Vector2(2, 2)).round(), Vector2(4, 4)), Color.WHITE if warning and left % 6 < 3 else color)
			draw_line(at - Vector2(0, 4), at - Vector2(0, 4 + radius), Color("ffe08a"), 1.0)
			if warning:
				FighterAbility.draw_ring(self, Vector2.ZERO, width * 0.5, color, 20)
