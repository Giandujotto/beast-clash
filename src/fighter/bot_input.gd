class_name BotInput
extends FighterInput
## Avversario dell'allenamento. Preme gli stessi tasti di un giocatore e passa dalle stesse regole:
## niente mosse gratis. Vede il rivale in ritardo, come una persona, e sceglie le mosse dalle misure
## in AttackData, quindi vale per qualunque creatura.

enum Mode { FIGHT, STAND, ATTACK, DODGE, GUARD }
enum Level { EASY, MEDIUM, HARD }

const MODE_NAMES: Array[String] = ["COMBATTE", "FERMO", "ATTACCA", "SCHIVA", "PARA"]
const LEVEL_NAMES: Array[String] = ["FACILE", "MEDIO", "DIFFICILE"]
## Per livello. delay: tick di ritardo su cio' che vede; wait: attesa tra una decisione e l'altra;
## guard: quota di attacchi da cui si difende; chain: quota di catene proseguite; care: quanto spesso
## preferisce la mossa migliore a una qualsiasi; special: peso delle mosse speciali; block: quota di difese con la parata.
const SKILL := [
	{"delay": 26, "wait": Vector2i(35, 75), "guard": 0.12, "chain": 0.3, "care": 0.1, "special": 0.5, "block": 0.5},
	{"delay": 17, "wait": Vector2i(14, 38), "guard": 0.45, "chain": 0.7, "care": 0.45, "special": 0.9, "block": 0.5},
	{"delay": 11, "wait": Vector2i(3, 14), "guard": 0.8, "chain": 0.95, "care": 0.8, "special": 1.1, "block": 0.6},
]
## Chi schiva soltanto vede quasi subito: con riflessi umani le mosse rapide non si potrebbero evitare.
const DODGER := {"delay": 3, "wait": Vector2i(10, 30), "guard": 0.85, "chain": 0.0, "care": 0.0, "special": 0.0, "block": 0.0}
const MEMORY := 32
## Con almeno questi tick davanti conviene uscire subito dal raggio invece di aspettare il colpo.
const HEAD_START := 14
## Margine entro cui un colpo previsto conta come a segno.
const SURE := 5.0
const FAR := 130.0
const SLOTS: Array[StringName] = [&"normal_neutral", &"normal_forward", &"normal_up", &"normal_down", &"normal_back",
	&"special_neutral", &"special_forward", &"special_up", &"special_down", &"special_back"]

var fighter: Fighter
var random := RandomNumberGenerator.new()
## Livello proprio di questo bot; -1 = quello scelto nelle opzioni.
var level_override := -1

## Passi gia' decisi: [tasti, tick].
var _plan: Array[Array] = []
var _keys: Array = []
var _memory: Array[Dictionary] = []
var _wait := 30
var _walk := 0
var _walk_left := 0
var _guarded_attack: AttackData
var _guarded_frame := -1
var _guarded_shot: Projectile
var _chain_seen := 0


func _init(player_index := 1) -> void:
	super(player_index)
	random.randomize()


func poll() -> void:
	_keys = _think()
	super()


func _read(action: StringName) -> bool:
	return action in _keys


func _skill() -> Dictionary:
	# Chi schiva soltanto deve riuscirci abbastanza spesso da essere utile.
	if GameSession.bot_mode == Mode.DODGE:
		return DODGER
	return SKILL[level_override if level_override >= 0 else GameSession.bot_level]


func _think() -> Array:
	if fighter == null or fighter.battle == null or fighter.battle.fighters.size() < 2:
		return []
	var rival := fighter.battle.fighters[1 - player]
	if fighter.battle.freeze == 0:
		_remember(rival)
	if fighter.battle.phase != Battle.Phase.FIGHTING or not fighter.controls_enabled or not rival.is_alive():
		_forget()
		return []
	if GameSession.bot_mode == Mode.STAND or fighter.state in [Fighter.State.HITSTUN, Fighter.State.STUNNED, Fighter.State.GRABBED]:
		_plan.clear()
		_walk_left = 0
		return []
	if GameSession.bot_mode == Mode.GUARD or fighter.guard_stun > 0:
		return [&"guard"] # Finche' il colpo parato lo blocca, tiene la guardia: puo' arrivarne un altro.
	if fighter.state == Fighter.State.ATTACK:
		_follow_through()
	elif _plan.is_empty():
		_chain_seen = 0
		if fighter.is_on_floor():
			_decide(rival)
		else:
			_fly(rival)
	if _plan.is_empty():
		return []
	var current: Array = _plan[0][0]
	_plan[0][1] -= 1
	if _plan[0][1] <= 0:
		_plan.pop_front()
	return current


func _forget() -> void:
	_plan.clear()
	_walk_left = 0
	_wait = random.randi_range(10, 40)
	_guarded_attack = null
	_guarded_shot = null


func _remember(rival: Fighter) -> void:
	_memory.push_front({"attack": rival.runner.attack if rival.state == Fighter.State.ATTACK else null,
		"frame": rival.runner.frame, "at": rival.position, "facing": rival.facing, "busy": rival.state in
		[Fighter.State.ATTACK, Fighter.State.STUNNED, Fighter.State.LAND]})
	if _memory.size() > MEMORY:
		_memory.pop_back()


## Il rivale com'era qualche istante fa.
func _seen() -> Dictionary:
	return _memory[mini(_skill().delay, _memory.size() - 1)]


# --- Decisioni a terra --------------------------------------------------------

func _decide(rival: Fighter) -> void:
	var skill := _skill()
	if GameSession.bot_mode != Mode.ATTACK and _defend(rival, skill):
		return
	if GameSession.bot_mode == Mode.DODGE:
		return
	_wait -= 1
	# Una mossa lenta andata a vuoto e' un invito.
	var opening := _is_open()
	if _wait <= 0 or opening and random.randf() < skill.care * 0.25:
		_wait = random.randi_range(skill.wait.x, skill.wait.y)
		if _strike(rival, skill):
			return
	_step(rival, skill)


func _is_open() -> bool:
	var seen := _seen()
	var attack: AttackData = seen.attack
	return attack != null and seen.frame >= attack.startup + attack.active and attack.recovery - (seen.frame - attack.startup - attack.active) > _skill().delay


## Reagisce una volta sola a ogni attacco o proiettile che lo raggiungerebbe.
func _defend(rival: Fighter, skill: Dictionary) -> bool:
	var seen := _seen()
	var attack: AttackData = seen.attack
	if attack == null:
		_guarded_attack = null
	elif attack != _guarded_attack or seen.frame < _guarded_frame:
		if seen.frame < attack.startup + attack.active and _threatens(attack, seen.at, seen.facing):
			_guarded_attack = attack
			_guarded_frame = seen.frame
			if random.randf() < skill.guard:
				return _evade(rival, attack, attack.grab, attack.startup - seen.frame - skill.delay)
	for shot in fighter.battle.projectiles:
		if shot.shooter == fighter or shot == _guarded_shot or shot is Bolt and shot.velocity == Vector2.ZERO:
			continue
		var gap := fighter.position.x - shot.position.x
		var speed := absf(shot.velocity.x) * (60.0 if shot is Bolt else 1.0)
		if speed > 0.0 and signf(gap) == signf(shot.velocity.x) and absf(gap) / speed < 0.28 and shot.age >= mini(skill.delay, 10):
			_guarded_shot = shot
			if random.randf() < skill.guard:
				return _evade(rival, shot.attack, true, 14)
	return false


func _threatens(attack: AttackData, at: Vector2, facing: int) -> bool:
	if not attack.has_hitbox():
		return false
	var area := _swept(attack, at, facing).grow(8.0)
	return fighter.hurtboxes().any(area.intersects)


## Parata, schivata, contrattacco o salto, secondo cio' che e' disponibile.
## "left" sono i tick che mancano al colpo: la parte sicura della schivata deve coprirlo.
func _evade(rival: Fighter, attack: AttackData, jump_first: bool, left := 0) -> bool:
	var away := &"left" if rival.position.x > fighter.position.x else &"right"
	var toward := &"right" if away == &"left" else &"left"
	for slot: StringName in [&"special_neutral", &"special_down", &"special_back"]:
		var counter: AttackData = fighter.data.get(slot)
		if counter and counter.counter and fighter._can_use(counter) and random.randf() < 0.5:
			_press_move(slot)
			return true
	if _can_guard(attack) and random.randf() < _skill().block:
		_plan = [[[&"guard"], maxi(left, 0) + attack.active + 6]]
		_wait = mini(_wait, 3)
		return true
	var room := absf((fighter.ground_limits.x if away == &"left" else fighter.ground_limits.y) - fighter.position.x)
	if GameSession.dodge_enabled and fighter.dodge_cooldown <= 0 and not (jump_first and random.randf() < 0.6):
		_plan = [[[away if room > 50.0 or random.randf() < 0.3 else toward, &"dodge"], 1]]
		var early := left - fighter.rules.dodge_safe.x - 1
		if early > 0 and left < HEAD_START:
			_plan.push_front([[], early])
	else:
		_plan = [[[&"up", toward if room < 60.0 else away], 2], [[toward if room < 60.0 else away], 12]]
	_wait = mini(_wait, 6)
	return true


## Niente guardia contro prese e ruggiti, ne' se il colpo la romperebbe.
func _can_guard(attack: AttackData) -> bool:
	return not attack.grab and attack.stun_frames <= 0 and fighter.guard_left > attack.damage + 4.0


## Sceglie tra le mosse che arriverebbero a segno adesso. Falso se nessuna arriva.
func _strike(rival: Fighter, skill: Dictionary) -> bool:
	var options: Array[StringName] = []
	var weights: Array[float] = []
	var distance := absf(rival.position.x - fighter.position.x)
	for slot in SLOTS:
		var attack: AttackData = fighter.data.get(slot)
		if attack == null or not fighter._can_use(attack):
			continue
		var weight := 0.0
		if attack.counter:
			continue
		elif attack.projectile:
			var flight := absf(attack.projectile.speed.x) * attack.projectile.lifetime / 60.0
			if attack.projectile.speeds.size() > 0:
				flight = 160.0
			if distance > 60.0 and distance < flight + 30.0:
				weight = 0.5 + attack.damage / 12.0
		elif not attack.has_hitbox():
			# Mosse di preparazione: cariche, mine, scudi. Solo con spazio per farle.
			weight = 1.6 if distance > FAR else 0.5 if distance > 85.0 else 0.0
		elif _reaches(attack, rival):
			weight = attack.damage / sqrt(float(attack.total_frames()))
			if attack == fighter.data.normal_neutral:
				weight *= 2.2 # Apre la catena.
		if String(slot).begins_with("special"):
			weight *= skill.special
		if weight > 0.0:
			options.append(slot)
			weights.append(weight)
	if options.is_empty():
		return _leap(rival, distance)
	var pick := random.rand_weighted(PackedFloat32Array(weights))
	if random.randf() < skill.care:
		pick = weights.find(weights.max())
		if options.size() > 1 and random.randf() < 0.35:
			weights[pick] = 0.0
			pick = weights.find(weights.max())
	_press_move(options[pick])
	return true


## Ogni tanto si avvicina saltando, invece di camminare.
func _leap(rival: Fighter, distance: float) -> bool:
	if distance < 70.0 or distance > 150.0 or random.randf() > 0.18:
		return false
	var toward := &"right" if rival.position.x > fighter.position.x else &"left"
	_plan = [[[&"up", toward], 2], [[toward], 10]]
	return true


func _step(rival: Fighter, skill: Dictionary) -> void:
	var distance := absf(rival.position.x - fighter.position.x)
	var toward := int(signf(rival.position.x - fighter.position.x))
	var touching := (fighter.stats.hurtbox_size.x + rival.stats.hurtbox_size.x) * 0.5 + 6.0
	if _walk_left <= 0:
		_walk_left = random.randi_range(12, 30)
		if distance > touching + 12.0:
			_walk = toward
			# Un livello basso esita; uno alto a volte arretra per far sbagliare.
			if random.randf() < 0.45 - skill.care * 0.35:
				_walk = 0
			elif GameSession.bot_mode == Mode.FIGHT and distance < FAR and random.randf() < 0.18:
				_walk = -toward
			elif distance > FAR:
				# Doppio tocco: poi basta tenere la direzione per correre.
				_plan = [[[_key(toward)], 2], [[], 2], [[_key(toward)], 1]]
				return
		else:
			_walk = -toward if GameSession.bot_mode == Mode.FIGHT and random.randf() < 0.25 else 0
	_walk_left -= 1
	if _walk == toward and distance <= touching:
		_walk = 0
	if _walk != 0:
		_plan = [[[_key(_walk)], 1]]


# --- In aria ------------------------------------------------------------------

func _fly(rival: Fighter) -> void:
	if GameSession.bot_mode == Mode.DODGE:
		return
	var toward := _key(int(signf(rival.position.x - fighter.position.x)))
	if fighter.velocity.y > -60.0:
		var dive := fighter.data.air_down
		if dive and fighter._can_use(dive) and _reaches(dive, rival):
			_plan = [[[&"down", &"normal"], 1]]
			return
		for slot: StringName in [&"normal_neutral", &"normal_forward", &"special_down"]:
			var attack: AttackData = fighter.data.get(slot)
			if fighter._can_use(attack) and attack.has_hitbox() and _reaches(attack, rival) and random.randf() < 0.3:
				_press_move(slot)
				return
	_plan = [[[toward], 1]]


# --- Durante una mossa --------------------------------------------------------

## Prosegue catene e speciali solo dopo aver toccato il rivale.
func _follow_through() -> void:
	if not _plan.is_empty():
		return
	if fighter.is_linking() and fighter.in_contact_window():
		if _chain_seen != fighter.chain_stage:
			_chain_seen = fighter.chain_stage
			if random.randf() < _skill().chain:
				var finish: Array = [&"normal"]
				if fighter.chain_stage == 2 and random.randf() < 0.4:
					finish.append(&"up" if random.randf() < 0.5 else &"down")
				_plan = [[[], random.randi_range(1, 3)], [finish, 1], [[], 1]]
		return
	if fighter.runner.has_hit():
		var keys := fighter.ability.follow_up_keys()
		if not keys.is_empty() and random.randf() < _skill().chain:
			_plan = [[[], 1], [keys, 1], [[], 1]]


# --- Misure -------------------------------------------------------------------

## Tasti di una mossa, con la creatura gia' rivolta al rivale.
func _press_move(slot: StringName) -> void:
	var button := &"special" if String(slot).begins_with("special") else &"normal"
	var keys: Array = [button]
	match String(slot).get_slice("_", 1):
		"up":
			keys.append(&"up")
		"down":
			keys.append(&"down")
		"forward":
			keys.append(_key(fighter.facing))
		"back":
			keys.append(_key(-fighter.facing))
	# Un tick a vuoto: se il pulsante era gia' premuto non conterebbe come nuova pressione.
	_plan = [[[], 1], [keys, 1], [[], 1]]
	if slot == &"normal_forward" and fighter.is_on_floor():
		_plan = [[[], 1], [keys, 1 + random.randi_range(0, 16) * int(random.randf() < 0.35)], [[], 1]]


func _reaches(attack: AttackData, rival: Fighter) -> bool:
	var area := _swept(attack, fighter.position, fighter.facing)
	return rival.hurtboxes().any(func(box: Rect2) -> bool:
		return area.intersects(box) and area.intersection(box).size.x >= minf(SURE, box.size.x * 0.5))


## Area coperta dal colpo, compreso lo spostamento di chi lo fa.
static func _swept(attack: AttackData, at: Vector2, facing: int) -> Rect2:
	var area := attack.hitbox_at(at, facing)
	if attack.burrow_range != Vector2.ZERO:
		return area.merge(Rect2(area.position + Vector2(attack.burrow_range.y * facing, 0), area.size))
	var ticks := attack.active if attack.hold_impulse else mini(attack.active, 5)
	var travel := attack.impulse * Vector2(facing, 1) * ticks / 60.0
	return area.merge(Rect2(area.position + travel, area.size))


static func _key(direction: int) -> StringName:
	return &"left" if direction < 0 else &"right"
