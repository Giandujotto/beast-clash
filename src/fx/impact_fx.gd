class_name ImpactFx
extends Node2D
## Impatto disegnato: una posa per tick, senza hitbox. Si elimina da solo.

var strip: Texture2D
var columns := 1
var _age := 0


func _physics_process(_delta: float) -> void:
	_age += 1
	if _age >= columns:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var cell := Vector2(strip.get_width() / float(columns), strip.get_height())
	draw_texture_rect_region(strip, Rect2((-cell * 0.5).round(), cell),
		Rect2(Vector2(mini(_age, columns - 1) * cell.x, 0), cell))
