extends SceneTree
## Collega o scollega le animazioni di attesa art/idle.tres. Tutte le altre animazioni restano come sono.
## Uso (dopo --import): godot --headless --script res://tools/art/use_idle.gd -- si|no [id ...]
## Senza id agisce su tutte le creature senza un set animato proprio.

const Files := preload("res://tools/lib/creature_files.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or args[0] not in ["si", "no"]:
		printerr("Indica si oppure no")
		quit(1)
		return
	var ids: Array = Array(args.slice(1)) if args.size() > 1 else Files.ids().filter(
		func(id: String) -> bool: return not Files.is_animated(id))
	var failed := 0
	for id: String in ids:
		var creature := CreatureRegistry.find(StringName(id))
		var idle := Files.folder(id) + "art/idle.tres"
		if creature == null or not ResourceLoader.exists(idle) or Files.is_animated(id):
			printerr("Creatura senza attesa: ", id)
			failed += 1
			continue
		creature.idle_set = load(idle) if args[0] == "si" else null
		failed += int(ResourceSaver.save(creature, creature.resource_path) != OK)
	print("attese: %d creature, %d errori" % [ids.size(), failed])
	quit(failed)
