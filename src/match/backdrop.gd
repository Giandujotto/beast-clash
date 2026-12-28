class_name Backdrop
extends Node2D
## Collega il modulo res://bc_beta/stages alla partita: disegna fondale, effetti e piano dietro al mondo.
## Solo grafica: legge inquadratura e tick, non tocca la simulazione.

const Module := preload("res://bc_beta/stages/Arena.gd")
## Riga dello schermo su cui poggiano i piedi: sopra ci sta il fondale, sotto il piano e la fascia di stato.
const FEET_Y := 190
## Righe coperte in alto dai pannelli.
const COVERED := 41

## Le tracce si leggono una volta sola.
static var _module: RefCounted

var battle: Battle
var width := 640
var left := -80.0
var cam: Camera2D


static func module() -> RefCounted:
	if _module == null:
		_module = Module.new()
	return _module


## Le arene selezionabili, nell'ordine di stages.json.
static func list() -> Array:
	return module().maps


static func index_of(id: String) -> int:
	for i in list().size():
		if list()[i].id == id:
			return i
	return -1


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var scenery := module()
	scenery.index = index_of(GameSession.stage_id)
	scenery.enabled = GameSession.stage_effects
	scenery.paint(self, cam.position.x - left, width, cam.zoom.x, FEET_Y, battle.stage_tick, 480, -cam.offset * cam.zoom.x)
