extends SceneTree
## Collega o scollega le animazioni di attesa di bc_idle. Tutte le altre animazioni restano come sono.
## Uso (dopo --import): godot --headless --script res://tools/use_idle.gd -- si|no [id ...]
## Senza id agisce sulle dieci creature senza un set animato proprio.

const Catalog := preload("res://bc_idle/Catalog.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or args[0] not in ["si", "no"]:
		printerr("Indica si oppure no")
		quit(1)
		return
	var ids: Array = Array(args.slice(1)) if args.size() > 1 else Catalog.IDs.filter(
		func(id: String) -> bool: return id not in Catalog.ANIMATED)
	var failed := 0
	for id: String in ids:
		var creature := CreatureRegistry.find(StringName(id))
		if creature == null or id not in Catalog.IDs or id in Catalog.ANIMATED:
			printerr("Creatura senza attesa: ", id)
			failed += 1
			continue
		creature.idle_set = Catalog.get_idle(id) if args[0] == "si" else null
		failed += int(ResourceSaver.save(creature, creature.resource_path) != OK)
	print("attese: %d creature, %d errori" % [ids.size(), failed])
	quit(failed)
