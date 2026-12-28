extends RefCounted
## Modulo del pacchetto Quattro Arene. Adattato: niente fascia in alto, quella in basso parte sotto il
## piano (i pannelli del gioco stanno li'), e "jolt" sposta solo il piano quando l'inquadratura trema.

const DIR = "res://bc_beta/stages/"
const BG = [preload("res://bc_beta/stages/moga.png"),preload("res://bc_beta/stages/forest.png"),preload("res://bc_beta/stages/crystal.png"),preload("res://bc_beta/stages/plains.png")]
const FLOORS = [preload("res://bc_beta/stages/moga_floor.png"),preload("res://bc_beta/stages/forest_floor.png"),preload("res://bc_beta/stages/crystal_floor.png"),preload("res://bc_beta/stages/plains_floor.png")]
var index = 3
var enabled = true
var maps = []
var tracks = []

func _init():
    maps = JSON.parse_string(FileAccess.get_file_as_string(DIR+"stages.json"))
    for item in maps:
        var data = JSON.parse_string(FileAccess.get_file_as_string(DIR+item.id+"_fx.json"))
        var colors = []
        var frames = []
        for color in data.palette:
            colors.append(Color(color))
        for encoded in data.frames:
            frames.append(Marshalls.base64_to_raw(encoded))
        tracks.append({"colors":colors,"frames":frames,"step":int(data.step)})

func paint(canvas, mid, width, z, ground, tick, viewport_width=480, jolt=Vector2.ZERO):
    var w = viewport_width
    var y = ground-170
    var offset = roundi((608-w)*clampf((mid-65.0)/(width-130.0),0.0,1.0))
    canvas.draw_rect(Rect2(0,0,w,270),Color("14111e"))
    canvas.draw_texture(BG[index],Vector2(-offset,y))
    if enabled:
        var fx = tracks[index]
        var frame = floori(float(tick)/fx.step)%fx.frames.size()
        var pixels = fx.frames[frame]
        for k in range(0,pixels.size(),6):
            canvas.draw_rect(Rect2(pixels[k]+pixels[k+1]*256-offset,y+pixels[k+2],pixels[k+3],pixels[k+4]),fx.colors[pixels[k+5]])
    var shade = [0.23,0.12,0.12,0.34][index]
    for j in 15:
        canvas.draw_rect(Rect2(0,y+100+j*4,w,4),Color(0.102,0.075,0.176,shade*(j+1)/15.0))
    var span = maxi(1,roundi(1024*z))
    var dx = roundi(w*0.5+((width-1024)*0.5-mid)*z+jolt.x)
    var x = posmod(dx,span)-span
    while x < w:
        canvas.draw_texture_rect(FLOORS[index],Rect2(x,ground-10+roundi(jolt.y),span,56),false)
        x += span
    for side in 2:
        var edge = roundi(w*0.5+(side*width-mid)*z+jolt.x)
        if edge < 0 or edge > w:
            continue
        var direction = 1 if side == 0 else -1
        canvas.draw_rect(Rect2(0 if side == 0 else edge,y,edge if side == 0 else w-edge,216),Color("1c112b5e"))
        for j in 2:
            for k in range(-4,5):
                canvas.draw_rect(Rect2(edge+direction*(6+j*5-absi(k)),ground+k,2,1),Color("ffec92"))
    canvas.draw_rect(Rect2(0,ground+46,w,270-ground-46),Color("120e20"))
