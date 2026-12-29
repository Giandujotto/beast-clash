extends Control
## Bestiario e selezione simultanea. Ogni giocatore sfoglia con sinistra e destra e cambia pagina con
## su e giu'; attacco conferma, speciale annulla. Quando entrambi hanno confermato si passa all'arena.
## In allenamento il primo giocatore sceglie per se' e poi, con gli stessi comandi, per il bot.

enum Page { PROFILE, STATS, MOVES }

const START_DELAY := 0.6
const PAGES := ["SCHEDA", "STATISTICHE", "MOSSE"]
## Nome, unita' e valore a barra piena.
const STATS := [["Vita", "PV", 170.0, "83de97"], ["Corsa", "px/s", 200.0, "79edff"], ["Peso", "", 150.0, "ffcf79"],
	["Altezza salto", "px", 52.0, "b7a3ff"], ["Controllo aereo", "%", 100.0, "74c5fe"], ["Colpo caricato", "PV", 20.0, "ff987c"]]
const MOVES := ["normal_neutral", "normal_forward", "normal_up", "normal_down", "normal_back",
	"special_neutral", "special_forward", "special_up", "special_down", "special_back"]
const ARROWS := ["", "→", "↑", "↓", "←"]

const ROW := Vector2(8, 24)
const TILE := 32.0
const PITCH := 36.0
## Larghezza della fila: oltre 13 creature le tessere si avvicinano e poi si stringono ai lati.
const ROW_WIDTH := 468.0
const PANEL := Rect2(8, 66, 228, 184)
const PANEL_GAP := 236.0
const SCENE_HEIGHT := 62.0
const TAB_HEIGHT := 14.0
const GOLD := Color("ffcf79")
const WHITE := Color("fff3d9")
const DIM := Color("b0b3cc")
const CYAN := Color("79edff")
const RED := Color("ff987c")
const LINE := Color("393754")
const DARK := Color("131327")
const FILL := Color("1c1c32")

var _creatures := CreatureRegistry.selectable()
var _cursor: Array[int] = [0, 1]
var _page: Array[Page] = [Page.PROFILE, Page.PROFILE]
var _locked: Array[bool] = [false, false]
var _sprites: Array[AnimatedSprite2D] = []
var _starting := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for player in InputConfig.PLAYERS:
		var chosen := _creatures.find(GameSession.creatures[player])
		_cursor[player] = chosen if chosen >= 0 else player
		# Il disegno resta dentro la finestra del paesaggio.
		var window := Control.new()
		window.position = _panel(player).position + Vector2.ONE
		window.size = Vector2(PANEL.size.x - 2, SCENE_HEIGHT)
		window.clip_contents = true
		window.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(window)
		var sprite := AnimatedSprite2D.new()
		sprite.centered = false
		window.add_child(sprite)
		_sprites.append(sprite)
		_show_creature(player)


func _unhandled_input(event: InputEvent) -> void:
	if _starting or event.is_echo():
		return
	if event.is_action_pressed(&"ui_cancel") and event is InputEventKey:
		GameSession.go_to(GameSession.MAIN_MENU)
		return
	for pad in InputConfig.PLAYERS:
		if GameSession.training and pad == 1:
			break
		# Riquadro comandato: in allenamento, dopo la propria conferma, quello del bot.
		var player: int = 1 if GameSession.training and _locked[0] else pad
		if event.is_action_pressed(InputConfig.action_name(pad, &"special")):
			if GameSession.training and player == 1:
				_locked[0] = false
				Sfx.play(&"move")
			elif _locked[player]:
				_locked[player] = false
				Sfx.play(&"move")
			elif not _locked.has(true):
				GameSession.go_to(GameSession.MAIN_MENU)
				return
		elif event.is_action_pressed(InputConfig.action_name(pad, &"up")):
			_turn_page(player, -1)
		elif event.is_action_pressed(InputConfig.action_name(pad, &"down")):
			_turn_page(player, 1)
		elif not _locked[player]:
			if event.is_action_pressed(InputConfig.action_name(pad, &"left")):
				_move_cursor(player, -1)
			elif event.is_action_pressed(InputConfig.action_name(pad, &"right")):
				_move_cursor(player, 1)
			elif event.is_action_pressed(InputConfig.action_name(pad, &"normal")):
				_locked[player] = true
				Sfx.play(&"select")
	queue_redraw()
	if not _locked.has(false):
		_start()


func _move_cursor(player: int, by: int) -> void:
	_cursor[player] = posmod(_cursor[player] + by, _creatures.size())
	Sfx.play(&"move")
	_show_creature(player)


## Si puo' leggere anche dopo la conferma.
func _turn_page(player: int, by: int) -> void:
	_page[player] = posmod(_page[player] + by, PAGES.size()) as Page
	Sfx.play(&"move")


func _show_creature(player: int) -> void:
	var creature := _creatures[_cursor[player]]
	var sprite := _sprites[player]
	sprite.sprite_frames = creature.shown_frames()
	sprite.play(&"idle")
	sprite.position = Vector2(51, SCENE_HEIGHT - 6)
	sprite.offset = -creature.origin_for(&"idle")


func _start() -> void:
	_starting = true
	for player in InputConfig.PLAYERS:
		GameSession.creatures[player] = _creatures[_cursor[player]]
	await get_tree().create_timer(START_DELAY).timeout
	GameSession.go_to(GameSession.STAGE_SELECT)


## I sei valori della pagina statistiche, presi dai dati con cui si combatte.
static func stat_values(creature: CreatureData) -> Array[float]:
	var stats := creature.stats
	var rise := 0.0
	var speed := stats.jump_force - stats.gravity / 60.0
	while speed > 0.0:
		rise += speed / 60.0
		speed -= stats.gravity / 60.0
	return [stats.max_hp, stats.run_speed, stats.weight, roundf(rise), roundf(stats.air_control * 100.0),
		creature.normal_forward.damage * GameSession.CLASSIC_RULES.charge_multiplier]


static func number(value: float) -> String:
	return String.num(value, 1).trim_suffix(".0").replace(".", ",")


func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color("101020"))
	for i in 60:
		draw_rect(Rect2(i * 283 % 480, i * i % 62, 1, 1), Color("43415b"))
	_text(Vector2(8, 17), "BESTIARIO", GOLD, 20)
	_text(Vector2(472, 14), "SCEGLI IL BOT" if GameSession.training and _locked[0] else "SCEGLI LA TUA BESTIA", DIM, 10, true)
	for i in _creatures.size():
		var tile := _tile(i)
		draw_rect(tile, LINE)
		draw_rect(tile.grow(-1), Color("2b2b47"))
		_draw_icon(_creatures[i].get_icon(), tile.grow(-2))
	# Le cornici per ultime; sulla stessa tessera si vedono entrambi i colori.
	var shared := _cursor[0] == _cursor[1]
	for player in InputConfig.PLAYERS:
		var color := GameSession.PLAYER_COLORS[player]
		var tile := _tile(_cursor[player])
		draw_rect(tile.grow(1.0 if player == 0 and shared else -1.0 if shared else 0.0), color, false, 2.0)
		var width := 2.0 + 6.0 * GameSession.player_tag(player).length()
		var badge := Rect2(tile.position + Vector2(0.0 if player == 0 else tile.size.x - width, TILE - 2), Vector2(width, 9))
		draw_rect(badge, color)
		_text(badge.position + Vector2(1, 8), GameSession.player_tag(player), DARK, 10, false, false)
		_draw_panel(player)
	_text(Vector2(240, 264), "← → SFOGLIA    ↑ ↓ PAGINA    ATTACCO CONFERMA    SPECIALE ANNULLA    ESC MENU", DIM, 10, false, true, 0.5)


## Se la tessera e' stretta mostra il centro dell'icona, senza rimpicciolirla.
func _draw_icon(icon: Texture2D, box: Rect2) -> void:
	var shown := Vector2(icon.get_width() * box.size.x / (TILE - 4.0), icon.get_height())
	draw_texture_rect_region(icon, box, Rect2(Vector2((icon.get_width() - shown.x) * 0.5, 0), shown))


func _draw_panel(player: int) -> void:
	var creature := _creatures[_cursor[player]]
	var color := GameSession.PLAYER_COLORS[player]
	var box := _panel(player)
	draw_rect(box, color if _locked[player] else LINE)
	draw_rect(box.grow(-1), FILL)
	var scene := Rect2(box.position + Vector2.ONE, Vector2(box.size.x - 2, SCENE_HEIGHT))
	var picture := _scenery(creature)
	draw_texture_rect_region(picture, scene, Rect2(Vector2(120, picture.get_height() - 24 - SCENE_HEIGHT * 1.5), scene.size * 1.5))
	for i in 12:
		draw_rect(Rect2(scene.position + Vector2(scene.size.x * i / 12.0, 0), Vector2(scene.size.x / 12.0, SCENE_HEIGHT)), Color(0.08, 0.08, 0.16, minf(0.25 + i * 0.12, 0.94)))
	var at := scene.position + Vector2(118, 13)
	_text(at, "PRONTO!" if _locked[player] else "BOT" if GameSession.training and player == 1 else "GIOCATORE %d" % (player + 1), color)
	var large := _width(creature.title(), 20) <= 106.0
	_text(at + Vector2(0, 21 if large else 17), creature.title(), WHITE, 20 if large else 10)
	var y := 34
	for line in _wrap(creature.role, 106.0):
		_text(at + Vector2(0, y), line, DIM)
		y += 11
	var top := scene.end.y
	for i in PAGES.size():
		var tab := Rect2(scene.position.x + i * scene.size.x / 3.0, top, scene.size.x / 3.0, TAB_HEIGHT)
		var on := _page[player] == i
		draw_rect(tab, Color("30304a") if on else DARK)
		if on:
			draw_rect(Rect2(tab.position + Vector2(0, TAB_HEIGHT - 1), Vector2(tab.size.x, 1)), GOLD)
		_text(tab.position + Vector2(tab.size.x * 0.5, 10), PAGES[i], GOLD if on else DIM, 10, false, true, 0.5)
	var body := Rect2(box.position.x + 8, top + TAB_HEIGHT, box.size.x - 16, box.end.y - top - TAB_HEIGHT)
	match _page[player]:
		Page.PROFILE:
			_draw_profile(body, creature)
		Page.STATS:
			_draw_stats(body, creature)
		Page.MOVES:
			_draw_moves(body, creature)


## Paesaggio dietro alla creatura: la sua arena, oppure la prima della scelta.
func _scenery(creature: CreatureData) -> Texture2D:
	var home := StageRegistry.find(creature.home_stage)
	return (home if home else StageRegistry.selectable()[0]).backdrop


func _draw_profile(body: Rect2, creature: CreatureData) -> void:
	var y := body.position.y + 12
	for part: Array in [["PASSIVA", creature.passive_name, creature.passive_text, CYAN], ["RAGE", "SOTTO IL 50% / 6 S", creature.rage_text, RED]]:
		_text(Vector2(body.position.x, y), part[0], part[3])
		_text(Vector2(body.end.x, y), part[1], WHITE if part[3] == CYAN else DIM, 10, true)
		y += 12
		for line in _wrap(part[2], body.size.x):
			_text(Vector2(body.position.x, y), line, WHITE)
			y += 10
		y += 4


func _draw_stats(body: Rect2, creature: CreatureData) -> void:
	var values := stat_values(creature)
	for i in STATS.size():
		var y := body.position.y + 15 + i * 16
		var color := Color(STATS[i][3])
		_text(Vector2(body.position.x, y), STATS[i][0], WHITE)
		var bar := Rect2(body.position.x + 93, y - 7, 60, 6)
		draw_rect(bar, Color("0c0e1d"))
		draw_rect(Rect2(bar.position, Vector2(roundf(bar.size.x * minf(values[i] / STATS[i][2], 1.0)), bar.size.y)), color)
		for notch in range(1, 10):
			draw_rect(Rect2(bar.position + Vector2(notch * 6, 0), Vector2(1, bar.size.y)), FILL)
		_text(Vector2(body.end.x, y), ("%s %s" % [number(values[i]), STATS[i][1]]).strip_edges(), color, 10, true)


func _draw_moves(body: Rect2, creature: CreatureData) -> void:
	for i in MOVES.size():
		var attack: AttackData = creature.get(MOVES[i])
		var y := body.position.y + 11 + i * 10 + (3 if i >= 5 else 0)
		_text(Vector2(body.position.x, y), ARROWS[i % 5] + ("A" if i < 5 else "B"), CYAN if i < 5 else GOLD)
		_text(Vector2(body.position.x + 24, y), attack.display_name, WHITE)
		_text(Vector2(body.end.x, y), "%s PV" % number(attack.damage) if attack.damage > 0.0 else "-", DIM, 10, true)


func _width(content: String, size: int) -> float:
	return get_theme_default_font().get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


func _text(at: Vector2, content: String, color: Color, size := 10, back := false, shadow := true, center := 0.0) -> void:
	var font := get_theme_default_font()
	at.x = roundf(at.x - _width(content, size) * (1.0 if back else center))
	if shadow:
		@warning_ignore("integer_division")
		draw_string(font, at + Vector2.ONE * (size / 10), content, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("0d0817"))
	draw_string(font, at, content, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _wrap(content: String, width: float) -> Array[String]:
	var lines: Array[String] = []
	var line := ""
	for word in content.split(" ", false):
		var longer := word if line == "" else line + " " + word
		if line != "" and _width(longer, 10) > width:
			lines.append(line)
			longer = word
		line = longer
	if line != "":
		lines.append(line)
	return lines


func _panel(player: int) -> Rect2:
	return Rect2(PANEL.position + Vector2(PANEL_GAP * player, 0), PANEL.size)


func _tile(index: int) -> Rect2:
	var pitch := minf(PITCH, floorf(ROW_WIDTH / _creatures.size()))
	return Rect2(ROW + Vector2(pitch * index, 0), Vector2(minf(TILE, pitch - 1.0), TILE))
