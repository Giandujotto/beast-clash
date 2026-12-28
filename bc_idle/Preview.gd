extends Node2D
const Catalog = preload("res://bc_idle/Catalog.gd")
@onready var body: AnimatedSprite2D = $Body
var current := 4
var large := true

func _ready() -> void:
    show_idle()

func _draw() -> void:
    draw_rect(Rect2(0,0,480,270), Color("555570"))
    draw_rect(Rect2(0,186,480,84), Color("242438"))
    draw_rect(Rect2(0,186,480,1), Color("ffc779"))

func show_idle() -> void:
    body.stop()
    body.sprite_frames = Catalog.get_idle(Catalog.IDs[current], large)
    if body.sprite_frames:
        body.play(&"idle")
    $Title.text = "%02d / 14     %s      %s" % [current+1, Catalog.NAMES[current], Catalog.SIZES[int(large)] if body.sprite_frames else "solo grande"]

func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_LEFT, KEY_RIGHT:
                current = posmod(current + (1 if event.keycode == KEY_RIGHT else -1), 14)
                show_idle()
            KEY_G:
                large = not large
                show_idle()
            KEY_F:
                body.flip_h = not body.flip_h
            KEY_SPACE when body.sprite_frames:
                if body.is_playing():
                    body.pause()
                else:
                    body.play(&"idle")
            KEY_UP, KEY_DOWN when body.sprite_frames:
                body.pause()
                body.frame = posmod(body.frame + (1 if event.keycode == KEY_UP else -1), 16)
