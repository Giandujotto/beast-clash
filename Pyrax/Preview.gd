extends Node2D
# Visualizzatore isolato. Non richiede azioni nel progetto.
const CLIPS = [
    "idle", "walk", "run", "jump", "fall", "landing", "hurt", "stun",
    "block", "knockback", "recovery", "victory", "defeat",
    "normal_neutral", "normal_forward", "normal_up", "normal_down", "normal_backward",
    "special_neutral", "special_forward", "special_up", "special_down", "special_backward"
]
@onready var body: AnimatedSprite2D = $Body
var current := 0

func _ready() -> void:
    body.position = (get_viewport_rect().size * Vector2(0.5, 0.72)).round()
    for clip in CLIPS:
        assert(body.sprite_frames.has_animation(clip))
    play_clip(0)
    queue_redraw()

func _draw() -> void:
    var size := get_viewport_rect().size
    var y := roundf(size.y * 0.72)
    draw_rect(Rect2(Vector2.ZERO, size), Color("302941"))
    draw_rect(Rect2(0, y, size.x, size.y - y), Color("191628"))
    draw_line(Vector2(0, y), Vector2(size.x, y), Color("f5a867"), 1.0)

func play_clip(index: int) -> void:
    current = posmod(index, CLIPS.size())
    body.stop()
    body.play(CLIPS[current])
    $Caption.text = "%02d / 23    %s\nSinistra e destra: cambia    Spazio: ripeti    F: gira" % [current + 1, CLIPS[current]]

func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_RIGHT:
                play_clip(current + 1)
            KEY_LEFT:
                play_clip(current - 1)
            KEY_SPACE:
                play_clip(current)
            KEY_F:
                body.flip_h = not body.flip_h
