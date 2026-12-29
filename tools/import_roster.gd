extends SceneTree
## Converte concept/classic/data (roster.json e rules.json) in risorse tipizzate. I numeri vengono sempre dal JSON;
## qui ci sono solo forme, distanze e abilita' descritte a parole nelle schede.
## Uso: godot --headless --script res://tools/import_roster.gd
## Rieseguirlo aggiorna i valori e conserva effetti e grafica gia' assegnati.

const ROSTER := "res://concept/classic/data/roster.json"
const F := AttackData.Effect
const RULES := "res://concept/classic/data/rules.json"
## Mosse Classic: animazione da cui prendono le pose finche' non esiste una clip con il loro nome.
const TECH := {"chain_2": "normal_neutral", "chain_3": "normal_forward", "air_down": "normal_down"}
## Creature con risorse nate prima del kit: si aggiornano senza rifare hitbox ed effetti.
const TITAN := "res://creatures/dune_titan/creature.tres"

## Chiavi: adv = pixel percorsi nei tick attivi, up = impulso (avanti, su), box = [da, a, altezza, y]
## in pixel dal centro del corpo, ring = raggio, shot = [velocita', durata, diametro],
## none = nessuna hitbox, recoil = pixel all'indietro in avvio, quills = [velocita', durata, gradi del ventaglio],
## answer = area della risposta di un contrattacco. Dove manca box vale la tabella di docs/combat.md.
const FIGHTERS := {
	# Le aree di queste quattro stanno in "hit_shape"; grafica, effetti e suoni li assegna detailed_art.gd.
	"ember_wing": {"ability": "glide", "moves": {
		"normal_forward": {"adv": 16}, "special_neutral": {"fire": true}, "special_forward": {"adv": 70, "falls": true},
		"special_up": {"up": [0, 285]}, "special_backward": {"adv": -28, "falls": true}}},
	"dune_titan": {"ability": "burrow", "air": 0.76, "moves": {
		"normal_forward": {"adv": 18}, "special_forward": {"burrow": [4, 40], "crosses": true},
		"special_up": {"up": [0, 260]}, "special_down": {"burrow": [6, 54]}}},
	"storm_fang": {"ability": "charge", "charges": 3, "moves": {
		"normal_forward": {"adv": 14}, "normal_down": {"adv": 11}, "special_neutral": {"gain": false},
		"special_forward": {"adv": 56, "falls": true},
		"special_up": {"up": [0, 265], "leap": 65.0 * 7 / 60, "steady": true},
		"normal_backward": {"turned": [5, 20]}, "special_backward": {"adv": -24, "falls": true}}},
	"abyss_leviathan": {"ability": "pools", "tag": "Signore delle maree", "element": F.LIGHTNING, "moves": {
		"normal_forward": {"box": [14, 52, 16, -14]}, "normal_down": {"adv": 14},
		"special_neutral": {"shot": [180, 30, 14]}, "special_forward": {"adv": 62},
		"special_up": {"up": [0, 250]}, "special_down": {"ring": 38, "outward": true},
		"special_backward": {"box": [-48, 0, 20, -13]}}},
	"savage_rex": {"ability": "frenzy", "tag": "Pressione a terra", "element": F.NONE, "moves": {
		"normal_forward": {"adv": 20}, "normal_down": {"adv": 16}, "special_forward": {"adv": 96, "falls": true},
		"special_up": {"up": [0, 248], "leap": 94.0 * 7 / 60, "steady": true}, "special_backward": {"rocks": true}}},
	"blast_fist": {"ability": "capsules", "charges": 2, "tag": "Pugile esplosivo", "element": F.FIRE, "moves": {
		"normal_forward": {"adv": 12}, "special_neutral": {"none": true, "gain": true},
		"special_forward": {"adv": 32}, "special_up": {"up": [0, 258]}, "special_down": {"none": true},
		"special_backward": {"adv": 20}}},
	# "clean": le mosse si riscrivono da zero, senza resti della versione precedente.
	"shadow_razor": {"ability": "counter", "tag": "Lama notturna", "element": F.SLASH, "clean": true, "moves": {
		"normal_forward": {"adv": 18}, "normal_down": {"adv": 24}, "normal_backward": {"adv": -16},
		"special_neutral": {"quills": [260, 32, 10]}, "special_forward": {"adv": 70, "falls": true, "recoil": 14},
		"special_up": {"up": [0, 274]},
		"special_backward": {"none": true, "counter": [5, 15, 24], "answer": [2, 66, 4, 46]}}},
	"inferno_blade": {"ability": "temper", "charges": 2, "tag": "Mantide di ossidiana", "element": F.FIRE, "moves": {
		"normal_forward": {"box": [12, 56, 16, -20]}, "normal_down": {"box": [0, 62, 12, -6]},
		"special_neutral": {"none": true, "gain": true}, "special_forward": {"adv": 20, "box": [0, 70, 24, -20]},
		"special_up": {"up": [0, 250]}, "special_down": {"box": [25, 51, 56, -28]},
		"special_backward": {"box": [-48, 0, 56, -26]}}},
	"thunder_ape": {"ability": "grab", "tag": "Braccia a molla", "element": F.LIGHTNING, "moves": {
		"normal_forward": {"adv": 18}, "special_neutral": {"box": [0, 54, 28, -20]},
		"special_forward": {"adv": 24, "box": [0, 34, 34, -19], "grab": true},
		"special_up": {"up": [0, 262]}, "special_down": {"box": [0, 28, 34, -19], "grab": true},
		"special_backward": {"adv": -34}}},
	"bubble_spirit": {"ability": "foam", "tag": "Rana delle bolle", "element": F.ORB, "moves": {
		"normal_forward": {"adv": 16}, "normal_down": {"adv": 30},
		"special_neutral": {"shot": [95, 85, 24]}, "special_forward": {"adv": 52},
		"special_up": {"up": [0, 276]}, "special_down": {"none": true},
		"special_backward": {"box": [-40, 0, 28, -15]}}},
	"spike_tyrant": {"ability": "spines", "charges": 3, "tag": "Fortezza di basalto", "element": F.SPIKES, "moves": {
		"normal_forward": {"adv": 18}, "special_neutral": {"shot": [210, 46, 14]},
		"special_forward": {"adv": 58}, "special_up": {"up": [0, 246]},
		"special_down": {"ring": 46, "outward": true}, "special_backward": {"adv": -22}}},
	"plague_eclipse": {"ability": "eclipse", "tag": "Falena lunare", "element": F.ORB, "moves": {
		"special_neutral": {"shot": [155, 62, 14]}, "special_forward": {"adv": 52},
		"special_up": {"up": [0, 272]}, "special_down": {"none": true},
		"special_backward": {"adv": -32}}},
	"gale_crown": {"ability": "sail", "tag": "Corona dei venti", "element": F.WIND, "moves": {
		"normal_forward": {"adv": 14}, "normal_down": {"box": [0, 50, 12, -6]},
		"special_neutral": {"shot": [180, 58, 18]}, "special_forward": {"box": [0, 68, 32, -16]},
		"special_up": {"up": [0, 278], "active_gravity": 0.5}, "special_down": {"none": true},
		"special_backward": {"box": [-54, 0, 26, -15]}}},
	"solar_ram": {"ability": "furnace", "charges": 3, "tag": "Fornace a meridiana", "element": F.FIRE, "moves": {
		"normal_forward": {"adv": 18}, "special_neutral": {"none": true, "gain": true},
		"special_forward": {"adv": 60}, "special_up": {"up": [0, 256]},
		"special_down": {"ring": 74, "outward": true, "area": true},
		"special_backward": {"adv": 24, "box": [-42, 0, 22, -18]}}},
}
## Ordine nella selezione: prima le creature gia' presenti, poi i gruppi del kit.
const ORDER := ["dune_titan", "ember_wing", "storm_fang", "gale_crown", "solar_ram", "savage_rex",
	"shadow_razor", "thunder_ape", "abyss_leviathan", "bubble_spirit", "blast_fist", "inferno_blade",
	"spike_tyrant", "plague_eclipse"]


func _initialize() -> void:
	var failed := int(_import_rules() != OK)
	for entry: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(ROSTER)):
		if not FIGHTERS.has(entry.id):
			printerr("Scheda sconosciuta: ", entry.id)
			failed += 1
			continue
		var error := _import(entry, FIGHTERS[entry.id])
		if error != OK:
			printerr("%s: %s" % [entry.id, error_string(error)])
			failed += 1
	print("%d combattenti importati, %d errori" % [FIGHTERS.size() - failed, failed])
	quit(1 if failed else 0)


func _import(entry: Dictionary, look: Dictionary) -> Error:
	var id: String = entry.id
	var path := TITAN if id == "dune_titan" else "res://resources/creatures/%s.tres" % id
	var existed := ResourceLoader.exists(path)
	var creature: CreatureData = load(path) if existed else CreatureData.new()
	creature.id = id
	creature.display_name = String(entry.name).to_upper()
	creature.sort_order = 4 + ORDER.find(id)
	creature.theme_color = Color(entry.color)
	creature.ability = load("res://src/abilities/%s_ability.gd" % look.ability)
	if look.has("tag"):
		creature.tagline = look.tag
	_fill_stats(creature, entry, look)
	creature.real_name = entry.get("real", "")
	creature.role = _plain(entry.role)
	creature.passive_name = entry.ability
	creature.passive_text = _plain(entry.get("passive", ""))
	creature.rage_text = _plain(entry.get("rage", ""))
	creature.body_boxes = [] as Array[Rect2]
	for box: Array in entry.get("body_boxes", []):
		creature.body_boxes.append(_box(box))
	var folder := "res://creatures/dune_titan" if id == "dune_titan" else "res://assets/creatures/%s" % id
	# La grafica gia' assegnata non si tocca.
	if creature.sprite_frames == null and ResourceLoader.exists(folder + "/sprite_frames.tres"):
		creature.sprite_frames = load(folder + "/sprite_frames.tres")
	if creature.portrait == null and ResourceLoader.exists(folder + "/portrait.png"):
		creature.portrait = load(folder + "/portrait.png")
	if FileAccess.file_exists(folder + "/definitivo.txt"):
		creature.placeholder_art = false
	elif look.has("element") and not existed:
		creature.placeholder_art = true
		creature.sprite_origin = Vector2(64, 84)
	for move: Dictionary in entry.moves:
		var slot: String = String(move.id).replace("backward", "back")
		var attack_path := "res://resources/attacks/%s/%s.tres" % [id, move.id]
		var attack: AttackData = creature.get(slot)
		var fresh: bool = attack == null or look.get("clean", false)
		if fresh:
			attack = AttackData.new()
		_fill_attack(attack, move, (look.get("moves", {}) as Dictionary).get(move.id, {}), entry, look, fresh)
		if id != "dune_titan":
			DirAccess.make_dir_recursive_absolute(attack_path.get_base_dir())
			var error := ResourceSaver.save(attack, attack_path)
			if error != OK:
				return error
			attack.take_over_path(attack_path)
		creature.set(slot, attack)
	for move: Dictionary in entry.tech:
		var error := _import_tech(creature, move, entry, look.get("clean", false))
		if error != OK:
			return error
	return ResourceSaver.save(creature, path)


func _fill_stats(creature: CreatureData, entry: Dictionary, look: Dictionary) -> void:
	if creature.stats == null:
		creature.stats = CreatureStats.new()
	var stats := creature.stats
	var source: Dictionary = entry.stats
	stats.max_hp = source.hp
	stats.weight = source.weight
	stats.walk_speed = source.move_speed
	stats.run_speed = source.run_speed
	stats.acceleration = source.acceleration
	stats.deceleration = source.deceleration
	stats.jump_force = source.jump_force
	stats.air_jump_force = source.jump_force
	stats.gravity = source.gravity
	stats.max_fall_speed = source.max_fall_speed
	stats.air_control = source.air_control
	stats.max_jumps = int(source.max_jumps)
	stats.hurtbox_size = Vector2(entry.hurtbox_wh[0], entry.hurtbox_wh[1])
	stats.knockback_taken = 1.0 # Conta solo il peso.
	stats.restore_air_on_hit = false
	if look.ability == "glide":
		var rules: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RULES))
		stats.glide_frames = int(rules.glide_ticks)
		stats.glide_fall_speed = rules.glide_speed
	stats.air_speed = roundf(stats.run_speed * look.get("air", 0.83))
	stats.max_charges = look.get("charges", 0)


func _fill_attack(attack: AttackData, move: Dictionary, shape: Dictionary, entry: Dictionary,
		look: Dictionary, fresh: bool) -> void:
	attack.slot = move.id
	attack.display_name = _plain(move.name)
	attack.damage = move.damage
	attack.startup = int(move.startup)
	attack.active = int(move.active)
	attack.recovery = int(move.recovery)
	attack.launch_angle = move.angle_deg if move.angle_deg != null else 0.0
	attack.launch_multiplier = move.kb
	attack.cooldown = int(move.cooldown)
	attack.cooldown_from_active = true
	attack.usable_on_ground = "T" in move.use
	attack.usable_in_air = "A" in move.use
	# Solo la fiammata di Ember Wing si spegne toccando terra; le altre mosse proseguono.
	attack.landing_continues = not attack.landing_keeps_recovery
	if fresh:
		attack.animation = move.id
		_default_shape(attack, move, entry, look)
	if entry.id == "dune_titan":
		attack.multi_hit_interval = 0
		if shape.has("burrow") or shape.has("up"):
			attack.impulse = Vector2.ZERO
			attack.hold_impulse = false
			attack.burrow_speed = 0.0
			attack.burrow_start = 0
			attack.burrow_end = 0
	_apply_shape(attack, shape, entry)
	if move.has("hit_shape"):
		_set_hit_shape(attack, move.hit_shape)


func _default_shape(attack: AttackData, move: Dictionary, entry: Dictionary, look: Dictionary) -> void:
	var w: float = entry.hurtbox_wh[0]
	var h: float = entry.hurtbox_wh[1]
	var special := String(move.id).begins_with("special")
	attack.effect_color = Color(entry.color)
	match String(move.id).get_slice("_", 1):
		"neutral":
			attack.hitbox_offset = Vector2(w / 2 + 5, -h / 2)
			attack.hitbox_size = Vector2(22, 16)
			attack.effect = F.BITE
		"forward":
			attack.hitbox_offset = Vector2(w / 2 + 10, -h / 2)
			attack.hitbox_size = Vector2(32, 20)
			attack.effect = F.IMPACT
		"up":
			attack.hitbox_offset = Vector2(6, -h - 4)
			attack.hitbox_size = Vector2(30, 24)
			attack.effect = F.SLASH
		"down":
			attack.hitbox_offset = Vector2(w / 2, -6)
			attack.hitbox_size = Vector2(36, 12)
			attack.effect = F.SLASH
		"backward":
			attack.hitbox_offset = Vector2(-w / 2 - 8, -h / 2)
			attack.hitbox_size = Vector2(30, 18)
			attack.effect = F.SLASH
	if special:
		attack.effect = look.element


func _apply_shape(attack: AttackData, shape: Dictionary, entry: Dictionary) -> void:
	var w: float = entry.hurtbox_wh[0]
	var h: float = entry.hurtbox_wh[1]
	if shape.has("box"):
		var box: Array = shape.box
		attack.circular = false
		attack.cone_length = 0.0
		attack.hitbox_size = Vector2(box[1] - box[0], box[2])
		attack.hitbox_offset = Vector2((box[0] + box[1]) / 2.0, box[3])
	if shape.has("ring"):
		attack.circular = true
		attack.hitbox_size = Vector2.ONE * shape.ring * 2.0
		attack.hitbox_offset = Vector2(0, shape.get("ring_y", -h / 2))
		attack.effect = F.SHOCKWAVE
	if shape.has("none"):
		attack.hitbox_size = Vector2.ZERO
		attack.hitbox_offset = Vector2.ZERO
		attack.effect = F.NONE
	attack.grants_charge = shape.get("gain", attack.grants_charge)
	attack.outward = shape.get("outward", false)
	var turned: Array = shape.get("turned", [0, 0])
	attack.turned = Vector2i(turned[0], turned[1])
	attack.area_blast = shape.get("area", false)
	attack.recoil = shape.get("recoil", 0.0)
	attack.grab = shape.get("grab", false)
	attack.active_gravity_scale = shape.get("active_gravity", 1.0)
	if shape.has("adv"):
		attack.impulse = Vector2(shape.adv * 60.0 / attack.active, 0)
		attack.impulse_frame = attack.startup
		attack.hold_impulse = true
		attack.stop_after_hold = true
		# Solo gli scatti speciali sospendono la caduta.
		attack.hold_keeps_fall = shape.get("falls", false) or String(attack.slot).begins_with("normal")
	if shape.has("up"):
		attack.impulse = Vector2(shape.up[0], -shape.up[1])
		if shape.has("leap"):
			# Pixel percorsi nei tick attivi, qualunque sia la loro durata.
			attack.impulse.x = shape.leap * 60.0 / attack.active
		attack.impulse_frame = attack.startup
		attack.air_uses = 1
		if shape.has("steady"):
			# Spinta orizzontale costante nei tick attivi, verticale una volta sola.
			attack.hold_impulse = true
			attack.hold_keeps_fall = true
			attack.stop_after_hold = true
	if shape.has("fire"):
		attack.projectile = _fireball()
		attack.hitbox_size = Vector2.ZERO
		attack.hitbox_offset = Vector2.ZERO
	if shape.has("quills"):
		attack.projectile = _quills(shape.quills, w)
		attack.hitbox_size = Vector2.ZERO
		attack.hitbox_offset = Vector2.ZERO
	if shape.has("rocks"):
		attack.projectile = _rocks(entry.rocks, w)
		attack.hitbox_size = Vector2.ZERO
		attack.hitbox_offset = Vector2.ZERO
	if shape.has("burrow"):
		attack.burrow_start = shape.burrow[0]
		attack.burrow_end = shape.burrow[1]
		attack.burrow_range = Vector2.ZERO
		if shape.has("crosses"):
			var rules: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RULES))
			attack.burrow_range = Vector2(rules.dig_min, rules.dig_limit)
	if shape.has("shot"):
		var shot := ProjectileData.new()
		shot.speed = Vector2(shape.shot[0], 0)
		shot.lifetime = shape.shot[1]
		shot.size = Vector2.ONE * shape.shot[2]
		shot.spawn_offset = Vector2(w / 2 + 2, -h * 0.65)
		attack.projectile = shot
		if attack.effect in [F.WIND, F.LIGHTNING, F.SPIKES, F.SLASH]:
			attack.effect = F.ORB
	if shape.has("counter"):
		var answer := attack.duplicate() as AttackData
		answer.counter = null
		answer.slot = &"counter"
		answer.display_name = attack.display_name + ": risposta"
		answer.startup = 1
		answer.active = shape.counter[0]
		answer.recovery = shape.counter[1]
		answer.cooldown = 0
		answer.hitbox_size = Vector2(36, 22)
		answer.hitbox_offset = Vector2(w / 2 + 8, -h / 2)
		answer.effect = F.SLASH
		if shape.has("answer"):
			_set_hit_shape(answer, shape.answer)
		answer.impulse = Vector2(shape.counter[2] * 60.0 / shape.counter[0], 0)
		answer.impulse_frame = 1
		answer.hold_impulse = true
		answer.stop_after_hold = true
		attack.counter = answer


## Dai dati [sinistra, destra, basso, alto] al rettangolo, con le altezze negative di Godot.
func _box(sides: Array) -> Rect2:
	return Rect2(sides[0], -sides[3], sides[1] - sides[0], sides[3] - sides[2])


## Area del colpo rispetto ai piedi: quattro numeri = rettangolo, tre = cerchio (x, altezza, raggio), null = nessuna.
func _set_hit_shape(attack: AttackData, shape: Variant) -> void:
	attack.cone_length = 0.0
	attack.circular = shape != null and shape.size() == 3
	attack.hitbox_size = Vector2.ZERO
	attack.hitbox_offset = Vector2.ZERO
	if shape == null:
		return
	if attack.circular:
		attack.hitbox_size = Vector2.ONE * shape[2] * 2.0
		attack.hitbox_offset = Vector2(shape[0], -shape[1])
	else:
		var box := _box(shape)
		attack.hitbox_size = box.size
		attack.hitbox_offset = box.get_center()
	# Il verso lo decide la posizione del bersaglio: l'angolo va contato in avanti.
	attack.outward = true
	if attack.launch_angle > 120.0:
		attack.launch_angle = 180.0 - attack.launch_angle


func _fireball() -> ProjectileData:
	var ball := ProjectileData.new()
	ball.speed = Vector2(200, 0)
	ball.lifetime = 54
	ball.size = Vector2(14, 14)
	ball.spawn_offset = Vector2(42, -26)
	ball.single_hit = true
	return ball


## Tre aculei a ventaglio che contano come un colpo solo.
func _quills(source: Array, width: float) -> ProjectileData:
	var quills := ProjectileData.new()
	for side: int in [-1, 0, 1]:
		quills.speeds.append(Vector2(source[0], 0).rotated(deg_to_rad(source[2] * side)))
	quills.speed = Vector2(source[0], 0)
	quills.lifetime = int(source[1])
	quills.size = Vector2(8, 8)
	quills.spawn_offset = Vector2(width / 2 + 6, -26)
	quills.single_hit = true
	return quills


## Nei dati le velocita' verticali sono positive verso l'alto.
func _rocks(source: Dictionary, width: float) -> ProjectileData:
	var rocks := ProjectileData.new()
	for i in source.vx.size():
		rocks.speeds.append(Vector2(source.vx[i], -source.vy[i]))
	rocks.gravity = source.gravity
	rocks.lifetime = int(source.ttl)
	rocks.size = Vector2.ONE * source.radius * 2.0
	rocks.spawn_offset = Vector2(width / 2 + 6, -16)
	rocks.single_hit = true
	return rocks


func _import_rules() -> Error:
	var path := "res://resources/classic_rules.tres"
	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RULES))
	var rules: ClassicRules = load(path) if ResourceLoader.exists(path) else ClassicRules.new()
	rules.frenzy_hp = source.frenzy_hp
	rules.buried_box = _box(source.buried_box)
	rules.electric_charges = int(source.electric.charges)
	rules.electric_ticks = int(source.electric.ticks)
	rules.electric_speed = source.electric.speed
	rules.electric_echo = int(source.electric.echo_delay)
	rules.electric_mark = int(source.electric.mark_ticks)
	rules.wins = int(source.wins)
	rules.starting_gap = source.starting_gap
	rules.hitstop = int(source.hitstop)
	rules.chain_window = int(source.chain.window)
	rules.chain_hitstun = int(source.chain.hitstun)
	rules.chain_min_reach = source.chain.min_reach
	rules.chain_advance = source.chain.advance
	rules.chain_break_gap = int(source.chain.break_gap)
	rules.charge_threshold = int(source.charge.threshold)
	rules.charge_max = int(source.charge.max_ticks)
	rules.charge_multiplier = source.charge.multiplier
	rules.charge_extra_recovery = int(source.charge.extra_recovery)
	rules.dodge_enabled = source.dodge.enabled
	rules.dodge_length = source.dodge.length
	rules.dodge_duration = int(source.dodge.duration)
	rules.dodge_safe = Vector2i(int(source.dodge.iframes[0]), int(source.dodge.iframes[1]))
	rules.dodge_cooldown = int(source.dodge.cooldown)
	rules.rage_hp_ratio = source.rage_hp_ratio
	rules.rage_ticks = int(source.rage_ticks)
	rules.cut_ticks = int(source.cut_ticks)
	rules.roar_tick = int(source.roar_tick)
	return ResourceSaver.save(rules, path)


func _import_tech(creature: CreatureData, move: Dictionary, entry: Dictionary, clean: bool) -> Error:
	var path := "res://resources/attacks/%s/%s.tres" % [entry.id, move.id]
	var attack: AttackData = creature.get(move.id)
	var fresh := attack == null or clean
	if fresh:
		attack = AttackData.new()
	attack.slot = move.id
	attack.display_name = _plain(move.name)
	attack.damage = move.damage
	attack.startup = int(move.startup)
	attack.active = int(move.active)
	attack.recovery = int(move.recovery)
	attack.launch_angle = move.angle_deg
	attack.launch_multiplier = move.kb
	attack.cooldown = int(move.cooldown)
	attack.cooldown_from_active = true
	attack.usable_on_ground = "T" in move.use
	attack.usable_in_air = "A" in move.use
	attack.landing_keeps_recovery = true
	if fresh:
		var pose: AttackData = creature.get(TECH[move.id])
		attack.animation = pose.animation
		attack.phase_sprites = pose.phase_sprites
		attack.effect = F.IMPACT if move.id == "chain_3" else F.SLASH
		attack.effect_color = Color(entry.color)
		# "reach" va dal perno in avanti.
		var height: float = entry.hurtbox_wh[1] + 4.0
		attack.hitbox_size = Vector2(move.reach, height)
		attack.hitbox_offset = Vector2(move.reach * 0.5, -height * 0.5)
		if move.id == "air_down":
			# Da 15 px sopra i piedi a 34 px sotto.
			attack.hitbox_size.y = 49.0
			attack.hitbox_offset.y = 9.5
	if move.has("hit_shape"):
		_set_hit_shape(attack, move.hit_shape)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var error := ResourceSaver.save(attack, path)
	if error == OK:
		attack.take_over_path(path)
		creature.set(move.id, attack)
	return error


## Il carattere del gioco non ha l'apostrofo tipografico.
func _plain(text: String) -> String:
	return text.replace("\u2019", "'")
