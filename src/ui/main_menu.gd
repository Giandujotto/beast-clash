extends Control


func _ready() -> void:
	var title := UiKit.label("BEAST CLASH", 50, Color("ffd98a"))
	title.position = Vector2(0, 34)
	title.size.x = 480
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	var subtitle := UiKit.label("DUE BESTIE, UNA SOLA ARENA", 10, Color("e6c8f0"))
	subtitle.position = Vector2(0, 92)
	subtitle.size.x = 480
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(subtitle)
	var box := VBoxContainer.new()
	box.position = Vector2(175, 112)
	box.custom_minimum_size.x = 130
	box.add_theme_constant_override("separation", 4)
	add_child(box)
	var lives := UiKit.button("", func() -> void: pass)
	var update_lives := func() -> void: lives.text = "VITE: %d" % GameSession.starting_lives
	lives.pressed.connect(func() -> void:
		GameSession.starting_lives = GameSession.starting_lives % 5 + 1
		update_lives.call())
	update_lives.call()
	var play := UiKit.button("GIOCA IN DUE", _play.bind(false))
	var moving := UiKit.button("", func() -> void: pass)
	var update_moving := func() -> void: moving.text = "SFONDI ANIMATI: %s" % ("SÌ" if GameSession.stage_effects else "NO")
	moving.pressed.connect(func() -> void:
		GameSession.stage_effects = not GameSession.stage_effects
		update_moving.call())
	update_moving.call()
	var screen := UiKit.button("", ScreenMode.toggle)
	var update_screen := func() -> void: screen.text = "SCHERMO INTERO: %s" % ("SÌ" if ScreenMode.fullscreen else "NO")
	ScreenMode.changed.connect(update_screen)
	screen.tree_exiting.connect(func() -> void: ScreenMode.changed.disconnect(update_screen))
	update_screen.call()
	# Le vite esistono solo nella modalita' precedente.
	lives.visible = not GameSession.classic
	for button: Button in [play, UiKit.button("ALLENAMENTO", _play.bind(true)), lives,
			UiKit.button("COMANDI", GameSession.go_to.bind(GameSession.CONTROLS)), moving, screen,
			UiKit.button("ESCI", func() -> void: get_tree().quit())]:
		box.add_child(button)
	play.grab_focus()


func _play(training: bool) -> void:
	GameSession.training = training
	GameSession.go_to(GameSession.CHARACTER_SELECT)
