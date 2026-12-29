class_name Backdrop
extends Node2D
## Disegna fondale, effetti e piano dell'arena dietro al mondo.
## Solo grafica: legge inquadratura e tick, non tocca la simulazione.

## Riga dello schermo su cui poggiano i piedi: sopra ci sta il fondale, sotto il piano e la fascia di stato.
const FEET_Y := 190
## Righe coperte in alto dai pannelli.
const COVERED := 41
const VIEW_WIDTH := 480
## Righe del fondale sopra i piedi.
const RISE := 170
const FLOOR_RISE := 10
const FLOOR_HEIGHT := 56
const EMPTY := Color("14111e")
const SHADE := Color(0.102, 0.075, 0.176)
const SHADE_BANDS := 15
const OUTSIDE := Color("1c112b5e")
const EDGE := Color("ffec92")
const BELOW := Color("120e20")

var battle: Battle
var stage: StageData
var width := 640
var left := -80.0
var cam: Camera2D


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var middle := cam.position.x - left
	var top := FEET_Y - RISE
	# Il fondale scorre per tutta la sua larghezza da un muro all'altro.
	var scroll := roundi((stage.backdrop.get_width() - VIEW_WIDTH) * clampf((middle - 65.0) / (width - 130.0), 0.0, 1.0))
	draw_rect(Rect2(0, 0, VIEW_WIDTH, 270), EMPTY)
	draw_texture(stage.backdrop, Vector2(-scroll, top))
	if GameSession.stage_effects:
		_draw_effects(Vector2(-scroll, top))
	for i in SHADE_BANDS:
		draw_rect(Rect2(0, top + 100 + i * 4, VIEW_WIDTH, 4), Color(SHADE, stage.shade * (i + 1) / SHADE_BANDS))
	# Quando l'inquadratura trema si sposta solo il piano.
	var jolt := -cam.offset * cam.zoom.x
	_draw_floor(middle, jolt)
	_draw_edges(middle, jolt)
	draw_rect(Rect2(0, FEET_Y + 46, VIEW_WIDTH, 270 - FEET_Y - 46), BELOW)


func _draw_effects(origin: Vector2) -> void:
	var track := stage.track()
	if track.is_empty():
		return
	var pixels: PackedByteArray = track.frames[floori(float(battle.stage_tick) / track.step) % track.frames.size()]
	for k in range(0, pixels.size(), 6):
		var at := origin + Vector2(pixels[k] + pixels[k + 1] * 256, pixels[k + 2])
		draw_rect(Rect2(at, Vector2(pixels[k + 3], pixels[k + 4])), track.colors[pixels[k + 5]])


func _draw_floor(middle: float, jolt: Vector2) -> void:
	var tile := stage.floor_texture.get_width()
	var span := maxi(1, roundi(tile * cam.zoom.x))
	var from := roundi(VIEW_WIDTH * 0.5 + ((width - tile) * 0.5 - middle) * cam.zoom.x + jolt.x)
	var x := posmod(from, span) - span
	while x < VIEW_WIDTH:
		draw_texture_rect(stage.floor_texture, Rect2(x, FEET_Y - FLOOR_RISE + roundi(jolt.y), span, FLOOR_HEIGHT), false)
		x += span


## Oltre i muri il paesaggio si scurisce; una freccia segna il bordo.
func _draw_edges(middle: float, jolt: Vector2) -> void:
	for side in 2:
		var edge := roundi(VIEW_WIDTH * 0.5 + (side * width - middle) * cam.zoom.x + jolt.x)
		if edge < 0 or edge > VIEW_WIDTH:
			continue
		var direction := 1 if side == 0 else -1
		draw_rect(Rect2(0 if side == 0 else edge, FEET_Y - RISE, edge if side == 0 else VIEW_WIDTH - edge, 216), OUTSIDE)
		for j in 2:
			for k in range(-4, 5):
				draw_rect(Rect2(edge + direction * (6 + j * 5 - absi(k)), FEET_Y + k, 2, 1), EDGE)
