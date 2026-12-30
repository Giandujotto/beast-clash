extends Node
## Registra i comandi dei due giocatori nell'InputMap, li rimappa e li salva.

signal bindings_changed

enum Kind { KEYBOARD, GAMEPAD }

const PLAYERS := 2
const ACTIONS: Array[StringName] = [&"up", &"down", &"left", &"right", &"normal", &"special",
	&"guard", &"dodge"]
const LABELS := {
	&"up": "SU", &"down": "GIÙ", &"left": "SINISTRA",
	&"right": "DESTRA", &"normal": "ATTACCO", &"special": "SPECIALE",
	&"guard": "PARATA", &"dodge": "SCHIVATA",
}
const DEADZONE := 0.5

const DEFAULT_KEYS: Array[Dictionary] = [
	{&"up": [KEY_W], &"down": [KEY_S], &"left": [KEY_A], &"right": [KEY_D],
		&"normal": [KEY_J], &"special": [KEY_K], &"guard": [KEY_L], &"dodge": [KEY_H]},
	{&"up": [KEY_UP], &"down": [KEY_DOWN], &"left": [KEY_LEFT], &"right": [KEY_RIGHT],
		&"normal": [KEY_1, KEY_KP_1], &"special": [KEY_2, KEY_KP_2],
		&"guard": [KEY_3, KEY_KP_3], &"dodge": [KEY_0, KEY_KP_0]},
]
## Pulsanti come "btn:<indice>", assi come "axis:<indice>:<segno>".
const DEFAULT_PAD := {
	&"up": ["btn:11", "axis:1:-1"], &"down": ["btn:12", "axis:1:1"],
	&"left": ["btn:13", "axis:0:-1"], &"right": ["btn:14", "axis:0:1"],
	&"normal": ["btn:2"], &"special": ["btn:1"], &"guard": ["btn:0"], &"dodge": ["btn:10", "axis:5:1"],
}

var config_path := "user://controls.cfg"


func _ready() -> void:
	reset_to_defaults(false)
	_load()


static func action_name(player: int, action: StringName) -> StringName:
	return StringName("p%d_%s" % [player + 1, action])


func reset_to_defaults(save := true) -> void:
	for player in PLAYERS:
		for action in ACTIONS:
			var codes: Array[String] = []
			for key: Variant in DEFAULT_KEYS[player][action]:
				codes.append("key:%d" % key)
			codes.append_array(DEFAULT_PAD[action])
			_set_codes(player, action, codes)
	if save:
		_save()
	bindings_changed.emit()


## Assegna l'evento all'azione. Se era gia' in uso, le due azioni si scambiano i comandi.
func rebind(player: int, action: StringName, event: InputEvent) -> bool:
	var code := encode(event)
	if code.is_empty():
		return false
	var kind := kind_of(code)
	var previous := codes_for(player, action, kind)
	if code in previous and previous.size() == 1:
		return true
	for other_player in PLAYERS:
		# Ogni giocatore ha il proprio controller: li' i conflitti sono solo interni.
		if kind == Kind.GAMEPAD and other_player != player:
			continue
		for other in ACTIONS:
			if other_player == player and other == action:
				continue
			var codes := codes_for(other_player, other, kind)
			if code in codes:
				codes.erase(code)
				if codes.is_empty():
					codes = previous
				_replace_kind(other_player, other, kind, codes)
	_replace_kind(player, action, kind, [code])
	_save()
	bindings_changed.emit()
	return true


func codes_for(player: int, action: StringName, kind: Kind) -> Array[String]:
	var result: Array[String] = []
	for event in InputMap.action_get_events(action_name(player, action)):
		var code := encode(event)
		if kind_of(code) == kind:
			result.append(code)
	return result


func describe(player: int, action: StringName, kind: Kind) -> String:
	var codes := codes_for(player, action, kind)
	return "-" if codes.is_empty() else _describe_code(codes[0])


static func kind_of(code: String) -> Kind:
	return Kind.KEYBOARD if code.begins_with("key:") else Kind.GAMEPAD


static func encode(event: InputEvent) -> String:
	if event is InputEventKey:
		var key := event as InputEventKey
		var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		if key.location != KEY_LOCATION_UNSPECIFIED:
			return "key:%d:%d" % [code, key.location]
		return "key:%d" % code
	if event is InputEventJoypadButton:
		return "btn:%d" % (event as InputEventJoypadButton).button_index
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		if absf(motion.axis_value) >= DEADZONE:
			return "axis:%d:%d" % [motion.axis, int(signf(motion.axis_value))]
	return ""


static func decode(code: String, player: int) -> InputEvent:
	var parts := code.split(":")
	if parts.size() < 2 or not parts[1].is_valid_int():
		return null
	match parts[0]:
		"key":
			var key := InputEventKey.new()
			key.physical_keycode = int(parts[1]) as Key
			if parts.size() > 2:
				key.location = int(parts[2]) as KeyLocation
			return key
		"btn":
			var button := InputEventJoypadButton.new()
			button.button_index = int(parts[1]) as JoyButton
			button.device = player
			return button
		"axis":
			if parts.size() < 3:
				return null
			var motion := InputEventJoypadMotion.new()
			motion.axis = int(parts[1]) as JoyAxis
			motion.axis_value = -1.0 if int(parts[2]) < 0 else 1.0
			motion.device = player
			return motion
	return null


func _describe_code(code: String) -> String:
	var parts := code.split(":")
	match parts[0]:
		"key":
			match int(parts[1]):
				KEY_UP: return "↑"
				KEY_DOWN: return "↓"
				KEY_LEFT: return "←"
				KEY_RIGHT: return "→"
				KEY_SHIFT: return "MAIUSC DX" if parts.size() > 2 and parts[2] == "2" else "MAIUSC SX"
			var physical := int(parts[1]) as Key
			var label := KEY_NONE
			if DisplayServer.get_name() != "headless":
				label = DisplayServer.keyboard_get_keycode_from_physical(physical)
			return OS.get_keycode_string(label if label != KEY_NONE else physical).to_upper()
		"btn":
			var names := {0: "A", 1: "B", 2: "X", 3: "Y", 4: "BACK", 6: "START", 9: "LB", 10: "RB",
				11: "CROCE ↑", 12: "CROCE ↓", 13: "CROCE ←", 14: "CROCE →"}
			return names.get(int(parts[1]), "TASTO %s" % parts[1])
		"axis":
			var axis := int(parts[1])
			if axis >= 4:
				return "LT" if axis == 4 else "RT"
			var arrow: String = ("→" if int(parts[2]) > 0 else "←") if axis % 2 == 0 \
				else ("↓" if int(parts[2]) > 0 else "↑")
			return ("LEVA " if axis < 2 else "LEVA DX ") + arrow
	return "?"


func _replace_kind(player: int, action: StringName, kind: Kind, codes: Array[String]) -> void:
	var other := Kind.GAMEPAD if kind == Kind.KEYBOARD else Kind.KEYBOARD
	_set_codes(player, action, codes + codes_for(player, action, other))


func _set_codes(player: int, action: StringName, codes: Array[String]) -> void:
	var full_name := action_name(player, action)
	if InputMap.has_action(full_name):
		InputMap.action_erase_events(full_name)
	else:
		InputMap.add_action(full_name, DEADZONE)
	for code in codes:
		var event := decode(code, player)
		if event:
			InputMap.action_add_event(full_name, event)


func _save() -> void:
	var file := ConfigFile.new()
	for player in PLAYERS:
		for action in ACTIONS:
			file.set_value("p%d" % (player + 1), action,
				codes_for(player, action, Kind.KEYBOARD) + codes_for(player, action, Kind.GAMEPAD))
	var error := file.save(config_path)
	if error != OK:
		push_warning("Impossibile salvare i comandi: %s" % error_string(error))


func _load() -> void:
	var file := ConfigFile.new()
	if file.load(config_path) != OK:
		return
	for player in PLAYERS:
		_fit_new_actions(file, player)
		for action in ACTIONS:
			var saved: Variant = file.get_value("p%d" % (player + 1), action, null)
			if saved is Array and not (saved as Array).is_empty():
				var codes: Array[String] = []
				for code: Variant in saved:
					codes.append(str(code))
				_set_codes(player, action, codes)


## Un file salvato prima di parata e schivata non le contiene: la parata prende il vecchio tasto del salto
## (ora si salta con "su"), per il resto valgono i predefiniti che il giocatore non usa gia' per altro.
func _fit_new_actions(file: ConfigFile, player: int) -> void:
	var section := "p%d" % (player + 1)
	if not file.has_section(section):
		return
	if not file.has_section_key(section, "guard") and not Array(file.get_value(section, "jump", [])).is_empty():
		file.set_value(section, "guard", file.get_value(section, "jump"))
	elif not file.has_section_key(section, "guard") and file.has_section_key(section, "up"):
		# Nei file piu' vecchi il pulsante A del pad stava insieme a "su".
		var up := Array(file.get_value(section, "up"))
		up.erase("btn:0")
		file.set_value(section, "up", up)
	var used: Array = []
	for other in PLAYERS:
		for action in ACTIONS:
			for code: Variant in file.get_value("p%d" % (other + 1), action, []):
				if other == player or kind_of(str(code)) == Kind.KEYBOARD:
					used.append(str(code))
	for action in ACTIONS:
		if file.has_section_key(section, action):
			continue
		var free: Array[String] = []
		for code in codes_for(player, action, Kind.KEYBOARD) + codes_for(player, action, Kind.GAMEPAD):
			if code not in used:
				free.append(code)
		_set_codes(player, action, free)
