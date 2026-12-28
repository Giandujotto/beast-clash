class_name ScriptedInput
extends FighterInput
## Comandi pilotati dal codice, per i test.

var pressed: Dictionary[StringName, bool] = {}


func hold(actions: Array) -> void:
	pressed.clear()
	for action: StringName in actions:
		pressed[action] = true


func _read(action: StringName) -> bool:
	return pressed.get(action, false)
