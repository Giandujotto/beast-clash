extends Control
## Scelta condivisa dell'arena: sinistra e destra cambiano paesaggio, su e giu' la lunghezza.
## Rispondono entrambi i giocatori (attacco = conferma, speciale = indietro).

const VIEW := Rect2(120, 36, 240, 108)
const THUMB := Vector2(100, 50)
## Angolo del fondale mostrato in miniatura, a meta' grandezza.
const DETAILS := {"moga": Vector2(370, 0), "forest": Vector2(140, 0), "crystal": Vector2(392, 0), "plains": Vector2(284, 0)}
const LENGTH_NAMES := {374: "CLASSICA", 640: "LUNGA", 800: "ESTESA"}

var _choice := 0
var _width := 640
var _starting := false


func _ready() -> void:
	_choice = maxi(Backdrop.index_of(GameSession.stage_id), 0)
	_width = GameSession.stage_width


func _unhandled_input(event: InputEvent) -> void:
	if _starting or event.is_echo():
		return
	if event.is_action_pressed(&"ui_cancel") and event is InputEventKey:
		GameSession.go_to(GameSession.CHARACTER_SELECT)
		return
	for player in InputConfig.PLAYERS:
		if event.is_action_pressed(InputConfig.action_name(player, &"special")):
			GameSession.go_to(GameSession.CHARACTER_SELECT)
			return
		if event.is_action_pressed(InputConfig.action_name(player, &"normal")):
			_confirm()
			return
		if GameSession.classic and event.is_action_pressed(InputConfig.action_name(player, &"dodge")):
			GameSession.dodge_enabled = not GameSession.dodge_enabled
			Sfx.play(&"move")
			queue_redraw()
			return
		if event.is_action_pressed(InputConfig.action_name(player, &"left")):
			_move(-1)
		elif event.is_action_pressed(InputConfig.action_name(player, &"right")):
			_move(1)
		elif event.is_action_pressed(InputConfig.action_name(player, &"up")):
			_resize(1)
		elif event.is_action_pressed(InputConfig.action_name(player, &"down")):
			_resize(-1)
	if event is InputEventKey and event.is_action_pressed(&"ui_accept") and not _starting:
		_confirm()


func _move(step: int) -> void:
	_choice = posmod(_choice + step, Backdrop.list().size())
	Sfx.play(&"move")
	queue_redraw()


func _resize(step: int) -> void:
	var widths := GameSession.STAGE_WIDTHS
	_width = widths[posmod(widths.find(_width) + step, widths.size())]
	Sfx.play(&"move")
	queue_redraw()


func _confirm() -> void:
	_starting = true
	GameSession.set_stage(Backdrop.list()[_choice].id, _width)
	Sfx.play(&"select")
	GameSession.go_to(GameSession.BATTLE)


func _draw() -> void:
	var font := get_theme_default_font()
	var text := func(y: float, content: String, size: int, color: Color) -> void:
		draw_string(font, Vector2(0, y) + Vector2.ONE * (size / 10.0), content, HORIZONTAL_ALIGNMENT_CENTER, 480.0, size, Color("0d0817"))
		draw_string(font, Vector2(0, y), content, HORIZONTAL_ALIGNMENT_CENTER, 480.0, size, color)
	text.call(26, "SCEGLI L'ARENA", 20, Color("ffd98a"))
	draw_rect(VIEW.grow(2), Color("ffd98a"))
	_draw_view()
	text.call(166, String(Backdrop.list()[_choice].name).to_upper(), 20, Color.WHITE)
	text.call(179, "< %s - %d PX >" % [LENGTH_NAMES[_width], _width], 10, Color("d8cce6"))
	var count := Backdrop.list().size()
	var left := (480.0 - count * (THUMB.x + 8) + 8) * 0.5
	for i in count:
		var cell := Rect2(Vector2(roundf(left + i * (THUMB.x + 8)), 189), THUMB)
		draw_rect(cell.grow(2 if i == _choice else 1), Color("ffd98a") if i == _choice else Color("26163a"))
		draw_texture_rect_region(Backdrop.module().BG[i], cell, Rect2(DETAILS.get(Backdrop.list()[i].id, Vector2(204, 30)), THUMB * 2.0))
		if i != _choice:
			draw_rect(cell, Color(0.05, 0.03, 0.1, 0.35))
	text.call(254, "SINISTRA/DESTRA: ARENA    SU/GIÙ: LUNGHEZZA", 10, Color("d8cce6"))
	var help := "ATTACCO: CONFERMA    SPECIALE: INDIETRO"
	if GameSession.classic:
		help += "    SCHIVATA: " + ("ATTIVA" if GameSession.dodge_enabled else "SPENTA")
	text.call(266, help, 10, Color("a898b8"))


## Anteprima a meta' grandezza: centro del fondale e piano.
func _draw_view() -> void:
	draw_texture_rect_region(Backdrop.module().BG[_choice], Rect2(VIEW.position, Vector2(240, 80)), Rect2(64, 0, 480, 160))
	draw_texture_rect_region(Backdrop.module().FLOORS[_choice], Rect2(VIEW.position + Vector2(0, 80), Vector2(240, 28)), Rect2(272, 0, 480, 56))
