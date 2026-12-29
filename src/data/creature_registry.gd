class_name CreatureRegistry
extends RefCounted
## Tutte le creature: una cartella per ciascuna in res://creatures/<id>/, con la scheda creature.tres.

const ROOT := "res://creatures"

static var _cache: Array[CreatureData] = []


static func all() -> Array[CreatureData]:
	if _cache.is_empty():
		_cache.assign(ContentFolder.load_all(ROOT, "creature.tres"))
	return _cache


## Quelle proposte nella schermata di selezione.
static func selectable() -> Array[CreatureData]:
	return all().filter(func(creature: CreatureData) -> bool: return creature.selectable)


static func find(id: StringName) -> CreatureData:
	for creature in all():
		if creature.id == id:
			return creature
	return null
