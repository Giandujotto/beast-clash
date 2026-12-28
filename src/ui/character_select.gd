extends Control
## Selezione simultanea: ogni giocatore usa i propri comandi (attacco = conferma, speciale = annulla).

const START_DELAY := 0.6
const BARS := {"VELOCITÀ": [130.0, 210.0], "PESO": [70.0, 155.0], "SALTO": [28.0, 72.0]}
const Portraits := preload("res://bc_portraits/Portraits.gd")
## Angolo della griglia: tessere da 32 pixel, icone da 28 con 2 di margine.
const GRID := Vector2(160, 61)
const PITCH := 32.0

## Lottatori della griglia nell'ordine di Portraits.ORDER, separato da quello del registro.
var _creatures: Array[CreatureData] = []
var _icons: Array[AtlasTexture] = []
var _cursor: Array[int] = [0, 1]
var _locked: Array[bool] = [false, false]
var _sprites: Array[AnimatedSprite2D] = []
var _starting := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for id: String in Portraits.ORDER:
		var creature := CreatureRegistry.find(StringName(Portraits.canonical_id(id)))
		if creature == null:
			push_error("Selezione: manca il lottatore " + id)
		_creatures.append(creature)
		_icons.append(Portraits.portrait(id))
	for player in InputConfig.PLAYERS:
		var chosen := _creatures.find(GameSession.creatures[player])
		_cursor[player] = chosen if chosen >= 0 else player
		var sprite := AnimatedSprite2D.new()
		sprite.centered = false
		sprite.flip_h = player == 1
		add_child(sprite)
		_sprites.append(sprite)
		_show_creature(player)


func _unhandled_input(event: InputEvent) -> void:
	if _starting or event.is_echo():
		return
	if event.is_action_pressed(&"ui_cancel") and event is InputEventKey:
		GameSession.go_to(GameSession.MAIN_MENU)
		return
	for player in InputConfig.PLAYERS:
		if event.is_action_pressed(InputConfig.action_name(player, &"special")):
			if _locked[player]:
				_locked[player] = false
				Sfx.play(&"move")
			elif not _locked.has(true):
				GameSession.go_to(GameSession.MAIN_MENU)
				return
		elif not _locked[player]:
			if event.is_action_pressed(InputConfig.action_name(player, &"left")):
				_move_cursor(player, Vector2i.LEFT)
			elif event.is_action_pressed(InputConfig.action_name(player, &"right")):
				_move_cursor(player, Vector2i.RIGHT)
			elif event.is_action_pressed(InputConfig.action_name(player, &"up")):
				_move_cursor(player, Vector2i.UP)
			elif event.is_action_pressed(InputConfig.action_name(player, &"down")):
				_move_cursor(player, Vector2i.DOWN)
			elif event.is_action_pressed(InputConfig.action_name(player, &"normal")):
				_locked[player] = true
				Sfx.play(&"select")
	queue_redraw()
	if not _locked.has(false):
		_start()


func _move_cursor(player: int, direction: Vector2i) -> void:
	_cursor[player] = Portraits.step(_cursor[player], direction)
	Sfx.play(&"move")
	_show_creature(player)


## Altezza del salto da terra in pixel, piu' indicativa della sola spinta.
static func _bar_value(stats: CreatureStats, title: String) -> float:
	match title:
		"VELOCITÀ":
			return stats.run_speed
		"PESO":
			return stats.weight
	return stats.jump_force * stats.jump_force / (2.0 * stats.gravity)


func _show_creature(player: int) -> void:
	var creature := _creatures[_cursor[player]]
	var sprite := _sprites[player]
	sprite.sprite_frames = creature.shown_frames()
	sprite.play(&"idle")
	var width := sprite.sprite_frames.get_frame_texture(&"idle", 0).get_width()
	var origin := creature.origin_for(&"idle")
	sprite.position = Vector2(80 if player == 0 else 400, 156)
	sprite.offset = Vector2(origin.x - width if sprite.flip_h else -origin.x, -origin.y)


func _start() -> void:
	_starting = true
	for player in InputConfig.PLAYERS:
		GameSession.creatures[player] = _creatures[_cursor[player]]
	await get_tree().create_timer(START_DELAY).timeout
	GameSession.go_to(GameSession.STAGE_SELECT)


func _draw() -> void:
	var font := get_theme_default_font()
	var text := func(at: Vector2, content: String, size: int, color: Color, width := 480.0) -> void:
		draw_string(font, at + Vector2.ONE * (size / 10.0), content, HORIZONTAL_ALIGNMENT_CENTER, width, size, Color("0d0817"))
		draw_string(font, at, content, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)
	text.call(Vector2(0, 26), "SCEGLI LA TUA BESTIA", 20, Color("ffd98a"))
	for player in InputConfig.PLAYERS:
		var color := GameSession.PLAYER_COLORS[player]
		var left := 10.0 if player == 0 else 330.0
		var creature := _creatures[_cursor[player]]
		draw_rect(Rect2(left, 40, 140, 196), Color(0.07, 0.05, 0.12, 0.8))
		draw_rect(Rect2(left, 40, 140, 2), color)
		draw_rect(Rect2(left + 14, 156, 112, 2), Color(1, 1, 1, 0.15))
		text.call(Vector2(left, 56), "PRONTO!" if _locked[player] else "GIOCATORE %d" % (player + 1), 10, color, 140.0)
		var name_size := 20 if font.get_string_size(creature.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x <= 138.0 else 10
		text.call(Vector2(left, 180), creature.display_name, name_size, creature.theme_color, 140.0)
		text.call(Vector2(left, 194), creature.tagline, 10, Color("d8cce6"), 140.0)
		var row := 0
		for title: String in BARS:
			var spec: Array = BARS[title]
			var amount := clampf(inverse_lerp(spec[0], spec[1], _bar_value(creature.stats, title)), 0.05, 1.0)
			var y := 202 + row * 11
			draw_string(font, Vector2(left + 10, y + 8), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("a898b8"))
			draw_rect(Rect2(left + 66, y + 2, 64, 5), Color("2c1f3b"))
			draw_rect(Rect2(left + 66, y + 2, roundf(64 * amount), 5), creature.theme_color)
			row += 1
	for i in _icons.size():
		var tile := _tile(i)
		draw_rect(tile.grow(-1), Color("26163a"))
		draw_texture_rect(_icons[i], tile.grow(-2), false)
	# Le cornici per ultime, sopra tutte le tessere; sulla stessa cella si vedono entrambi i colori.
	var shared := _cursor[0] == _cursor[1]
	for player in InputConfig.PLAYERS:
		draw_rect(_tile(_cursor[player]).grow(2.0 if player == 0 and shared else 0.0), GameSession.PLAYER_COLORS[player], false, 2.0)
	text.call(Vector2(0, 252), "ATTACCO: CONFERMA    SPECIALE: ANNULLA    ESC: MENU", 10, Color("d8cce6"))


func _tile(index: int) -> Rect2:
	return Rect2(GRID + Vector2(Portraits.CELLS[index]) * PITCH, Vector2.ONE * PITCH)
