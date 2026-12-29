class_name StagePlatform
extends Node2D
## Piano, limiti e telecamera comuni a tutte le arene. Solo fisica: il disegno e' di Backdrop.
## Coordinate nel mondo 480 x 270, con origine della scena a (0, 0).

const SPAWNS: Array[Vector2] = [Vector2(128, 203), Vector2(352, 203)]
const FLOOR_Y := 203.0
## Quanto si puo' uscire dai lati prima dell'eliminazione, nella modalita' precedente.
const KILL_MARGIN := 85.0

## Da impostare prima di entrare nell'albero.
var width_px := 640

## Sinistra, altezza e destra del piano.
var ground := Vector3.ZERO
var kill_rect_ltrb := Vector4.ZERO

@onready var cam: Camera2D = $Camera
@onready var surface: CollisionShape2D = $Ground/Surface


func _ready() -> void:
	var left := 240.0 - width_px * 0.5
	var right := 240.0 + width_px * 0.5
	ground = Vector3(left, FLOOR_Y, right)
	kill_rect_ltrb = Vector4(left - KILL_MARGIN, -32, right + KILL_MARGIN, 302)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width_px, 10)
	surface.position = Vector2(240, FLOOR_Y + 5)
	surface.shape = shape
	cam.position = Vector2(240, 135)
	cam.zoom = Vector2.ONE
	cam.enabled = true
	cam.make_current()


func outside(body_center: Vector2) -> bool:
	var r := kill_rect_ltrb
	return body_center.x < r.x or body_center.y < r.y or body_center.x > r.z or body_center.y > r.w
