class_name Arena
extends Node2D
## L'arena della partita in corso: monta il piano comune (StagePlatform), il fondale scelto e muove l'inquadratura.

const PLATFORM := preload("res://scenes/stage_platform.tscn")

## Un pixel sopra il terreno: le creature si appoggiano da sole nel primo frame.
const SPAWN_LIFT := Vector2.UP
const RESPAWN_POINTS: Array[Vector2] = [Vector2(190, 110), Vector2(290, 110)]
const TICK := 1.0 / 60.0
## Dopo un'eliminazione l'inquadratura aspetta, cosi' l'animazione sul bordo si vede.
const KO_HOLD := 20
## Spazio lasciato sopra i piedi di chi salta.
const HEADROOM := 76.0

var ground := Rect2()
## Superare questo rettangolo elimina la creatura, nella modalita' precedente.
var limits := Rect2()
var spawn_points: Array[Vector2] = []
var respawn_points := RESPAWN_POINTS
## Piano e telecamera.
var stage: StagePlatform
var backdrop: Backdrop


func _ready() -> void:
	stage = PLATFORM.instantiate()
	stage.width_px = GameSession.stage_width
	add_child(stage)
	var edges := stage.ground
	ground = Rect2(edges.x, edges.y, edges.z - edges.x, stage.surface.shape.size.y)
	var kill := stage.kill_rect_ltrb
	limits = Rect2(kill.x, kill.y, kill.z - kill.x, kill.w - kill.y)
	for point in stage.SPAWNS:
		spawn_points.append(point + SPAWN_LIFT)
	backdrop = Backdrop.new()
	backdrop.name = &"Backdrop"
	backdrop.battle = owner as Battle
	backdrop.stage = StageRegistry.find(GameSession.stage_id)
	backdrop.width = stage.width_px
	backdrop.left = ground.position.x
	backdrop.cam = stage.cam
	stage.get_node("Distance").add_child(backdrop)
	stage.cam.position.y = _level_height(1.0)


func is_out(point: Vector2) -> bool:
	return stage.outside(point)


## Direzione dal limite superato verso l'interno dello schermo.
func inward_from(point: Vector2) -> Vector2:
	if point.x < limits.position.x:
		return Vector2.RIGHT
	if point.x > limits.end.x:
		return Vector2.LEFT
	return Vector2.DOWN if point.y < limits.position.y else Vector2.UP


## Inquadra i combattenti in gioco; chi e' eliminato non conta finche' non rientra.
func follow(fighters: Array[Fighter]) -> void:
	var feet: Array[Vector2] = []
	for fighter in fighters:
		if fighter.state == Fighter.State.KO and fighter.state_frame < KO_HOLD:
			return
		if fighter.is_alive():
			feet.append(stage.to_local(fighter.global_position))
	if not feet.is_empty():
		_follow_level(feet[0], feet[-1])


## Trema solo l'inquadratura.
func shake(offset: Vector2) -> void:
	# Il piano non scende mai, altrimenti si aprirebbe una fessura sotto il fondale.
	stage.cam.offset = Vector2(offset.x, absf(offset.y))


## Altezza della telecamera che tiene i piedi sempre sulla stessa riga dello schermo.
func _level_height(zoom: float) -> float:
	return ground.position.y - (Backdrop.FEET_Y - 135.0) / zoom


## Tiene i due combattenti nell'inquadratura; nei salti alti allarga invece di salire.
func _follow_level(a: Vector2, b: Vector2) -> void:
	var cam := stage.cam
	var height := ground.position.y - minf(a.y, b.y) + HEADROOM
	var wanted := minf(1.0, minf(480.0 / (absf(a.x - b.x) + 152.0), (Backdrop.FEET_Y - Backdrop.COVERED) / height))
	var zoom := minf(wanted, lerpf(cam.zoom.x, wanted, 1.0 - exp(-4.68 * TICK)))
	var half := 240.0 / zoom
	var x := lerpf(cam.position.x, (a.x + b.x) * 0.5, 1.0 - exp(-10.46 * TICK))
	x = clampf(x, maxf(a.x, b.x) + 76.0 - half, minf(a.x, b.x) - 76.0 + half)
	cam.zoom = Vector2(zoom, zoom)
	cam.position = Vector2(roundf(x), _level_height(zoom))
