extends SceneTree
## Trasforma i numeri di creatures/<id>/data.json e rules/classic.json nelle risorse lette dal gioco
## (creature.tres, attacks/*.tres, rules/classic.tres). Si rilancia dopo ogni modifica ai JSON o alla grafica.
## Uso: godot --headless --script res://tools/import_creatures.gd [-- id ...]

const Files := preload("res://tools/lib/creature_files.gd")
const Importer := preload("res://tools/lib/creature_importer.gd")
const AnimatedSet := preload("res://tools/lib/animated_set.gd")
const RULES := "res://rules/classic"


func _initialize() -> void:
	var rules: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RULES + ".json"))
	var only := Array(OS.get_cmdline_user_args())
	var failed := int(_import_rules(rules) != OK)
	var ids := Files.ids(only)
	failed += maxi(only.size() - ids.size(), 0)
	for id in ids:
		failed += _import(id, rules)
	print("%d creature importate, %d errori" % [ids.size(), failed])
	quit(1 if failed else 0)


func _import(id: String, rules: Dictionary) -> int:
	var data := Files.read(id)
	if data.is_empty():
		return 1
	if data.id != id:
		printerr("%s: l'id nel data.json e' \"%s\", deve essere uguale alla cartella" % [id, data.id])
		return 1
	var importer := Importer.new(data, rules)
	var creature := importer.build()
	if creature == null:
		printerr("%s: creature.tres o una delle mosse non si apre" % id)
		return 1
	var failed := 0
	if data.has("set"):
		failed += AnimatedSet.dress(creature, data.set)
	creature.front = creature.measure_front()
	return failed + importer.save()


func _import_rules(source: Dictionary) -> Error:
	var path := RULES + ".tres"
	var rules: ClassicRules = load(path) if ResourceLoader.exists(path) else ClassicRules.new()
	rules.frenzy_hp = source.frenzy_hp
	rules.buried_box = Importer.box(source.buried_box)
	rules.electric_charges = int(source.electric.charges)
	rules.electric_ticks = int(source.electric.ticks)
	rules.electric_speed = source.electric.speed
	rules.electric_echo = int(source.electric.echo_delay)
	rules.electric_mark = int(source.electric.mark_ticks)
	rules.wins = int(source.wins)
	rules.starting_gap = source.starting_gap
	rules.hitstop = int(source.hitstop)
	rules.hitstop_from = source.hitstop_from
	rules.hitstop_per_damage = source.hitstop_per_damage
	rules.hitstop_max = int(source.hitstop_max)
	rules.chain_window = int(source.chain.window)
	rules.chain_hitstun = int(source.chain.hitstun)
	rules.chain_min_reach = source.chain.min_reach
	rules.chain_advance = source.chain.advance
	rules.chain_break_gap = int(source.chain.break_gap)
	rules.chain_finish_push = source.chain.finish_push
	rules.front_share = source.front.share
	rules.front_ease = source.front.ease
	rules.charge_threshold = int(source.charge.threshold)
	rules.charge_max = int(source.charge.max_ticks)
	rules.charge_multiplier = source.charge.multiplier
	rules.charge_extra_recovery = int(source.charge.extra_recovery)
	rules.dodge_enabled = source.dodge.enabled
	rules.dodge_length = source.dodge.length
	rules.dodge_duration = int(source.dodge.duration)
	rules.dodge_safe = Vector2i(int(source.dodge.iframes[0]), int(source.dodge.iframes[1]))
	rules.dodge_cooldown = int(source.dodge.cooldown)
	rules.guard_startup = int(source.guard.startup)
	rules.guard_stamina = source.guard.stamina
	rules.guard_chip = source.guard.chip
	rules.guard_push = source.guard.push
	rules.guard_rest = int(source.guard.rest)
	rules.guard_refill = source.guard.refill
	rules.guard_break_stun = int(source.guard.break_stun)
	rules.guard_perfect_ticks = int(source.guard.perfect_ticks)
	rules.guard_perfect_rearm = int(source.guard.perfect_rearm)
	rules.guard_perfect_recoil = int(source.guard.perfect_recoil)
	rules.rage_hp_ratio = source.rage_hp_ratio
	rules.rage_ticks = int(source.rage_ticks)
	rules.cut_ticks = int(source.cut_ticks)
	rules.roar_tick = int(source.roar_tick)
	return ResourceSaver.save(rules, path)
