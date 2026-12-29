extends SceneTree
## Crea un mostro o un'arena copiandone uno esistente, gia' giocabile: poi si cambiano numeri e disegni.
## Uso: godot --headless --script res://tools/new_content.gd -- mostro <id> "<Nome>" [id da copiare]
##      godot --headless --script res://tools/new_content.gd -- arena <id> "<Nome>" [id da copiare]

const ROOTS := {"mostro": "res://creatures/", "arena": "res://stages/"}
## Il mostro di partenza ha una sola posa e un'attesa: i disegni piu' veloci da sostituire.
const MODELS := {"mostro": "gale_crown", "arena": "plains"}
const TEXT := ["tres", "json", "gd"]
## Li ricrea Godot: copiarli darebbe due file con lo stesso identificativo.
const SKIPPED := ["import", "uid"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() not in [3, 4] or not ROOTS.has(args[0]):
		_stop("Uso: -- mostro|arena <id> \"<Nome>\" [id da copiare]")
		return
	var root: String = ROOTS[args[0]]
	var id := args[1]
	var model: String = args[3] if args.size() == 4 else MODELS[args[0]]
	if RegEx.create_from_string("^[a-z][a-z0-9_]*$").search(id) == null:
		_stop("L'id puo' avere solo lettere minuscole, cifre e _")
	elif DirAccess.dir_exists_absolute(root + id):
		_stop("%s%s esiste gia'" % [root, id])
	elif not DirAccess.dir_exists_absolute(root + model):
		_stop("%s%s non esiste" % [root, model])
	else:
		_create(args[0], root, model, id, args[2])


func _create(kind: String, root: String, model: String, id: String, title: String) -> void:
	var last := 0
	for entry: Resource in (CreatureRegistry.all() if kind == "mostro" else StageRegistry.all()):
		if entry.selectable:
			last = maxi(last, entry.sort_order)
	_copy(root + model, root + id, "%s%s/" % [root, model], "%s%s/" % [root, id])
	if kind == "arena":
		_edit(root + id + "/stage.tres", {"id": var_to_str(id), "display_name": var_to_str(title), "sort_order": str(last + 1),
			"selectable": "true"}, "%s = %s")
	else:
		_edit(root + id + "/creature.tres", {"id": "&" + var_to_str(id)}, "%s = %s")
		_edit(root + id + "/data.json", {"id": JSON.stringify(id), "name": JSON.stringify(title), "real": JSON.stringify(title),
			"sort_order": str(last + 1), "selectable": "true"}, "\t\"%s\": %s,")
	var failed := _run(["--import"])
	if kind == "mostro":
		failed += _run(["--script", "res://tools/import_creatures.gd", "--", id])
	print("Creato %s%s/, copia di %s.%s" % [root, id, model, "" if failed == 0 else " Controlla gli errori qui sopra."])
	quit(1 if failed else 0)


func _copy(from: String, to: String, old_path: String, new_path: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for file in DirAccess.get_files_at(from):
		if file.get_extension() in SKIPPED:
			continue
		if file.get_extension() in TEXT:
			_write(to.path_join(file), FileAccess.get_file_as_string(from.path_join(file)).replace(old_path, new_path))
		else:
			DirAccess.copy_absolute(from.path_join(file), to.path_join(file))
	for folder in DirAccess.get_directories_at(from):
		_copy(from.path_join(folder), to.path_join(folder), old_path, new_path)


## Cambia le righe "chiave valore" del livello principale; una chiave assente resta al valore predefinito.
func _edit(path: String, values: Dictionary, line_format: String) -> void:
	var text := FileAccess.get_file_as_string(path).replace("\r\n", "\n")
	var start := maxi(text.find("\n[resource]"), 0)
	for key: String in values:
		var line := RegEx.create_from_string("(?m)^" + (line_format % [key, ".*"]) + "$").search(text, start)
		if line:
			text = text.substr(0, line.get_start()) + line_format % [key, values[key]] + text.substr(line.get_end())
	_write(path, text)


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## Un secondo Godot sullo stesso progetto: questo non vede ancora i file appena creati.
func _run(arguments: Array) -> int:
	var output := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://")] + arguments, output, true)
	if code != 0:
		printerr("\n".join(output))
	return int(code != 0)


func _stop(message: String) -> void:
	printerr(message)
	quit(1)
