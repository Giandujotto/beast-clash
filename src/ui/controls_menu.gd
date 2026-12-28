extends Control
## Rimappatura di tastiera e controller per entrambi i giocatori.

var _buttons: Array[Button] = []
var _listening := {}
var _hint: Label


func _ready() -> void:
	var title := UiKit.label("COMANDI", 20, Color("ffd98a"))
	title.position = Vector2(0, 8)
	title.size.x = 480
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.position = Vector2(26, 28)
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 2)
	add_child(grid)
	grid.add_child(_header("", Color.WHITE))
	for player in InputConfig.PLAYERS:
		for device: String in ["TASTIERA", "PAD"]:
			grid.add_child(_header("P%d %s" % [player + 1, device], GameSession.PLAYER_COLORS[player]))
	for action in InputConfig.ACTIONS:
		grid.add_child(_header(InputConfig.LABELS[action], Color.WHITE))
		for player in InputConfig.PLAYERS:
			for kind: InputConfig.Kind in [InputConfig.Kind.KEYBOARD, InputConfig.Kind.GAMEPAD]:
				var target := {"player": player, "action": action, "kind": kind}
				var button := UiKit.button("", _listen.bind(target))
				button.custom_minimum_size.x = 82
				button.clip_text = true
				button.set_meta(&"target", target)
				grid.add_child(button)
				_buttons.append(button)
	_hint = UiKit.label("", 10, Color("d8cce6"))
	_hint.position = Vector2(0, 226)
	_hint.size.x = 480
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint)
	var footer := HBoxContainer.new()
	footer.position = Vector2(142, 242)
	footer.add_theme_constant_override("separation", 8)
	add_child(footer)
	footer.add_child(UiKit.button("RIPRISTINA", InputConfig.reset_to_defaults))
	footer.add_child(UiKit.button("INDIETRO", GameSession.go_to.bind(GameSession.MAIN_MENU)))
	InputConfig.bindings_changed.connect(_refresh)
	_refresh()
	_buttons[0].grab_focus()


func _input(event: InputEvent) -> void:
	if _listening.is_empty():
		if event.is_action_pressed(&"ui_cancel"):
			get_viewport().set_input_as_handled()
			GameSession.go_to(GameSession.MAIN_MENU)
		return
	# In ascolto nessun evento deve arrivare ai pulsanti del menu.
	if not event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_ESCAPE:
			_stop_listening()
		elif _listening.kind == InputConfig.Kind.KEYBOARD:
			_apply(event)
	elif _listening.kind == InputConfig.Kind.GAMEPAD:
		if event is InputEventJoypadButton and event.pressed:
			_apply(event)
		elif event is InputEventJoypadMotion and absf(event.axis_value) >= 0.7:
			_apply(event)


func _header(text: String, color: Color) -> Label:
	var label := UiKit.label(text, 10, color)
	label.custom_minimum_size.x = 82
	return label


func _listen(target: Dictionary) -> void:
	# Rimandato: la pressione che ha attivato il pulsante non deve essere catturata.
	await get_tree().process_frame
	_listening = target
	_refresh()


func _apply(event: InputEvent) -> void:
	InputConfig.rebind(_listening.player, _listening.action, event)
	Sfx.play(&"select")
	_stop_listening()


func _stop_listening() -> void:
	_listening = {}
	_refresh()


func _refresh() -> void:
	for button in _buttons:
		var target: Dictionary = button.get_meta(&"target")
		button.text = "..." if target == _listening \
			else InputConfig.describe(target.player, target.action, target.kind)
	_hint.text = "SELEZIONA UN COMANDO PER CAMBIARLO"
	if not _listening.is_empty():
		_hint.text = "PREMI IL NUOVO %s (ESC PER ANNULLARE)" % \
			("TASTO" if _listening.kind == InputConfig.Kind.KEYBOARD else "PULSANTE DEL PAD")
