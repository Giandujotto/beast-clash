extends Control
## Scelta condivisa dell'arena: sinistra e destra cambiano paesaggio, su e giu' la lunghezza.
## Rispondono entrambi i giocatori (attacco = conferma, speciale = indietro).

const VIEW := Rect2(120, 36, 240, 108)
const THUMB := Vector2(100, 50)
## Spazio tra le miniature e larghezza totale della fila: con tante arene si stringono.
const THUMB_GAP := 8.0
const ROW_WIDTH := 464.0
const LENGTH_NAMES := {374: "CLASSICA", 640: "LUNGA", 800: "ESTESA"}

var _stages := StageRegistry.selectable()
var _choice := 0
var _width := 640
var _starting := false


func _ready() -> void:
	_choice = maxi(_stages.find(StageRegistry.find(GameSession.stage_id)), 0)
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
	_choice = posmod(_choice + step, _stages.size())
	Sfx.play(&"move")
	queue_redraw()


func _resize(step: int) -> void:
	var widths := GameSession.STAGE_WIDTHS
	_width = widths[posmod(widths.find(_width) + step, widths.size())]
	Sfx.play(&"move")
	queue_redraw()


func _confirm() -> void:
	_starting = true
	GameSession.set_stage(_stages[_choice].id, _width)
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
	text.call(166, _stages[_choice].display_name.to_upper(), 20, Color.WHITE)
	text.call(179, "< %s - %d PX >" % [LENGTH_NAMES[_width], _width], 10, Color("d8cce6"))
	for i in _stages.size():
		var cell := _thumb(i)
		draw_rect(cell.grow(2 if i == _choice else 1), Color("ffd98a") if i == _choice else Color("26163a"))
		draw_texture_rect_region(_stages[i].backdrop, cell, Rect2(_stages[i].thumbnail, cell.size * 2.0))
		if i != _choice:
			draw_rect(cell, Color(0.05, 0.03, 0.1, 0.35))
	text.call(254, "SINISTRA/DESTRA: ARENA    SU/GIÙ: LUNGHEZZA", 10, Color("d8cce6"))
	var help := "ATTACCO: CONFERMA    SPECIALE: INDIETRO"
	if GameSession.classic:
		help += "    SCHIVATA: " + ("ATTIVA" if GameSession.dodge_enabled else "SPENTA")
	text.call(266, help, 10, Color("a898b8"))


## Riquadro della miniatura, a meta' grandezza.
func _thumb(index: int) -> Rect2:
	var count := _stages.size()
	var width := minf(THUMB.x, floorf((ROW_WIDTH + THUMB_GAP) / count) - THUMB_GAP)
	var left := (480.0 - count * (width + THUMB_GAP) + THUMB_GAP) * 0.5
	return Rect2(roundf(left + index * (width + THUMB_GAP)), 189, width, THUMB.y)


## Anteprima a meta' grandezza: centro del fondale e piano.
func _draw_view() -> void:
	var stage := _stages[_choice]
	draw_texture_rect_region(stage.backdrop, Rect2(VIEW.position, Vector2(240, 80)), stage.preview_backdrop())
	draw_texture_rect_region(stage.floor_texture, Rect2(VIEW.position + Vector2(0, 80), Vector2(240, 28)), stage.preview_floor())
