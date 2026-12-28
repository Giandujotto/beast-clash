class_name BattleHud
extends CanvasLayer
## Percentuali, vite, conto alla rovescia, pausa e risultato.

const SCREEN := Vector2(480, 270)
const PANEL_SIZE := Vector2(150, 40)
const RESULT_DELAY := 1.3

var _battle: Battle
var _panels: Array[Control] = []
var _bump: Array[float] = [0.0, 0.0]
var _shown_percent: Array[float] = [0.0, 0.0]
var _message: Label
var _menu: PanelContainer
var _finished := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_battle = get_parent() as Battle
	for player in InputConfig.PLAYERS:
		var panel := Control.new()
		panel.position = Vector2(60 if player == 0 else 270, 226)
		panel.size = PANEL_SIZE
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.draw.connect(_draw_panel.bind(panel, player))
		add_child(panel)
		_panels.append(panel)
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


func _process(delta: float) -> void:
	for player in _panels.size():
		var percent := _battle.fighters[player].percent
		if percent > _shown_percent[player]:
			_bump[player] = 1.0
		_shown_percent[player] = percent
		_bump[player] = maxf(_bump[player] - delta * 6.0, 0.0)
		_panels[player].queue_redraw()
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


func _draw_panel(panel: Control, player: int) -> void:
	var fighter := _battle.fighters[player]
	var color := GameSession.PLAYER_COLORS[player]
	var font := panel.get_theme_default_font()
	panel.draw_rect(Rect2(Vector2.ZERO, PANEL_SIZE), Color(0.07, 0.05, 0.12, 0.88))
	panel.draw_rect(Rect2(0, 0, PANEL_SIZE.x, 2), color)
	# Il ritratto guarda sempre verso il centro.
	panel.draw_texture_rect(fighter.data.get_portrait(), Rect2(2, 3, 36 if player == 0 else -36, 36), false)
	var title := "P%d %s" % [player + 1, fighter.data.display_name]
	if font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x > PANEL_SIZE.x - 44:
		title = fighter.data.display_name
	panel.draw_string(font, Vector2(42, 13), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)
	if _battle.rules:
		_draw_health(panel, player, fighter, color)
		_draw_resources(panel, fighter)
		_draw_offscreen_marker(panel, fighter, color)
		return
	var text := "%d%%" % int(fighter.percent)
	var at := Vector2(42, 34 - roundf(_bump[player] * 3.0))
	panel.draw_string(font, at + Vector2(2, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.BLACK)
	panel.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, percent_color(fighter.percent))
	for life in GameSession.starting_lives:
		var box := Rect2(PANEL_SIZE.x - 10 - (life % 5) * 8, 18 + int(life / 5.0) * 8, 6, 6)
		panel.draw_rect(box, color if life < fighter.lives else Color(0.3, 0.25, 0.38))
	_draw_resources(panel, fighter)
	_draw_offscreen_marker(panel, fighter, color)


func _draw_resources(panel: Control, fighter: Fighter) -> void:
	# Piene o vuote: si distinguono dalla forma, non solo dal colore.
	var icons := fighter.ability.icons()
	for i in icons.y:
		var box := Rect2(PANEL_SIZE.x - 4 - (icons.y - i) * 11, 28, 9, 6)
		if i < icons.x:
			panel.draw_rect(box, fighter.data.theme_color)
			panel.draw_rect(Rect2(box.position + Vector2(2, 2), Vector2(5, 2)), Color.WHITE)
		else:
			panel.draw_rect(box.grow(-0.5), Color(0.55, 0.5, 0.65), false, 1.0)
	var ratio := minf(fighter.ability.timer_ratio(), 1.0)
	if ratio > 0.0:
		panel.draw_rect(Rect2(PANEL_SIZE.x - 37, 36, roundf(33 * ratio), 2), fighter.data.theme_color)
	if fighter.rage_left > 0:
		var total := _battle.rules.rage_ticks if _battle.rules else Fighter.RAGE_FRAMES
		panel.draw_rect(Rect2(0, 38, roundf(PANEL_SIZE.x * fighter.rage_left / total), 2), Color("ff3a3a"))
		if _battle.rules:
			_draw_badge(panel, 88, "RAGE %.1f" % (fighter.rage_left / 60.0), RageCut.GOLD)


func _round_message() -> String:
	match _battle.phase:
		Battle.Phase.COUNTDOWN:
			return "ROUND %d" % _battle.round_number
		Battle.Phase.FIGHTING:
			return "CLASH!" if _battle.phase_frame < 45 else ""
		Battle.Phase.ROUND_OVER:
			return "DOPPIO K.O.!" if _battle.round_winner < 0 else "K.O.!"
	return _message.text


## Vita, round vinti e ricarica della schivata.
func _draw_health(panel: Control, player: int, fighter: Fighter, color: Color) -> void:
	var font := panel.get_theme_default_font()
	var total := _battle.rules.round_hp
	var left := fighter.hit_points()
	var bar := Rect2(42, 16, PANEL_SIZE.x - 46, 6)
	panel.draw_rect(bar, Color("2c1f3b"))
	panel.draw_rect(Rect2(bar.position, Vector2(ceilf(bar.size.x * left / total), bar.size.y)), Fighter.POISON_COLOR if fighter.poison_left > 0 else percent_color((total - left) / total * 150.0))
	if fighter.poison_left > 0:
		_draw_badge(panel, 22, "VELENO %d" % ceili(fighter.poison_left / 60.0), Fighter.POISON_COLOR)
	# I decimali restano interni: il testo arrotonda in alto.
	var at := Vector2(42, 38 - roundf(_bump[player] * 2.0))
	var text := str(ceili(left))
	panel.draw_string(font, at + Vector2(2, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.BLACK)
	panel.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	for i in _battle.rules.wins:
		var box := Rect2(82 + i * 10, 25, 7, 7)
		if i < _battle.rounds_won[player]:
			panel.draw_rect(box, color)
			panel.draw_rect(box.grow(-2), Color.WHITE)
		else:
			panel.draw_rect(box.grow(-0.5), Color(0.55, 0.5, 0.65), false, 1.0)
	if GameSession.dodge_enabled:
		var ready := 1.0 - float(fighter.dodge_cooldown) / _battle.rules.dodge_cooldown
		panel.draw_rect(Rect2(82, 35, 17, 2), Color("2c1f3b"))
		panel.draw_rect(Rect2(82, 35, roundf(17 * ready), 2), Color("8ff0ff") if ready >= 1.0 else Color("5f7f9a"))


## Stato temporaneo scritto sopra il pannello.
func _draw_badge(panel: Control, x: float, text: String, color: Color) -> void:
	panel.draw_rect(Rect2(x, -13, 62, 12), Color(0.07, 0.05, 0.12, 0.88))
	panel.draw_string(panel.get_theme_default_font(), Vector2(x + 4, -3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)


## Freccia sul bordo quando la creatura e' viva ma fuori dallo schermo.
func _draw_offscreen_marker(panel: Control, fighter: Fighter, color: Color) -> void:
	# Dal mondo allo schermo: la telecamera puo' spostarsi e allargare.
	var center := get_viewport().canvas_transform * fighter.center()
	if not fighter.is_alive() or Rect2(Vector2.ZERO, SCREEN).grow(6).has_point(center):
		return
	var at := center.clamp(Vector2(12, 12), SCREEN - Vector2(12, 12))
	var out := (center - at).normalized()
	var side := out.orthogonal() * 6.0
	at -= panel.position
	panel.draw_colored_polygon(PackedVector2Array([at + out * 9.0, at + side, at - side]), color)


static func percent_color(percent: float) -> Color:
	if percent < 60.0:
		return Color.WHITE.lerp(Color("ffd84a"), percent / 60.0)
	return Color("ffd84a").lerp(Color("ff3a3a"), clampf((percent - 60.0) / 90.0, 0.0, 1.0))


func _on_finished(winner: int) -> void:
	_finished = true
	_message.text = "K.O.!"
	await get_tree().create_timer(RESULT_DELAY).timeout
	_message.text = ""
	Sfx.play(&"fight", 0.0)
	if winner < 0:
		_open_menu("PAREGGIO!", false)
	else:
		_open_menu("VINCE P%d - %s" % [winner + 1, _battle.fighters[winner].data.display_name], false,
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
	buttons.append(UiKit.button("RIVINCITA", GameSession.go_to.bind(GameSession.BATTLE)))
	buttons.append(UiKit.button("CAMBIA CREATURE", GameSession.go_to.bind(GameSession.CHARACTER_SELECT)))
	buttons.append(UiKit.button("CAMBIA ARENA", GameSession.go_to.bind(GameSession.STAGE_SELECT)))
	buttons.append(UiKit.button("MENU PRINCIPALE", GameSession.go_to.bind(GameSession.MAIN_MENU)))
	for button in buttons:
		box.add_child(button)
	add_child(_menu)
	_menu.reset_size()
	_menu.position = ((SCREEN - _menu.size) * Vector2(0.5, 0.35 if paused else 0.06)).round()
	buttons[0].grab_focus()


func _resume() -> void:
	_menu.queue_free()
	_menu = null
	get_tree().paused = false
	# Il tasto che ha chiuso il menu non deve diventare un attacco.
	for fighter in _battle.fighters:
		fighter.input.clear_buffer()
