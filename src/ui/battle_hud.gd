class_name BattleHud
extends CanvasLayer
## Pannelli in alto (vita, schivata, risorse, stati), stato e ricariche in basso, annunci, pausa e risultato.

const SCREEN := Vector2(480, 270)
## Altezza della fascia in alto e inizio di quella in basso.
const TOP := 41
const BOTTOM := Backdrop.FEET_Y + 46
## Estremi interni delle barre, contati dal bordo di ogni giocatore.
const BAR_LEFT := 34
const BAR_WIDTH := 172
const EDGE := 4
const PLATE := Color("120f1c")
const FRAME := Color("ac8750")
const HOLLOW := Color("352136")
const PALE := Color("fff7dd")
const LOW_LIFE := 0.25
const ARROWS := ["B", "→B", "↑B", "↓B", "←B"]
const SPECIALS := ["special_neutral", "special_forward", "special_up", "special_down", "special_back"]
const RESULT_DELAY := 1.3

var _battle: Battle
var _panel: Control
var _icons: Array[Texture2D] = []
var _message: Label
var _menu: PanelContainer
var _finished := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_battle = get_parent() as Battle
	_panel = Control.new()
	_panel.size = SCREEN
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel.draw.connect(_draw_panel)
	add_child(_panel)
	_message = UiKit.label("", 40)
	_message.size = Vector2(SCREEN.x, 60)
	_message.position = Vector2(0, 70)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_message)
	_battle.finished.connect(_on_finished)
	_battle.ready.connect(_add_rage_cut)


## Dopo Battle, che crea regole e lottatori: sopra i pannelli, sotto il menu di pausa.
func _add_rage_cut() -> void:
	if _battle.rules:
		var cut := RageCut.new()
		cut.name = &"RageCut"
		cut.battle = _battle
		add_child(cut)


func _process(_delta: float) -> void:
	_panel.queue_redraw()
	if _finished:
		return
	if _battle.rules:
		_message.text = _round_message()
		return
	match _battle.phase:
		Battle.Phase.COUNTDOWN:
			@warning_ignore("integer_division")
			_message.text = str(3 - mini(_battle.phase_frame / 60, 2))
		Battle.Phase.FIGHTING:
			_message.text = "CLASH!" if _battle.phase_frame < 45 else ""


func _unhandled_input(event: InputEvent) -> void:
	var pause: bool = event.is_action_pressed(&"ui_cancel") and event is InputEventKey
	if event is InputEventJoypadButton and event.pressed:
		pause = (event as InputEventJoypadButton).button_index == JOY_BUTTON_START
	if not pause or _finished:
		return
	get_viewport().set_input_as_handled()
	if _menu:
		_resume()
	else:
		get_tree().paused = true
		_open_menu("PAUSA", true)


func _draw_panel() -> void:
	_panel.draw_rect(Rect2(0, 0, SCREEN.x, TOP), Color("111021ed"))
	_panel.draw_rect(Rect2(0, TOP - 1, SCREEN.x, 1), FRAME)
	_panel.draw_rect(Rect2(0, BOTTOM, SCREEN.x, SCREEN.y - BOTTOM), Color("120e20ec"))
	_panel.draw_rect(Rect2(0, BOTTOM, SCREEN.x, 1), FRAME)
	for player in InputConfig.PLAYERS:
		var fighter := _battle.fighters[player]
		_draw_tag(fighter)
		_draw_offscreen_marker(_panel, fighter, GameSession.PLAYER_COLORS[player])
		_draw_side(player, fighter)
		_draw_bottom(player, fighter)
	_draw_score()
	if GameSession.training:
		_panel.draw_string(_panel.get_theme_default_font(), Vector2(180, BOTTOM + 13), "ESC: OPZIONI BOT", HORIZONTAL_ALIGNMENT_CENTER, 120, 10, Color("a898b8"))


## Rettangolo misurato dal bordo del giocatore: a destra e' lo stesso disegno, specchiato.
func _bar(player: int, x: float, y: float, w: float, h: float, color: Color) -> void:
	_panel.draw_rect(Rect2(EDGE + x if player == 0 else SCREEN.x - EDGE - x - w, y, w, h), color)


## Striscia con le estremita' a punta.
func _plate(player: int, x: float, y: float, w: float, h: int, color: Color) -> void:
	@warning_ignore("integer_division")
	var middle := h / 2
	for row in h:
		var inset := absi(middle - row)
		_bar(player, x + inset, y + row, w - 2 * inset, 1, color)


func _meter(player: int, y: float, w: float, h: int, ratio: float, color: Color, light: Color, left := BAR_LEFT) -> void:
	_plate(player, left, y, w, h, PLATE)
	_plate(player, left + 1, y + 1, w - 2, h - 2, FRAME)
	_plate(player, left + 2, y + 2, w - 4, h - 4, HOLLOW)
	@warning_ignore("integer_division")
	var middle := (h - 4) / 2
	for row in h - 4:
		var inset := absi(middle - row)
		var width := roundf((w - 4) * ratio) - 2 * inset
		if width > 0:
			_bar(player, left + 2 + inset, y + 2 + row, width, 1, light if row == 0 else color)


## Scritta a partire da x (contata dal bordo del giocatore), oppure che finisce in x se "back".
func _write(player: int, x: float, y: float, text: String, color: Color, back := false) -> void:
	var font := _panel.get_theme_default_font()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var at := x - width if back else x
	if player == 1:
		at = SCREEN.x - EDGE - at - width
	else:
		at += EDGE
	_panel.draw_string(font, Vector2(roundf(at) + 1, y + 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, PLATE)
	_panel.draw_string(font, Vector2(roundf(at), y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)


func _draw_side(player: int, fighter: Fighter) -> void:
	var color := GameSession.PLAYER_COLORS[player]
	_draw_portrait(player, color)
	_write(player, 39, 12, "%s %s" % [GameSession.player_tag(player), fighter.data.title()], color)
	if _battle.rules:
		var ratio := fighter.hit_points() / fighter.stats.max_hp
		var low := ratio <= LOW_LIFE
		_meter(player, 14, BAR_WIDTH, 11, ratio, Color("ed7645") if low else Color("58bb70"), Color("ffc078") if low else Color("c4f886"))
		# Meta' vita: sotto questa tacca scatta la Rage.
		@warning_ignore("integer_division")
		_bar(player, BAR_LEFT + BAR_WIDTH / 2, 16, 1, 7, Color("24152b9f"))
		# I decimali restano interni: il testo arrotonda in alto.
		_write(player, BAR_LEFT + BAR_WIDTH - 2, 12, "%d PV" % ceili(fighter.hit_points()), PALE, true)
		# Tenuta della guardia, poi ricarica della schivata.
		var guard := clampf(fighter.guard_left / _battle.rules.guard_stamina, 0.0, 1.0)
		var weak := guard <= 0.4
		var half := (BAR_WIDTH - 4) / 2.0
		_meter(player, 25, half if GameSession.dodge_enabled else half * 2.0, 7, guard,
			Color("e2623c") if weak else Color("4fa8dc"), Color("ffab84") if weak else Color("a8e6ff"))
		if GameSession.dodge_enabled:
			var ready := 1.0 - float(fighter.dodge_cooldown) / _battle.rules.dodge_cooldown
			_meter(player, 25, half, 7, ready, Color("ebb446"), Color("ffe47b"), BAR_LEFT + int(half))
	else:
		_write(player, BAR_LEFT + BAR_WIDTH - 2, 12, "%d%%" % int(fighter.percent), PALE, true)
		for life in fighter.lives:
			_plate(player, 39 + (life % 10) * 12, 17 + int(life / 10.0) * 8, 9, 7, color)
	_draw_states(player, fighter, _draw_gems(player, fighter))


## Cornice ottagonale con l'icona rivolta verso il centro.
func _draw_portrait(player: int, color: Color) -> void:
	for row in 37:
		var inset := maxi(0, absi(row - 18) - 10)
		_bar(player, inset - 2, 2 + row, 37 - 2 * inset, 1, PLATE)
		if row > 1 and row < 35:
			_bar(player, inset, 2 + row, 33 - 2 * inset, 1, Color("d9b677") if row < 17 else Color("957344"))
		if row > 2 and row < 34:
			_bar(player, inset + 1, 2 + row, 31 - 2 * inset, 1, Color("242239"))
	_panel.draw_texture_rect(_icon(player), Rect2(EDGE + 2 if player == 0 else SCREEN.x - EDGE - 30, 6, 28 if player == 0 else -28, 28), false)
	_bar(player, 7, 38, 19, 2, color)


## Icona della selezione; chi non ne ha una usa il proprio ritratto.
func _icon(player: int) -> Texture2D:
	if _icons.is_empty():
		for fighter in _battle.fighters:
			_icons.append(fighter.data.get_icon())
	return _icons[player]


## Risorse della creatura sotto le barre. Restituisce dove finiscono.
func _draw_gems(player: int, fighter: Fighter) -> int:
	var icons := fighter.ability.icons()
	if icons.y <= 0:
		return 39
	var tone := fighter.data.theme_color.lightened(0.25)
	for i in icons.y:
		var x := 39 + i * 15
		_plate(player, x, 33, 14, 11, PLATE)
		_plate(player, x + 1, 34, 12, 9, Color("bc935f"))
		_plate(player, x + 2, 35, 10, 7, tone if i < icons.x else Color("223046"))
		# Piene o vuote si distinguono anche dal segno al centro, non solo dal colore.
		if i < icons.x:
			_bar(player, x + 6, 36, 2, 5, Color.WHITE)
		elif i == icons.x and fighter.ability.icon_progress() > 0.0:
			_bar(player, x + 3, 38, ceilf(8 * fighter.ability.icon_progress()), 2, Color("cbf9ff"))
	var end := 39 + icons.y * 15
	var left := clampf(fighter.ability.timer_ratio(), 0.0, 1.0)
	if left > 0.0:
		_bar(player, 40, 45, end - 42, 3, Color("251d29"))
		_bar(player, 40, 45, ceilf((end - 42) * left), 2, tone)
	return end + 2


## RAGE, FURIA e VELENO accanto alle risorse.
func _draw_states(player: int, fighter: Fighter, x: float) -> void:
	var font := _panel.get_theme_default_font()
	var states: Array[Array] = []
	if fighter.rage_left > 0:
		states.append(["RAGE %.1f" % (fighter.rage_left / 60.0), Color("ffb17a")])
	if fighter.ability.status() != "":
		states.append([fighter.ability.status(), Color("ff8a6a")])
	if fighter.poison_left > 0:
		states.append(["VELENO %d" % ceili(fighter.poison_left / 60.0), Color("e1acff")])
	for i in states.size():
		var width := font.get_string_size(states[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 6
		_bar(player, x, 34, width, 12, Color("170f23e6"))
		_write(player, x + 3, 43, states[i][0], states[i][1])
		if i == 0 and fighter.rage_left > 0:
			var total := _battle.rules.rage_ticks if _battle.rules else Fighter.RAGE_FRAMES
			_bar(player, x, 46, ceilf(width * fighter.rage_left / total), 2, Color("ff9348"))
		x += width + 3


func _draw_score() -> void:
	if _battle.rules == null:
		return
	var font := _panel.get_theme_default_font()
	_panel.draw_rect(Rect2(214, 2, 52, 38), Color("171421"))
	for y: int in [2, 39]:
		_panel.draw_rect(Rect2(216, y, 48, 1), Color("edc48b"))
	_panel.draw_string(font, Vector2(214, 22), "%d-%d" % _battle.rounds_won, HORIZONTAL_ALIGNMENT_CENTER, 52, 20, PALE)
	_panel.draw_string(font, Vector2(214, 35), "ROUND %d" % _battle.round_number, HORIZONTAL_ALIGNMENT_CENTER, 52, 10, PALE)


## Mossa o stato in corso, poi le cinque speciali: spente con i secondi mancanti finche' ricaricano.
func _draw_bottom(player: int, fighter: Fighter) -> void:
	var label := fighter.ability.summary()
	if label == "" and fighter.state == Fighter.State.ATTACK:
		label = fighter.runner.attack.display_name.to_upper()
	_write(player, 6, BOTTOM + 13, label, GameSession.PLAYER_COLORS[player])
	var cooldowns := fighter.runner.cooldowns()
	for i in SPECIALS.size():
		# Stesso ordine, da sinistra a destra, per entrambi.
		var x := 6 + (i if player == 0 else SPECIALS.size() - 1 - i) * 41
		var left: int = cooldowns.get(fighter.data.get(SPECIALS[i]), 0)
		var text: String = ARROWS[i] if left <= 0 else "%s %.1f" % [ARROWS[i], ceilf(left / 6.0) / 10.0]
		_write(player, x, BOTTOM + 27, text, Color("ffd98a") if left <= 0 else Color("7d7690"))


## P1 e P2 sopra la testa: servono soprattutto con due creature uguali.
func _draw_tag(fighter: Fighter) -> void:
	if not fighter.is_alive() or not fighter.visible:
		return
	var head := get_viewport().canvas_transform * (fighter.position - Vector2(0, fighter.stats.hurtbox_size.y + 34.0))
	var tag := GameSession.player_tag(fighter.player)
	var box := Rect2((head - Vector2(3 + 3 * tag.length(), 6)).round(), Vector2(6 + 6 * tag.length(), 12))
	if box.position.y < TOP + 8:
		return
	_panel.draw_rect(box, Color("120f1cd8"))
	_panel.draw_string(_panel.get_theme_default_font(), box.position + Vector2(0, 9), tag,
		HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 10, GameSession.PLAYER_COLORS[fighter.player])


func _round_message() -> String:
	match _battle.phase:
		Battle.Phase.COUNTDOWN:
			return "ROUND %d" % _battle.round_number
		Battle.Phase.FIGHTING:
			return "CLASH!" if _battle.phase_frame < 45 else ""
		Battle.Phase.ROUND_OVER:
			return "DOPPIO K.O.!" if _battle.round_winner < 0 else "K.O.!"
	return _message.text


## Freccia sul bordo quando la creatura e' viva ma fuori dallo schermo.
func _draw_offscreen_marker(panel: Control, fighter: Fighter, color: Color) -> void:
	# Dal mondo allo schermo: la telecamera puo' spostarsi e allargare.
	var center := get_viewport().canvas_transform * fighter.center()
	if not fighter.is_alive() or Rect2(Vector2.ZERO, SCREEN).grow(6).has_point(center):
		return
	var at := center.clamp(Vector2(12, TOP + 20), Vector2(SCREEN.x - 12, BOTTOM - 12))
	var out := (center - at).normalized()
	var side := out.orthogonal() * 6.0
	panel.draw_colored_polygon(PackedVector2Array([at + out * 9.0, at + side, at - side]), color)


func _on_finished(winner: int) -> void:
	_finished = true
	_message.text = "K.O.!"
	await get_tree().create_timer(RESULT_DELAY).timeout
	_message.text = ""
	Sfx.play(&"fight", 0.0)
	if winner < 0:
		_open_menu("PAREGGIO!", false)
	else:
		_open_menu("VINCE %s - %s" % [GameSession.player_tag(winner), _battle.fighters[winner].data.title()], false,
			GameSession.PLAYER_COLORS[winner])


func _open_menu(title: String, paused: bool, color := Color.WHITE) -> void:
	_menu = PanelContainer.new()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	_menu.add_child(box)
	var heading := UiKit.label(title, 20)
	heading.modulate = color
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(heading)
	var buttons: Array[Button] = []
	if paused:
		buttons.append(UiKit.button("RIPRENDI", _resume))
	if GameSession.training:
		buttons.append_array(_training_buttons())
	buttons.append(UiKit.button("RIVINCITA", GameSession.go_to.bind(GameSession.BATTLE)))
	buttons.append(UiKit.button("CAMBIA CREATURE", GameSession.go_to.bind(GameSession.CHARACTER_SELECT)))
	buttons.append(UiKit.button("CAMBIA ARENA", GameSession.go_to.bind(GameSession.STAGE_SELECT)))
	buttons.append(UiKit.button("MENU PRINCIPALE", GameSession.go_to.bind(GameSession.MAIN_MENU)))
	for button in buttons:
		box.add_child(button)
	add_child(_menu)
	_menu.reset_size()
	_menu.position = ((SCREEN - _menu.size) * Vector2(0.5, 0.35 if paused and not GameSession.training else 0.06)).round()
	buttons[0].grab_focus()


## Valgono subito, anche a partita in corso, e restano fino alla chiusura del gioco.
func _training_buttons() -> Array[Button]:
	return [
		_cycle(func() -> String: return "BOT: " + BotInput.MODE_NAMES[GameSession.bot_mode],
			func() -> void: GameSession.bot_mode = (GameSession.bot_mode + 1) % BotInput.MODE_NAMES.size() as BotInput.Mode),
		_cycle(func() -> String: return "LIVELLO: " + BotInput.LEVEL_NAMES[GameSession.bot_level],
			func() -> void: GameSession.bot_level = (GameSession.bot_level + 1) % BotInput.LEVEL_NAMES.size() as BotInput.Level),
		_cycle(func() -> String: return "VITA INFINITA: " + ("SÌ" if GameSession.endless_life else "NO"),
			func() -> void: GameSession.endless_life = not GameSession.endless_life),
	]


## Pulsante che cambia valore a ogni pressione.
func _cycle(caption: Callable, change: Callable) -> Button:
	var button := UiKit.button(caption.call(), change)
	button.pressed.connect(func() -> void: button.text = caption.call())
	return button


func _resume() -> void:
	_menu.queue_free()
	_menu = null
	get_tree().paused = false
	# Il tasto che ha chiuso il menu non deve diventare un attacco.
	for fighter in _battle.fighters:
		fighter.input.clear_buffer()
