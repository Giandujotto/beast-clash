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
## none = nessuna hitbox. Dove manca box vale la tabella di docs/combat.md.
const FIGHTERS := {
	# Aree e distanze della simulazione di concept/beta; grafica, effetti e suoni li assegna detailed_art.gd.
	# "band" = colpi frontali da 14 px sopra il suolo a 4 sopra il corpo, "both" = un impatto sui due lati.
	"ember_wing": {"ability": "glide", "band": true, "moves": {
		"normal_neutral": {"reach": 45}, "normal_forward": {"adv": 16, "reach": 50}, "normal_up": {"box": [0, 43, 53, -41.5]},
		"normal_down": {"box": [0, 50, 13, -6.5]}, "normal_backward": {"box": [-54, 54, 24, -12], "both": true},
		"special_neutral": {"fire": true}, "special_forward": {"adv": 70, "falls": true, "reach": 41},
		"special_up": {"up": [0, 285], "reach": 46}, "special_down": {"box": [0, 52, 61, 21.5]},
		"special_backward": {"adv": -28, "falls": true, "box": [0, 55, 40, -20]}}},
	"dune_titan": {"ability": "burrow", "band": true, "moves": {
		"normal_neutral": {"reach": 48}, "normal_forward": {"adv": 18, "reach": 55}, "normal_up": {"box": [0, 45, 53, -41.5]},
		"normal_down": {"box": [0, 51, 13, -6.5]}, "normal_backward": {"box": [-58, 58, 24, -12], "both": true},
		"special_neutral": {"ring": 58, "ring_y": -24},
		"special_forward": {"burrow": [4, 40], "burrow_advance": 64.0 * 60 / 36, "reach": 47},
		"special_up": {"up": [0, 260], "reach": 45},
		"special_down": {"burrow": [6, 54], "ring": 46, "ring_y": -17, "outward": true},
		"special_backward": {"box": [-56, 56, 44, -22], "both": true}}},
	"storm_fang": {"ability": "charge", "band": true, "moves": {
		"normal_neutral": {"reach": 45}, "normal_forward": {"adv": 14, "reach": 55}, "normal_up": {"box": [0, 46, 53, -41.5]},
		"normal_down": {"adv": 11, "box": [0, 49, 13, -6.5]}, "normal_backward": {"box": [-54, 54, 24, -12], "both": true},
		"special_neutral": {"none": true, "gain": true}, "special_forward": {"adv": 56, "falls": true, "reach": 49},
		"special_up": {"up": [0, 265], "leap": 65.0 * 7 / 60, "steady": true, "reach": 45},
		"special_down": {"box": [-40, 40, 24, -12], "outward": true},
		"special_backward": {"adv": -24, "falls": true, "box": [-59, 59, 35, -17.5], "both": true}}},
	"abyss_leviathan": {"ability": "pools", "tag": "Signore delle maree", "element": F.LIGHTNING, "moves": {
		"normal_forward": {"box": [14, 52, 16, -14]}, "normal_down": {"adv": 14},
		"special_neutral": {"shot": [180, 30, 14]}, "special_forward": {"adv": 62},
		"special_up": {"up": [0, 250]}, "special_down": {"ring": 38, "outward": true},
		"special_backward": {"box": [-48, 0, 20, -13]}}},
	"savage_rex": {"ability": "frenzy", "tag": "Pressione a terra", "element": F.NONE, "band": true, "moves": {
		"normal_neutral": {"reach": 45}, "normal_forward": {"adv": 20, "reach": 49},
		"normal_up": {"box": [0, 39, 53, -41.5]}, "normal_down": {"adv": 16, "box": [0, 48, 13, -6.5]},
		"normal_backward": {"box": [-53, 53, 24, -12], "outward": true},
		"special_neutral": {"ring": 48, "ring_y": -24, "outward": true, "plain": true},
		"special_forward": {"adv": 96, "falls": true, "reach": 35},
		"special_up": {"up": [0, 248], "leap": 94.0 * 7 / 60, "steady": true, "reach": 43},
		"special_down": {"ring": 42, "outward": true, "plain": true}, "special_backward": {"rocks": true}}},
	"blast_fist": {"ability": "capsules", "charges": 2, "tag": "Pugile esplosivo", "element": F.FIRE, "moves": {
		"normal_forward": {"adv": 12}, "special_neutral": {"none": true, "gain": true},
		"special_forward": {"adv": 32}, "special_up": {"up": [0, 258]}, "special_down": {"none": true},
		"special_backward": {"adv": 20}}},
	"shadow_razor": {"ability": "counter", "tag": "Lama notturna", "element": F.SLASH, "moves": {
		"normal_forward": {"adv": 18}, "normal_down": {"adv": 24},
		"special_neutral": {"shot": [260, 32, 14]}, "special_forward": {"adv": 62},
		"special_up": {"up": [0, 274]}, "special_down": {"none": true, "counter": [4, 12, 24]},
		"special_backward": {"adv": 20}}},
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
	_fill_stats(creature, entry, look, existed)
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
		var fresh := attack == null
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
		var error := _import_tech(creature, move, entry)
		if error != OK:
			return error
	return ResourceSaver.save(creature, path)


func _fill_stats(creature: CreatureData, entry: Dictionary, look: Dictionary, existed: bool) -> void:
	if creature.stats == null:
		creature.stats = CreatureStats.new()
	var stats := creature.stats
	var source: Dictionary = entry.stats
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
	if not existed:
		stats.air_speed = roundf(stats.run_speed * 0.83)
		stats.max_charges = look.get("charges", 0)


func _fill_attack(attack: AttackData, move: Dictionary, shape: Dictionary, entry: Dictionary,
		look: Dictionary, fresh: bool) -> void:
	attack.slot = move.id
	attack.display_name = move.name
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
	if shape.has("reach"):
		_set_band(attack, shape.reach, h)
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
		if entry.id != "dune_titan" and not shape.has("plain"):
			attack.effect = F.SHOCKWAVE
	if shape.has("none"):
		attack.hitbox_size = Vector2.ZERO
		attack.hitbox_offset = Vector2.ZERO
		attack.effect = F.NONE
	attack.grants_charge = shape.get("gain", attack.grants_charge)
	attack.outward = shape.get("outward", false)
	if shape.has("both"):
		# Il verso lo decide la posizione del bersaglio: l'angolo va contato in avanti.
		attack.outward = true
		if attack.launch_angle > 120.0:
			attack.launch_angle = 180.0 - attack.launch_angle
	attack.area_blast = shape.get("area", false)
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
	if shape.has("rocks"):
		attack.projectile = _rocks(entry.rocks, w)
		attack.hitbox_size = Vector2.ZERO
		attack.hitbox_offset = Vector2.ZERO
	if shape.has("burrow"):
		attack.burrow_start = shape.burrow[0]
		attack.burrow_end = shape.burrow[1]
		attack.burrow_advance = shape.get("burrow_advance", 0.0)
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
		answer.impulse = Vector2(shape.counter[2] * 60.0 / shape.counter[0], 0)
		answer.impulse_frame = 1
		answer.hold_impulse = true
		answer.stop_after_hold = true
		attack.counter = answer


## Colpo frontale: dal perno in avanti, sopra la testa di chi e' sottoterra.
func _set_band(attack: AttackData, reach: float, body: float) -> void:
	attack.circular = false
	attack.hitbox_size = Vector2(reach, body + 4.0 - 14.0)
	attack.hitbox_offset = Vector2(reach * 0.5, -(body + 4.0 + 14.0) * 0.5)


func _fireball() -> ProjectileData:
	var ball := ProjectileData.new()
	ball.speed = Vector2(200, 0)
	ball.lifetime = 54
	ball.size = Vector2(14, 14)
	ball.spawn_offset = Vector2(42, -26)
	ball.single_hit = true
	return ball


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
	rules.round_hp = source.round_hp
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


func _import_tech(creature: CreatureData, move: Dictionary, entry: Dictionary) -> Error:
	var path := "res://resources/attacks/%s/%s.tres" % [entry.id, move.id]
	var attack: AttackData = creature.get(move.id)
	var fresh := attack == null
	if fresh:
		attack = AttackData.new()
	attack.slot = move.id
	attack.display_name = move.name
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
	if FIGHTERS[entry.id].has("band"):
		if move.id == "air_down":
			attack.hitbox_size.x = move.reach
			attack.hitbox_offset.x = move.reach * 0.5
		else:
			_set_band(attack, move.reach, entry.hurtbox_wh[1])
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var error := ResourceSaver.save(attack, path)
	if error == OK:
		attack.take_over_path(path)
		creature.set(move.id, attack)
	return error
