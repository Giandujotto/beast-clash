extends Node2D
## Mostra le pose di base e le attese di ogni creatura, nelle due taglie. Si apre dall'editor con F6.

const Files := preload("res://tools/lib/creature_files.gd")
const FEET := Vector2(240, 186)
## I piedi stanno in (96, 105) dentro la cella 192x128.
const ORIGIN := Vector2(96, 105)

var _ids := Files.ids()
var _current := 0
var _large := false
var _idle := true

@onready var _body: AnimatedSprite2D = $Body


func _ready() -> void:
	_body.position = FEET
	_body.offset = -ORIGIN
	_refresh()


func _refresh() -> void:
	var id := _ids[_current]
	var path := Files.folder(id) + ("large/" if _large else "art/") + ("idle.tres" if _idle else "base.png")
	_body.sprite_frames = _frames(path) if ResourceLoader.exists(path) else null
	_body.visible = _body.sprite_frames != null
	if _body.visible:
		_body.play(&"idle")
	$Title.text = "%02d / %d   %s   %s %s%s" % [_current + 1, _ids.size(), id, "attesa" if _idle else "posa",
		"grande" if _large else "standard", "" if _body.visible else "   (manca)"]


func _frames(path: String) -> SpriteFrames:
	if path.ends_with(".tres"):
		return load(path)
	var frames := SpriteFrames.new()
	frames.add_animation(&"idle")
	frames.add_frame(&"idle", load(path))
	return frames


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_LEFT: _current = posmod(_current - 1, _ids.size())
		KEY_RIGHT: _current = posmod(_current + 1, _ids.size())
		KEY_G: _large = not _large
		KEY_M: _idle = not _idle
		KEY_F:
			_body.flip_h = not _body.flip_h
			_body.offset.x = ORIGIN.x - 192 if _body.flip_h else -ORIGIN.x
			return
		KEY_SPACE when _body.visible:
			if _body.is_playing():
				_body.pause()
			else:
				_body.play(&"idle")
			return
		KEY_UP, KEY_DOWN when _body.visible:
			_body.pause()
			_body.frame = posmod(_body.frame + (1 if event.keycode == KEY_UP else -1), _body.sprite_frames.get_frame_count(&"idle"))
			return
		_: return
	_refresh()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color("555570"))
	draw_rect(Rect2(0, FEET.y, 480, 84), Color("242438"))
	draw_rect(Rect2(0, FEET.y, 480, 1), Color("ffc779"))
