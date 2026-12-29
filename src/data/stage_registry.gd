class_name StageRegistry
extends RefCounted
## Tutte le arene: una cartella per ciascuna in res://stages/<id>/, con la scheda stage.tres.

const ROOT := "res://stages"

static var _cache: Array[StageData] = []


static func all() -> Array[StageData]:
	if _cache.is_empty():
		_cache.assign(ContentFolder.load_all(ROOT, "stage.tres"))
	return _cache


## Quelle proposte nella scelta dell'arena.
static func selectable() -> Array[StageData]:
	return all().filter(func(stage: StageData) -> bool: return stage.selectable)


static func find(id: String) -> StageData:
	for stage in all():
		if stage.id == id:
			return stage
	return null
