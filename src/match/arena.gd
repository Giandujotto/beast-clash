class_name Arena
extends Node2D
## Terreno piatto e quattro limiti di eliminazione della partita in corso.
## Le costanti descrivono l'arena originale; le sei arene di bc_arenas portano le proprie misure.

const StageScene := preload("res://bc_arenas/Arena.tscn")
const Catalog := preload("res://bc_arenas/Catalog.gd")

const GROUND := Rect2(52, 205, 376, 200)
## Superare questo rettangolo elimina la creatura.
const LIMITS := Rect2(-55, -75, 590, 400)
## Un pixel sopra il terreno: le creature si appoggiano da sole nel primo frame.
const SPAWN_POINTS: Array[Vector2] = [Vector2(150, 204), Vector2(330, 204)]
const RESPAWN_POINTS: Array[Vector2] = [Vector2(190, 110), Vector2(290, 110)]
const TICK := 1.0 / 60.0
## Dopo un'eliminazione l'inquadratura aspetta, cosi' l'animazione sul bordo si vede.
const KO_HOLD := 20
## Suolo disegnato oltre i muri, e quanto passa sotto il bordo del tratto principale.
const FLOOR_MARGIN := 300
const OVERLAP := 26.0
## Spazio lasciato sopra i piedi di chi salta.
const HEADROOM := 76.0

var ground := GROUND
var limits := LIMITS
var spawn_points := SPAWN_POINTS
var respawn_points := RESPAWN_POINTS
## Istanza di bc_arenas/Arena.tscn, oppure null nell'arena originale.
var stage: Node2D
## Fondale del modulo Quattro Arene, oppure null.
var backdrop: Backdrop


func _ready() -> void:
	var index := stage_index(GameSession.stage_id)
	if Backdrop.index_of(GameSession.stage_id) >= 0:
		_mount(0, GameSession.stage_width)
		_dress()
	elif index >= 0:
		_mount(index, GameSession.stage_width)
	else:
		_build_original()


## Posizione nel catalogo, -1 per l'arena originale.
static func stage_index(id: String) -> int:
	for i in Catalog.STAGES.size():
		if Catalog.STAGES[i].id == id:
			return i
	return -1


func is_original() -> bool:
	return stage == null


func is_out(point: Vector2) -> bool:
	return stage.outside(point) if stage else not limits.has_point(point)


## Direzione dal limite superato verso l'interno dello schermo.
func inward_from(point: Vector2) -> Vector2:
	if point.x < limits.position.x:
		return Vector2.RIGHT
	if point.x > limits.end.x:
		return Vector2.LEFT
	return Vector2.DOWN if point.y < limits.position.y else Vector2.UP


## Inquadra i combattenti in gioco; chi e' eliminato non conta finche' non rientra.
func follow(fighters: Array[Fighter]) -> void:
	if stage == null:
		return
	var feet: Array[Vector2] = []
	for fighter in fighters:
		if fighter.state == Fighter.State.KO and fighter.state_frame < KO_HOLD:
			return
		if fighter.is_alive():
			feet.append(stage.to_local(fighter.global_position))
	if feet.is_empty():
		return
	if backdrop:
		_follow_level(feet[0], feet[-1])
	else:
		stage.follow(feet[0], feet[-1], TICK)


## Trema solo l'inquadratura.
func shake(offset: Vector2) -> void:
	# Il piano non scende mai, altrimenti si aprirebbe una fessura sotto il fondale.
	stage.cam.offset = Vector2(offset.x, absf(offset.y)) if backdrop else offset


## Prosegue il disegno del suolo oltre i muri, che sono invisibili: l'inquadratura non mostra il vuoto.
func extend_floor() -> void:
	if backdrop:
		return # Il suo piano e' gia' continuo.
	var slab: Sprite2D = stage.slab if stage else $Ground
	var texture := slab.texture
	var margin := int(texture.get_width() * 0.12)
	var strip := texture.get_width() - margin * 2
	for side: int in [-1, 1]:
		var edge := ground.position.x if side < 0 else ground.end.x
		var inner := edge - side * OVERLAP
		var covered := 0
		while covered < FLOOR_MARGIN:
			var piece := Sprite2D.new()
			piece.texture = texture
			piece.region_enabled = true
			piece.region_rect = Rect2(margin, 0, strip, texture.get_height())
			piece.centered = false
			piece.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			piece.z_index = slab.z_index - 1
			piece.position = Vector2(roundf(inner + (covered if side > 0 else -covered - strip)), slab.position.y)
			add_child(piece)
			covered += strip


## Stesso piano, limiti e partenze delle altre arene; cambiano solo disegni e inquadratura.
func _dress() -> void:
	for hidden: CanvasItem in [stage.sky, stage.air, stage.slab]:
		hidden.visible = false
	stage.set_process(false)
	backdrop = Backdrop.new()
	backdrop.name = &"Backdrop"
	backdrop.battle = owner as Battle
	backdrop.width = stage.width_px
	backdrop.left = ground.position.x
	backdrop.cam = stage.cam
	stage.get_node("Distance").add_child(backdrop)
	stage.cam.position.y = _level_height(1.0)


## Altezza della telecamera che tiene i piedi sempre sulla stessa riga dello schermo.
func _level_height(zoom: float) -> float:
	return ground.position.y - (Backdrop.FEET_Y - 135.0) / zoom


## Come la telecamera di bc_arenas, ma senza salire: nei salti alti allarga.
func _follow_level(a: Vector2, b: Vector2) -> void:
	var cam: Camera2D = stage.cam
	var height := ground.position.y - minf(a.y, b.y) + HEADROOM
	var wanted := minf(1.0, minf(480.0 / (absf(a.x - b.x) + 152.0), (Backdrop.FEET_Y - Backdrop.COVERED) / height))
	var zoom := minf(wanted, lerpf(cam.zoom.x, wanted, 1.0 - exp(-4.68 * TICK)))
	var half := 240.0 / zoom
	var x := lerpf(cam.position.x, (a.x + b.x) * 0.5, 1.0 - exp(-10.46 * TICK))
	x = clampf(x, maxf(a.x, b.x) + 76.0 - half, minf(a.x, b.x) - 76.0 + half)
	cam.zoom = Vector2(zoom, zoom)
	cam.position = Vector2(roundf(x), _level_height(zoom))


func _mount(index: int, width: int) -> void:
	$Ground.queue_free()
	stage = StageScene.instantiate()
	stage.stage_index = index
	stage.width_px = width
	add_child(stage)
	var edges: Vector3 = stage.ground
	ground = Rect2(edges.x, edges.y, edges.z - edges.x, stage.surface.shape.size.y)
	var kill: Vector4 = stage.kill_rect_ltrb
	limits = Rect2(kill.x, kill.y, kill.z - kill.x, kill.w - kill.y)
	spawn_points = []
	for point: Vector2 in stage.SPAWNS:
		spawn_points.append(point + Vector2.UP)


func _build_original() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = GROUND.size
	shape.shape = box
	shape.position = GROUND.get_center()
	body.add_child(shape)
	add_child(body)
