class_name CreatureRegistry
extends RefCounted
## Trova le creature in res://creatures/<id>/creature.tres e in res://resources/creatures/<id>.tres:
## per aggiungerne una basta il file.

const ROOT := "res://creatures"
const RESOURCES := "res://resources/creatures"

static var _cache: Array[CreatureData] = []


static func all() -> Array[CreatureData]:
	if _cache.is_empty():
		for entry in ResourceLoader.list_directory(ROOT):
			var path := "%s/%s/creature.tres" % [ROOT, entry.trim_suffix("/")]
			if entry.ends_with("/") and ResourceLoader.exists(path):
				_cache.append(load(path) as CreatureData)
		for file in ResourceLoader.list_directory(RESOURCES):
			if file.get_extension() == "tres":
				_cache.append(load(RESOURCES.path_join(file)) as CreatureData)
		_cache.sort_custom(func(a: CreatureData, b: CreatureData) -> bool:
			return a.sort_order < b.sort_order)
	return _cache


static func find(id: StringName) -> CreatureData:
	for creature in all():
		if creature.id == id:
			return creature
	return null
