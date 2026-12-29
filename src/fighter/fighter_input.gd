class_name FighterInput
extends RefCounted
## Legge i comandi di un giocatore a ogni tick e tiene un breve buffer delle pressioni.
## In diagonale prevale la verticale; tra due direzioni opposte vince l'ultima premuta.

const BUFFER_FRAMES := 7
const DOUBLE_TAP_FRAMES := 15
const NEVER := 9999
const DIRECTIONS := {
	&"up": Vector2.UP, &"down": Vector2.DOWN, &"left": Vector2.LEFT, &"right": Vector2.RIGHT,
}

var player := 0
var running := false
## Classic: due direzioni opposte si annullano invece di dare la precedenza all'ultima.
var cancel_opposites := false

var _held: Dictionary[StringName, bool] = {}
var _order: Array[StringName] = []
var _press_age: Dictionary[StringName, int] = {}
var _press_aim: Dictionary[StringName, Vector2] = {}
var _tap_age: Dictionary[StringName, int] = {}


func _init(player_index := 0) -> void:
	player = player_index
	for action in InputConfig.ACTIONS:
		_held[action] = false
		_press_age[action] = NEVER
		_press_aim[action] = Vector2.ZERO
		_tap_age[action] = NEVER


func poll() -> void:
	# ACTIONS elenca prima le direzioni: la mira e' gia' aggiornata quando si leggono gli attacchi.
	for action in InputConfig.ACTIONS:
		_press_age[action] = mini(_press_age[action] + 1, NEVER)
		_tap_age[action] = mini(_tap_age[action] + 1, NEVER)
		var down := _read(action)
		if down and not _held[action]:
			if DIRECTIONS.has(action):
				_order.append(action)
			if action == &"left" or action == &"right":
				running = _tap_age[action] <= DOUBLE_TAP_FRAMES
				_tap_age[action] = 0
				_tap_age[&"right" if action == &"left" else &"left"] = NEVER
			_held[action] = true
			_press_age[action] = 0
			_press_aim[action] = aim()
		elif not down and _held[action]:
			_order.erase(action)
		_held[action] = down
	if horizontal() == 0:
		running = false


## Nel fermo immagine le pressioni ancora valide non scadono: si useranno alla ripresa.
func poll_frozen() -> void:
	# Resta un tick di margine per la lettura che avviene alla ripresa.
	var waiting := _press_age.keys().filter(func(action: StringName) -> bool: return _press_age[action] < BUFFER_FRAMES)
	poll()
	for action: StringName in waiting:
		_press_age[action] = mini(_press_age[action], BUFFER_FRAMES - 1)


## Aggiorna solo i tasti tenuti, senza far avanzare i buffer ne' registrare nuove pressioni:
## serve mentre la partita e' ferma per il primo piano della Rage.
func resync() -> void:
	var before := horizontal()
	for action in InputConfig.ACTIONS:
		var down := _read(action)
		if DIRECTIONS.has(action) and down != _held[action]:
			if down:
				_order.append(action)
			else:
				_order.erase(action)
		_held[action] = down
	if horizontal() != before:
		running = false


func is_held(action: StringName) -> bool:
	return _held[action]


func horizontal() -> int:
	if cancel_opposites and _held[&"left"] and _held[&"right"]:
		return 0
	for i in range(_order.size() - 1, -1, -1):
		if _order[i] == &"left":
			return -1
		if _order[i] == &"right":
			return 1
	return 0


func aim() -> Vector2:
	if cancel_opposites and _held[&"up"] and _held[&"down"]:
		return Vector2(horizontal(), 0)
	for i in range(_order.size() - 1, -1, -1):
		if _order[i] == &"up" or _order[i] == &"down":
			return DIRECTIONS[_order[i]]
	return Vector2(horizontal(), 0)


## Somma delle direzioni tenute, per influenzare il lancio.
func held_vector() -> Vector2:
	var total := Vector2.ZERO
	for action in _order:
		total += DIRECTIONS[action]
	return total.normalized()


## Vero solo nel tick della pressione, finche' nessuno la consuma.
func just_pressed(action: StringName) -> bool:
	return _press_age[action] == 0


func is_buffered(action: StringName) -> bool:
	return _press_age[action] <= BUFFER_FRAMES


## Direzione tenuta nell'istante in cui il pulsante e' stato premuto.
func aim_at_press(action: StringName) -> Vector2:
	return _press_aim[action]


func consume(action: StringName) -> void:
	_press_age[action] = NEVER


func clear_buffer() -> void:
	for action in _press_age:
		_press_age[action] = NEVER


## Sostituibile nelle sottoclassi (test, CPU, replay).
func _read(action: StringName) -> bool:
	var full_name := InputConfig.action_name(player, action)
	return Input.is_action_pressed(full_name) or Input.is_action_just_pressed(full_name)
