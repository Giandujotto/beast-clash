extends Node2D

const BASE := "res://modelli_base/"
const IDS := [
    "ember_wing", "dune_titan", "storm_fang", "abyss_leviathan",
    "savage_rex", "blast_fist", "shadow_razor", "inferno_blade",
    "thunder_ape", "bubble_spirit", "spike_tyrant", "plague_eclipse",
    "gale_crown", "solar_ram"
]
var current := 0
var large := false
@onready var model: Sprite2D = $Model
@onready var title: Label = $Title

func _ready() -> void:
    get_viewport().size_changed.connect(refresh)
    refresh()

func refresh() -> void:
    var variant_name := "grande" if large else "standard"
    var path := "%s%s/%s.png" % [BASE, variant_name, IDS[current]]
    model.texture = load(path) as Texture2D
    model.position = (get_viewport_rect().size * Vector2(0.5, 0.72)).round()
    title.text = "%02d / 14   %s   ·   %s\n← →   Cambia      F   Gira      G   Dimensione" % [current + 1, str(IDS[current]).capitalize(), variant_name]
    queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_RIGHT: current = posmod(current + 1, IDS.size())
            KEY_LEFT: current = posmod(current - 1, IDS.size())
            KEY_F: model.flip_h = not model.flip_h
            KEY_G: large = not large
            _: return
        refresh()
        get_viewport().set_input_as_handled()

func _draw() -> void:
    var size := get_viewport_rect().size
    var y := roundf(size.y * 0.72)
    draw_rect(Rect2(Vector2.ZERO, size), Color("453659"))
    draw_rect(Rect2(0, y, size.x, size.y - y), Color("211831"))
    draw_rect(Rect2(0, y, size.x, 1), Color("e6cd79"))
