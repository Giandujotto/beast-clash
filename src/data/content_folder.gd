class_name ContentFolder
extends RefCounted
## Raccoglie le schede di una cartella di contenuti: una sottocartella per voce, con dentro il file "card".
## Aggiungere una sottocartella basta a far comparire la voce nel gioco.


## Le schede ordinate per sort_order. Una scheda non valida viene segnalata e saltata.
static func load_all(root: String, card: String) -> Array[Resource]:
	var found: Array[Resource] = []
	for entry in ResourceLoader.list_directory(root):
		var id := entry.trim_suffix("/")
		var path := root.path_join(id).path_join(card)
		if not entry.ends_with("/") or not ResourceLoader.exists(path):
			continue
		var data := load(path)
		if data == null:
			push_error("%s: scheda illeggibile" % path)
		elif String(data.id) != id:
			push_error("%s: l'id \"%s\" deve essere uguale al nome della cartella" % [path, data.id])
		else:
			found.append(data)
	found.sort_custom(func(a: Resource, b: Resource) -> bool:
		return a.sort_order < b.sort_order if a.sort_order != b.sort_order else String(a.id) < String(b.id))
	return found
