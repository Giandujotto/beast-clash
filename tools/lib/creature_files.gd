extends RefCounted
## Percorsi e dati delle creature per gli strumenti: tutto sta in res://creatures/<id>/.

const ROOT := "res://creatures/"


## Le creature con un data.json, oppure solo quelle in "only".
static func ids(only: Array = []) -> Array[String]:
	var found: Array[String] = []
	for id in DirAccess.get_directories_at(ROOT):
		if FileAccess.file_exists(ROOT + id + "/data.json") and (only.is_empty() or id in only):
			found.append(id)
	for id: String in only:
		if id not in found:
			printerr("Creatura sconosciuta: ", id)
	return found


static func folder(id: String) -> String:
	return ROOT + id + "/"


## Vuoto, con un messaggio, se il file non e' un JSON valido.
static func read(id: String) -> Dictionary:
	var json := JSON.new()
	var path := folder(id) + "data.json"
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		printerr("%s, riga %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return {}
	return json.data


## Ha un set animato completo: gli strumenti per le pose provvisorie non la toccano.
static func is_animated(id: String) -> bool:
	return read(id).has("set")
