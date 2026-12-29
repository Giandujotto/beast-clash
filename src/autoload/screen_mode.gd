extends Node
## Schermo intero o finestra. La scelta resta salvata; F11 e Alt+Invio la cambiano in ogni schermata.

signal changed

const GAME := Vector2i(480, 270)
const WINDOW_SCALE := 3
## La scala intera tiene i pixel tutti uguali. Se riempie meno di questa parte dello schermo si usa quella esatta.
const MIN_FILL := 0.88

var config_path := "user://options.cfg"
var fullscreen := true
var _fitted := Vector2i.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_choice()
	if _can_change():
		_apply()


## Con lo stretch "viewport" size_changed non arriva: l'area di gioco resta 480x270.
func _process(_delta: float) -> void:
	if get_window().size != _fitted:
		_fit()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_F11 or (key.keycode == KEY_ENTER and key.alt_pressed):
		get_viewport().set_input_as_handled()
		toggle()


func toggle() -> void:
	fullscreen = not fullscreen
	save_choice()
	if _can_change():
		_apply()
	changed.emit()


func load_choice() -> void:
	var file := ConfigFile.new()
	fullscreen = true
	if file.load(config_path) == OK:
		fullscreen = bool(file.get_value("display", "fullscreen", true))


func save_choice() -> void:
	var file := ConfigFile.new()
	file.load(config_path)
	file.set_value("display", "fullscreen", fullscreen)
	file.save(config_path)


## Vero se la scala intera riempie abbastanza un'area di queste dimensioni.
static func fits_whole(area: Vector2i) -> bool:
	var exact := minf(float(area.x) / GAME.x, float(area.y) / GAME.y)
	return exact >= 1.0 and floorf(exact) / exact >= MIN_FILL


## Finestra piu' grande possibile, fino a 3x, che lascia spazio alla barra del titolo.
static func window_size(usable: Vector2i) -> Vector2i:
	var room := mini(usable.x / GAME.x, (usable.y - 40) / GAME.y)
	return GAME * clampi(room, 1, WINDOW_SCALE)


## Nei test, dentro l'editor e con "-- --finestra" la finestra resta com'e'.
func _can_change() -> bool:
	return DisplayServer.get_name() != "headless" and not Engine.is_embedded_in_editor() \
			and not OS.get_cmdline_user_args().has("--finestra")


func _apply() -> void:
	var window := get_window()
	if fullscreen:
		window.mode = Window.MODE_EXCLUSIVE_FULLSCREEN
	else:
		window.mode = Window.MODE_WINDOWED
		var usable := DisplayServer.screen_get_usable_rect(window.current_screen)
		window.size = window_size(usable.size)
		window.position = usable.position + (usable.size - window.size) / 2
	_fit()


func _fit() -> void:
	var window := get_window()
	_fitted = window.size
	window.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER if fits_whole(window.size) \
			else Window.CONTENT_SCALE_STRETCH_FRACTIONAL
