extends RefCounted
## Costruisce la scheda e le tredici mosse di una creatura dal suo data.json. I numeri vengono sempre dal JSON;
## effetti, colori e aree senza "hit_shape" gia' presenti nelle risorse si conservano ("rebuild": true li rifa').
##
## "shape" di una mossa descrive cio' che i numeri non dicono:
## adv = pixel percorsi nei tick attivi (adv_air = in aria, se a terra li gestisce l'abilita'), up = impulso
## (avanti, su), box = [da, a, altezza, y] in pixel dal centro del corpo, ring = raggio, shot = [velocita', durata,
## diametro], none = nessuna hitbox, recoil = pixel all'indietro in avvio, fire = palla di fuoco (projectile =
## [avanti, giu', x, altezza]), ma con un hit_shape e' un getto che colpisce da se', quills = [velocita', durata,
## gradi del ventaglio], counter = [attivi, recupero, avanzamento]
## della risposta e answer la sua area. Senza box ne' hit_shape vale l'area predefinita della direzione.

const Files := preload("res://tools/lib/creature_files.gd")
const F := AttackData.Effect
## Mosse Classic: animazione da cui prendono le pose finche' non esiste una clip con il loro nome.
const TECH := {"chain_2": "normal_neutral", "chain_3": "normal_forward", "air_down": "normal_down"}

var creature: CreatureData

var _data: Dictionary
var _rules: Dictionary
var _folder: String


func _init(data: Dictionary, rules: Dictionary) -> void:
	_data = data
	_rules = rules
	_folder = Files.folder(data.id)


## La scheda aggiornata, non ancora salvata; null se quella esistente non si apre.
func build() -> CreatureData:
	var path := _folder + "creature.tres"
	var existed := ResourceLoader.exists(path)
	creature = load(path) if existed else CreatureData.new()
	if creature == null:
		return null
	_fill_card()
	_fill_stats()
	_fill_art(existed)
	for move: Dictionary in _data.moves:
		var slot := String(move.id).replace("backward", "back")
		var fresh := _is_fresh(slot)
		var attack: AttackData = AttackData.new() if fresh else creature.get(slot)
		_fill_attack(attack, move, fresh)
		_place(attack, slot, move.id)
	for move: Dictionary in _data.tech:
		var fresh := _is_fresh(move.id)
		var attack: AttackData = AttackData.new() if fresh else creature.get(move.id)
		_fill_tech(attack, move, fresh)
		_place(attack, move.id, move.id)
	return creature


## Numero di file non salvati.
func save() -> int:
	DirAccess.make_dir_recursive_absolute(_folder + "attacks")
	var failed := 0
	for move: Dictionary in _data.moves + _data.tech:
		var attack: AttackData = creature.get(String(move.id).replace("backward", "back"))
		failed += int(ResourceSaver.save(attack, attack.resource_path) != OK)
	return failed + int(ResourceSaver.save(creature, _folder + "creature.tres") != OK)


func _is_fresh(slot: String) -> bool:
	return creature.get(slot) == null or _data.get("rebuild", false)


## Ogni mossa ha il proprio file, a cui la scheda rimanda.
func _place(attack: AttackData, slot: String, file: String) -> void:
	var path := _folder + "attacks/%s.tres" % file
	if attack.resource_path != path:
		attack.take_over_path(path)
	creature.set(slot, attack)


func _fill_card() -> void:
	creature.id = _data.id
	creature.display_name = String(_data.name).to_upper()
	creature.real_name = _data.get("real", "")
	creature.tagline = _data.get("tagline", creature.tagline)
	creature.sort_order = int(_data.sort_order)
	creature.selectable = _data.get("selectable", true)
	creature.home_stage = _data.get("home_stage", "")
	creature.theme_color = Color(_data.color)
	creature.role = _plain(_data.role)
	creature.passive_name = _data.passive_name
	creature.passive_text = _plain(_data.get("passive", ""))
	creature.rage_text = _plain(_data.get("rage", ""))
	creature.body_boxes = [] as Array[Rect2]
	for sides: Array in _data.get("body_boxes", []):
		creature.body_boxes.append(box(sides))
	var scene: Dictionary = _data.get("rage_scene", {})
	creature.rage_cells = PackedInt32Array(scene.get("cells", []))
	creature.rage_clip = scene.get("clip", "")
	creature.rage_mouth = Vector2(scene.mouth[0], scene.mouth[1]) if scene.has("mouth") else Vector2.ZERO
	creature.rage_zoom = scene.get("size", 1.0)
	creature.roar_pitch = scene.get("pitch", 1.0)


## La grafica gia' assegnata non si tocca; il set animato lo collega animated_set.gd.
func _fill_art(existed: bool) -> void:
	creature.ability = load(_folder + "ability.gd") if ResourceLoader.exists(_folder + "ability.gd") else null
	if ResourceLoader.exists(_folder + "icon.png"):
		creature.icon = load(_folder + "icon.png")
	if creature.sprite_frames == null and ResourceLoader.exists(_folder + "art/frames.tres"):
		creature.sprite_frames = load(_folder + "art/frames.tres")
	if creature.portrait == null and ResourceLoader.exists(_folder + "portrait.png"):
		creature.portrait = load(_folder + "portrait.png")
	if not existed and not _data.has("set"):
		creature.placeholder_art = true
		creature.sprite_origin = Vector2(64, 84)


func _fill_stats() -> void:
	if creature.stats == null:
		creature.stats = CreatureStats.new()
	var stats := creature.stats
	var source: Dictionary = _data.stats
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
	stats.hurtbox_size = Vector2(_data.hurtbox_wh[0], _data.hurtbox_wh[1])
	stats.glide_frames = int(_rules.glide_ticks) if source.get("glides", false) else 0
	if source.get("glides", false):
		stats.glide_fall_speed = _rules.glide_speed
	stats.air_speed = roundf(stats.run_speed * source.get("air_speed_ratio", 0.83))
	stats.max_charges = int(source.get("max_charges", 0))


func _fill_attack(attack: AttackData, move: Dictionary, fresh: bool) -> void:
	var shape: Dictionary = move.get("shape", {})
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
	if fresh:
		attack.animation = move.id
		_default_shape(attack, move)
	_apply_shape(attack, shape, move.get("hit_shape") != null)
	if move.has("hit_shape"):
		_set_hit_shape(attack, move.hit_shape)


func _default_shape(attack: AttackData, move: Dictionary) -> void:
	var w: float = _data.hurtbox_wh[0]
	var h: float = _data.hurtbox_wh[1]
	var special := String(move.id).begins_with("special")
	attack.effect_color = Color(_data.color)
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
	if special and _data.has("element"):
		attack.effect = F[String(_data.element).to_upper()]


func _apply_shape(attack: AttackData, shape: Dictionary, has_area: bool) -> void:
	var w: float = _data.hurtbox_wh[0]
	var h: float = _data.hurtbox_wh[1]
	if shape.has("box"):
		var sides: Array = shape.box
		attack.circular = false
		attack.cone_length = 0.0
		attack.hitbox_size = Vector2(sides[1] - sides[0], sides[2])
		attack.hitbox_offset = Vector2((sides[0] + sides[1]) / 2.0, sides[3])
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
		attack.impulse = Vector2(shape.get("adv_air", shape.adv) * 60.0 / attack.active, 0)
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
		attack.air_uses = 1 if attack.usable_in_air else -1
		if shape.has("steady"):
			# Spinta orizzontale costante nei tick attivi, verticale una volta sola.
			attack.hold_impulse = true
			attack.hold_keeps_fall = true
			attack.stop_after_hold = true
	if shape.has("fire") and has_area:
		attack.projectile = null
	elif shape.has("fire"):
		attack.projectile = _fireball()
		if shape.has("projectile"):
			var path: Array = shape.projectile
			attack.projectile.speed = Vector2(path[0], path[1])
			attack.projectile.spawn_offset = Vector2(path[2], -path[3])
		attack.hitbox_size = Vector2.ZERO
		attack.hitbox_offset = Vector2.ZERO
	if shape.has("quills"):
		attack.projectile = _quills(shape.quills, w)
		attack.hitbox_size = Vector2.ZERO
		attack.hitbox_offset = Vector2.ZERO
	if shape.has("rocks"):
		attack.projectile = _rocks(_data.rocks, w)
		attack.hitbox_size = Vector2.ZERO
		attack.hitbox_offset = Vector2.ZERO
	if shape.has("burrow"):
		attack.burrow_start = shape.burrow[0]
		attack.burrow_end = shape.burrow[1]
		attack.burrow_range = Vector2.ZERO
		if shape.has("crosses"):
			attack.burrow_range = Vector2(_rules.dig_min, _rules.dig_limit)
	if shape.has("shot"):
		var shot := ProjectileData.new()
		shot.speed = Vector2(shape.shot[0], 0)
		shot.lifetime = shape.shot[1]
		shot.size = Vector2.ONE * shape.shot[2]
		# Dalla bocca, se indicata: x e altezza dai piedi.
		shot.spawn_offset = Vector2(shape.shot[3], -shape.shot[4]) if shape.shot.size() > 3 else Vector2(w / 2 + 2, -h * 0.65)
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
static func box(sides: Array) -> Rect2:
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
		var area := box(shape)
		attack.hitbox_size = area.size
		attack.hitbox_offset = area.get_center()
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


func _fill_tech(attack: AttackData, move: Dictionary, fresh: bool) -> void:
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
	if fresh:
		var pose: AttackData = creature.get(TECH[move.id])
		attack.animation = pose.animation
		attack.phase_sprites = pose.phase_sprites
		attack.effect = F.IMPACT if move.id == "chain_3" else F.SLASH
		attack.effect_color = Color(_data.color)
		# "reach" va dal perno in avanti.
		var height: float = _data.hurtbox_wh[1] + 4.0
		attack.hitbox_size = Vector2(move.reach, height)
		attack.hitbox_offset = Vector2(move.reach * 0.5, -height * 0.5)
		if move.id == "air_down":
			# Da 15 px sopra i piedi a 34 px sotto.
			attack.hitbox_size.y = 49.0
			attack.hitbox_offset.y = 9.5
	if move.has("hit_shape"):
		_set_hit_shape(attack, move.hit_shape)


## Il carattere del gioco non ha l'apostrofo tipografico.
func _plain(text: String) -> String:
	return text.replace("\u2019", "'")
