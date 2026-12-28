extends Node2D
# Tutte le coordinate sono nel mondo 480 x 270, con origine della scena a (0, 0).
const Catalog = preload("res://bc_arenas/Catalog.gd")
const WIDTHS := [374, 640, 800]
const SPAWNS := [Vector2(128, 203), Vector2(352, 203)]
const WIND := [Vector2(14, 9), Vector2(39, 2), Vector2(7, -24),
    Vector2(5, 14), Vector2(16, 12), Vector2(2, -7)]
@export_range(0, 5) var stage_index := 0
@export_enum("Classica:374", "Lunga:640", "Estesa:800") var width_px: int = 640
@export var use_camera := true
@export var particles := true
var overview := false
var ground := Vector3.ZERO
var kill_rect_ltrb := Vector4.ZERO
var clock := 0.0
@onready var cam: Camera2D = $Camera
@onready var sky: Sprite2D = $Distance/Sky
@onready var air: Node2D = $Distance/Atmosphere
@onready var surface: CollisionShape2D = $Ground/Surface
@onready var slab: Sprite2D = $Floor

func _ready() -> void:
    air.draw.connect(_atmosphere)
    configure(stage_index, width_px)
    if use_camera:
        cam.enabled = true
        cam.make_current()

func configure(index: int, length_px: int = 640) -> void:
    stage_index = posmod(index, Catalog.STAGES.size())
    width_px = length_px if WIDTHS.has(length_px) else 640
    var style: Dictionary = Catalog.STAGES[stage_index]
    sky.texture = style["sky"]
    sky.position = Vector2(-32, 0)
    slab.texture = style["floor"]
    slab.scale = Vector2(float(width_px) / slab.texture.get_width(), 1)
    var left := 240.0 - width_px * 0.5
    var right := 240.0 + width_px * 0.5
    ground = Vector3(left, 203, right)
    kill_rect_ltrb = Vector4(left - 85, -32, right + 85, 302)
    slab.position = Vector2(left, 203)
    var shape := RectangleShape2D.new()
    shape.size = Vector2(width_px, 10)
    surface.position = Vector2(240, 208)
    surface.shape = shape
    cam.position = Vector2(240, 135)
    cam.zoom = Vector2.ONE
    air.queue_redraw()

func outside(body_center: Vector2) -> bool:
    var r := kill_rect_ltrb
    return body_center.x < r.x or body_center.y < r.y or body_center.x > r.z or body_center.y > r.w

# Chiamare dopo il movimento con i due perni ai piedi in coordinate della scena.
func follow(a: Vector2, b: Vector2, delta: float) -> void:
    if not use_camera:
        return
    var top := minf(a.y, b.y) - 94.0
    var bottom := maxf(249.0, maxf(a.y, b.y) + 32.0)
    var target_x := (a.x + b.x) * 0.5
    var span := absf(a.x - b.x) + 152.0
    if overview:
        target_x = 240.0
        span = maxf(width_px + 108.0, 2.0 * (maxf(absf(a.x-240), absf(b.x-240)) + 76))
    var wanted := minf(1.0, minf(480.0 / span, 270.0 / (bottom-top)))
    var z := minf(wanted, lerpf(cam.zoom.x, wanted, 1.0 - exp(-4.68 * delta)))
    var half_w := 240.0 / z
    var half_h := 135.0 / z
    var x := lerpf(cam.position.x, target_x, 1.0 - exp(-10.46 * delta))
    var y := lerpf(cam.position.y, 135.0, 1.0 - exp(-6.32 * delta))
    x = clampf(x, maxf(a.x, b.x) + 76 - half_w, minf(a.x, b.x) - 76 + half_w)
    y = clampf(y, bottom - half_h, top + half_h)
    if overview:
        x = 240.0
    cam.zoom = Vector2(z, z)
    cam.position = Vector2(x, y).round()
    parallax(cam.position.x)

func parallax(camera_x: float) -> void:
    sky.position.x = -32.0 - clampf(roundf((camera_x-240.0)*0.085), -32.0, 32.0)

func _process(delta: float) -> void:
    clock += delta
    air.queue_redraw()

func _atmosphere() -> void:
    air.draw_rect(Rect2(0, 0, 480, 270), Color("160f3024"))
    if not particles:
        return
    var wind: Vector2 = WIND[stage_index]
    var tint: Color = Catalog.STAGES[stage_index]["color"]
    for i in range(32):
        var x := fposmod(i*97.0 + clock*wind.x + sin(clock+i)*6.0 - cam.position.x*0.18, 504.0) - 12.0
        var y := fposmod(i*53.0 + clock*wind.y*(0.6+(i%7)*0.1), 280.0)
        var at := Vector2(x,y).floor()
        tint.a = 0.5 + 0.3*sin(clock*2.0 + i)
        air.draw_rect(Rect2(at, Vector2(4 if stage_index==1 else 1+i%2, 1)), tint)
        if stage_index == 0 or stage_index == 4:
            air.draw_rect(Rect2(at + Vector2.ONE, Vector2(2,1)), tint)
