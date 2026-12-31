extends Node
## Esegue tutti i test_* e termina con codice 1 se qualcosa fallisce.
## Uso: godot --headless res://tests/test_runner.tscn [-- filtro ...]
## Con uno o piu' filtri esegue solo i test che li contengono nel nome.

const BATTLE := preload("res://scenes/battle.tscn")
const LEFT := &"left"
const RIGHT := &"right"
const UP := &"up"
const DOWN := &"down"
const A := &"normal"
const B := &"special"
const JUMP := &"up"
const GUARD := &"guard"
const DODGE := &"dodge"

var _failures := 0
var _checks := 0
var _battle: Battle
var _p1: ScriptedInput
var _p2: ScriptedInput
var _started := false
var _shared_rules: ClassicRules = GameSession.CLASSIC_RULES
var _hitstop_growth := _shared_rules.hitstop_per_damage
var _front_share := _shared_rules.front_share
var _finish_push := _shared_rules.chain_finish_push
## Le prove di combattimento usano l'arena predefinita, corta nella modalita' precedente; quelle delle arene la cambiano.
var _stage := GameSession.DEFAULT_STAGE
var _stage_width := 640
## Falso = regole di espulsione precedenti, ancora coperte dai loro test.
var _classic := false


func _physics_process(_delta: float) -> void:
	# move_and_slide va chiamato dentro un frame fisico: ogni test gira per intero in uno.
	if _started:
		return
	_started = true
	InputConfig.config_path = "user://test_controls.cfg"
	ScreenMode.config_path = "user://test_options.cfg"
	InputConfig.reset_to_defaults(false)
	for method in get_method_list():
		var test: String = method.name
		if test.begins_with("test_") and _selected(test):
			var before := _failures
			_classic = test.begins_with("test_classic")
			_stage = GameSession.DEFAULT_STAGE
			_stage_width = 640 if _classic else 374
			GameSession.classic = _classic
			# I test che non parlano di Rage usano danni alti: la scena li fermerebbe.
			GameSession.rage_enabled = false
			GameSession.training = false
			GameSession.endless_life = false
			# Le simulazioni di confronto non hanno pausa variabile, ingombro del muso ne' spinta di fine catena.
			var compared := "reference" in test
			_shared_rules.hitstop_per_damage = 0.0 if compared else _hitstop_growth
			_shared_rules.front_share = 0.0 if compared else _front_share
			_shared_rules.chain_finish_push = 0.0 if compared else _finish_push
			await call(test)
			print("%s %s" % ["ok  " if _failures == before else "FAIL", test])
			if _battle:
				_battle.queue_free()
				_battle = null
			await get_tree().physics_frame
	print("%d controlli, %d falliti" % [_checks, _failures])
	get_tree().quit(1 if _failures else 0)


func _selected(test: String) -> bool:
	var filters := OS.get_cmdline_user_args()
	return filters.is_empty() or Array(filters).any(func(text: String) -> bool: return text in test)


func check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("   x ", message)


## Creature del gioco, oppure avversari di prova conservati solo per i test.
func _creature(id: StringName) -> CreatureData:
	var found := CreatureRegistry.find(id)
	return found if found else load("res://tests/avversari/%s/creature.tres" % id) as CreatureData


func start(p1 := &"pyrax", p2 := &"gorhorn", lives := 3) -> void:
	if _battle:
		_battle.free()
	GameSession.creatures = [_creature(p1), _creature(p2)] as Array[CreatureData]
	GameSession.starting_lives = lives
	GameSession.set_stage(_stage, _stage_width)
	GameSession.classic = _classic
	GameSession.dodge_enabled = true
	_battle = BATTLE.instantiate()
	_battle.auto_step = false
	_p1 = ScriptedInput.new(0)
	_p2 = ScriptedInput.new(1)
	_battle.input_overrides = [_p1, _p2]
	add_child(_battle)
	# Il terreno entra nel server fisico al frame successivo.
	await get_tree().physics_frame
	await get_tree().physics_frame
	step((Battle.ROUND_INTRO if _classic else Battle.COUNTDOWN_FRAMES) + 1)


func step(frames := 1) -> void:
	for i in frames:
		_battle.step()


func f(index := 0) -> Fighter:
	return _battle.fighters[index]


func test_creature_data() -> void:
	var all := CreatureRegistry.all()
	for id in FOURTEEN:
		check(CreatureRegistry.find(id) != null, "%s e' nel gioco" % id)
	for removed: StringName in [&"pyrax", &"voltyx", &"gorhorn", &"spinax"]:
		check(CreatureRegistry.find(removed) == null, "%s non e' piu' nel gioco" % removed)
	for creature in all:
		for button: int in 2:
			for direction: int in 5:
				var attack := creature.get_attack(button, direction)
				var slot := "%s/%s" % [creature.id, CreatureData.slot_name(button, direction)]
				check(attack != null, slot + " manca")
				if attack == null:
					continue
				check(creature.sprite_frames.has_animation(creature.clip(attack.animation)), slot + " senza animazione")
				check((attack.damage > 0.0 or attack.stun_frames > 0 or not attack.has_hitbox()) and attack.display_name != "", slot + " incompleto")
				check(attack.usable_on_ground or attack.usable_in_air, slot + " inutilizzabile")
		for anim: StringName in [&"idle", &"walk", &"run", &"jump", &"fall", &"land", &"hurt", &"tumble", &"ko"]:
			var asked := anim
			anim = creature.clip(anim)
			check(creature.sprite_frames.has_animation(anim), "%s senza %s" % [creature.id, asked])
			for i in creature.sprite_frames.get_frame_count(anim):
				check(creature.sprite_frames.get_frame_texture(anim, i).get_size()
					== creature.sprite_frames.get_frame_texture(&"idle", 0).get_size(), "tela non uniforme")


func test_knockback_formula() -> void:
	var light := _creature(&"voltyx").stats
	var heavy := _creature(&"gorhorn").stats
	var attack := _creature(&"pyrax").normal_forward
	var previous := 0.0
	for percent in range(0, 1000, 20):
		var speed := Knockback.launch_speed(attack, percent, heavy)
		check(speed >= previous, "il knockback deve crescere con il danno")
		check(speed <= Knockback.HARD_CAP, "limite superato")
		check(Knockback.launch_speed(attack, percent, light) >= speed, "chi pesa meno vola di piu'")
		previous = speed
	var strong := attack.duplicate() as AttackData
	strong.damage *= 2.0
	check(Knockback.launch_speed(strong, 50, heavy) > Knockback.launch_speed(attack, 50, heavy), "conta il danno della mossa")
	check(Knockback.launch_velocity(100, 0, -1).x < 0, "angolo speculare")


func test_default_bindings() -> void:
	var expected := [[KEY_W, KEY_S, KEY_A, KEY_D, KEY_J, KEY_K, KEY_L, KEY_H],
		[KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_1, KEY_2, KEY_3, KEY_0]]
	for player in 2:
		for i in InputConfig.ACTIONS.size():
			var event := InputEventKey.new()
			event.physical_keycode = expected[player][i]
			check(event.is_action(InputConfig.action_name(player, InputConfig.ACTIONS[i])), "tasto predefinito errato")
		var pad := InputEventJoypadButton.new()
		pad.device = player
		pad.button_index = JOY_BUTTON_X
		check(pad.is_action(InputConfig.action_name(player, A)), "pad del giocatore")
		check(not pad.is_action(InputConfig.action_name(1 - player, A)), "pad separati")


func test_rebind_swaps_and_persists() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_K
	InputConfig.rebind(0, A, key)
	check(InputConfig.codes_for(0, A, InputConfig.Kind.KEYBOARD) == ["key:%d" % KEY_K], "nuovo tasto")
	check(InputConfig.codes_for(0, B, InputConfig.Kind.KEYBOARD) == ["key:%d" % KEY_J], "scambio")
	check(not InputConfig.codes_for(0, A, InputConfig.Kind.GAMEPAD).is_empty(), "il pad resta")
	InputConfig.reset_to_defaults(false)
	InputConfig._load()
	check(InputConfig.codes_for(0, A, InputConfig.Kind.KEYBOARD) == ["key:%d" % KEY_K], "salvataggio")
	InputConfig.reset_to_defaults(false)
	DirAccess.remove_absolute(InputConfig.config_path)


func test_walk_run_and_stop() -> void:
	await start()
	check(f().is_on_floor() and f().state == Fighter.State.IDLE, "fermo a terra")
	_p1.hold([RIGHT]); step(20)
	check(f().state == Fighter.State.WALK, "cammina")
	check(is_equal_approx(f().velocity.x, f().stats.walk_speed), "velocita' di camminata")
	_p1.hold([]); step(20); _p1.hold([RIGHT]); step(4)
	_p1.hold([]); step(3); _p1.hold([RIGHT]); step(15)
	check(f().state == Fighter.State.RUN and f().velocity.x > f().stats.walk_speed, "doppio tocco = corsa")
	_p1.hold([]); step(20)
	check(f().velocity.x == 0.0 and f().state == Fighter.State.IDLE, "si ferma")
	_p1.hold([LEFT]); step(3)
	check(f().facing == -1, "si gira")


func test_jumps_and_flight() -> void:
	for id: StringName in [&"pyrax", &"voltyx", &"gorhorn", &"spinax"]:
		await start(id, &"spinax")
		var jumps := [0]
		f().jumped.connect(func() -> void: jumps[0] += 1)
		for i in 4:
			_p1.hold([UP]); step(4); _p1.hold([]); step(6)
		check(jumps[0] == f().stats.max_jumps, "%s: %d salti invece di %d" % [id, jumps[0], f().stats.max_jumps])
		step(120)
		check(f().is_on_floor(), "atterra")
	await start()
	for i in 2:
		_p1.hold([]); step(8); _p1.hold([UP]); step(8)
	var flew := 0
	for i in 150:
		step()
		flew += int(f().flying)
	check(flew == f().stats.flight_frames, "volo limitato: %d frame" % flew)


func test_every_attack_from_ground_and_air() -> void:
	for airborne in [false, true]:
		for facing: int in [1, -1]:
			for button in 2:
				for direction in 5:
					await start(&"pyrax", &"gorhorn")
					f(1).position.x = 400
					f().position.x = 200
					if airborne:
						f().position.y = 90
						step(2)
					f().facing = facing
					var forward := RIGHT if facing == 1 else LEFT
					var back := LEFT if facing == 1 else RIGHT
					var keys: Array = [[], [UP], [DOWN], [forward], [back]][direction]
					_p1.hold(keys + [A if button == 0 else B])
					step()
					check(f().runner.attack == f().data.get_attack(button, direction),
						"%s aria=%s dir=%d" % [CreatureData.slot_name(button, direction), airborne, facing])
					check(f().facing == facing, "l'attacco non cambia orientamento")


func test_human_timing() -> void:
	await start()
	# Prima la direzione opposta, qualche frame dopo il pulsante: resta un attacco all'indietro.
	_p1.hold([LEFT]); step(4); _p1.hold([LEFT, A]); step()
	check(f().runner.attack == f().data.normal_back and f().facing == 1, "tolleranza all'indietro")
	await start()
	_p1.hold([UP]); step(2); _p1.hold([UP, A]); step()
	check(f().runner.attack == f().data.normal_up and f().is_on_floor(), "SU + attacco da terra")
	await start()
	_p1.hold([A]); step(); _p1.hold([A, RIGHT]); step(2)
	check(f().runner.attack == f().data.normal_forward, "direzione in ritardo")


func test_attack_priority() -> void:
	await start()
	_p1.hold([A, B]); step()
	check(f().runner.attack == f().data.special_neutral, "lo speciale ha la precedenza")
	_p1.hold([]); step(f().data.special_neutral.total_frames() + 5)
	check(not f().runner.is_running(), "nessun secondo attacco in coda")
	_p1.hold([B]); step()
	check(not f().runner.is_running(), "cooldown rispettato")


func _face_off(gap := 40.0) -> void:
	f(0).position.x = 200
	f(1).position.x = 200 + gap


func test_hit_reaction() -> void:
	await start()
	_face_off()
	_p1.hold([A]); step()
	_p1.hold([])
	var attack := f().data.normal_neutral
	step(attack.startup)
	check(is_equal_approx(f(1).percent, attack.damage), "danno: %s" % f(1).percent)
	check(f(1).hitstop > 0 and f().hitstop > 0, "hitstop per entrambi")
	check(f(1).state == Fighter.State.HITSTUN, "hitstun")
	step(12)
	check(f(1).position.x > 241.0, "spinto via")
	check(is_equal_approx(f(1).percent, attack.damage), "un solo colpo per mossa")
	step(60)
	check(f(1).state == Fighter.State.IDLE, "recupera il controllo")


func test_simultaneous_hits_trade() -> void:
	await start(&"pyrax", &"pyrax")
	_face_off()
	_p1.hold([A]); _p2.hold([A]); step(8)
	check(f(0).percent > 0.0 and f(0).percent == f(1).percent, "scambio alla pari")


func test_projectile() -> void:
	await start(&"spinax", &"gorhorn")
	_face_off(90)
	_p1.hold([B]); step(); _p1.hold([])
	step(f().data.special_neutral.startup)
	check(_battle.projectiles.size() == 3, "tre aculei")
	step(60)
	check(f(1).percent > 0.0, "il proiettile colpisce")
	check(_battle.projectiles.is_empty(), "proiettili rimossi")


func test_lives_respawn_and_victory() -> void:
	await start(&"pyrax", &"voltyx", 3)
	for remaining: int in [2, 1]:
		f(1).percent = 80.0
		f(1).position = Vector2(600, 100)
		step()
		check(not f(1).is_alive() and f(1).lives == remaining, "perde una vita")
		step(Battle.RESPAWN_FRAMES + 1)
		check(f(1).is_alive() and f(1).percent == 0.0, "torna con 0%")
		check(f(1).invulnerable > 0, "invulnerabile al ritorno")
		check(f(1).position.distance_to(Arena.RESPAWN_POINTS[1]) < 10.0, "posizione ripristinata")
	f(1).position = Vector2(240, 400)
	step()
	check(_battle.phase == Battle.Phase.FINISHED and _battle.winner == 0, "vince il giocatore 1")
	step(200)
	check(not f(1).is_alive(), "nessun ritorno a partita finita")


func test_all_limits() -> void:
	for point: Vector2 in [Vector2(-90, 100), Vector2(570, 100), Vector2(240, -90), Vector2(20, 380)]:
		await start()
		f().position = point
		step()
		check(not f().is_alive(), "limite %s" % point)


## Ogni creatura deve poter tornare in campo da oltre il bordo con salti e speciale verso l'alto.
func test_recovery() -> void:
	for creature in CreatureRegistry.all():
		await start(creature.id, &"pyrax")
		f(1).position.x = 400
		f().position = Vector2(12, 190)
		f().velocity = Vector2.ZERO
		f().facing = 1
		_p1.hold([RIGHT]); step(2)
		for i in f().stats.max_jumps - 1:
			_p1.hold([RIGHT, UP]); step(14); _p1.hold([RIGHT]); step(2)
		_p1.hold([RIGHT, UP, B]); step(2)
		_p1.hold([RIGHT])
		step(150)
		check(f().lives == 3 and f().is_on_floor(), "%s non riesce a rientrare" % creature.id)


## Percentuale a cui la mossa forte in avanti elimina dal centro: ne' troppo presto ne' mai.
func test_knockout_early_roster() -> void:
	await _check_knockouts(0, 6)


func test_knockout_middle_roster() -> void:
	await _check_knockouts(6, 12)


func test_knockout_late_roster() -> void:
	await _check_knockouts(12, 18)


func _check_knockouts(from: int, to: int) -> void:
	for attacker in CreatureRegistry.all().slice(from, to):
		for victim: StringName in [&"voltyx", &"gorhorn"]:
			var killed := -1
			for percent in range(20, 300, 20):
				await start(attacker.id, victim)
				_face_off()
				f(1).percent = percent
				_p1.hold([RIGHT, A]); step(); _p1.hold([])
				step(150)
				if f(1).lives < 3:
					killed = percent
					break
			print("      %s elimina %s dal centro al %d%%" % [attacker.id, victim, killed])
			check(killed >= 60 and killed <= 240, "%s su %s: %d%%" % [attacker.id, victim, killed])


## Partite intere con comandi casuali: nessuno stato bloccato, valori sempre validi.
func test_random_matches_a() -> void:
	await _play_random(0)


func test_random_matches_b() -> void:
	await _play_random(9)


func _play_random(first: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345 + first
	var all := CreatureRegistry.all()
	var completed := 0
	for round_index in range(first, first + 9):
		await start(all[round_index % all.size()].id, all[(round_index / all.size() + round_index) % all.size()].id, 2)
		var frames := 0
		while _battle.phase != Battle.Phase.FINISHED and frames < 14000:
			for pair: Array in [[_p1, f(0), f(1)], [_p2, f(1), f(0)]]:
				if rng.randf() < 0.2:
					var keys: Array = []
					var toward := RIGHT if pair[2].position.x > pair[1].position.x else LEFT
					if absf(pair[1].position.x - 240.0) > 170.0:
						toward = LEFT if pair[1].position.x > 240.0 else RIGHT
					if rng.randf() < 0.7: keys.append(toward)
					if rng.randf() < 0.25: keys.append([UP, DOWN, LEFT, RIGHT][rng.randi() % 4])
					if rng.randf() < 0.4: keys.append(A)
					if rng.randf() < 0.2: keys.append(B)
					pair[0].hold(keys)
			step()
			frames += 1
			for fighter in _battle.fighters:
				if not fighter.position.is_finite() or fighter.velocity.length() > 1200.0:
					check(false, "valori fuori controllo: %s" % fighter.velocity)
					return
		completed += int(_battle.phase == Battle.Phase.FINISHED)
		print("      %s vs %s: vince P%d in %d s" % [f(0).data.id, f(1).data.id, _battle.winner + 1, frames / 60])
	check(completed == 9, "partite concluse: %d/15" % completed)


## Le mosse iniziate e finite a terra durano esattamente quanto dichiarato.
func test_ground_attacks_keep_full_recovery() -> void:
	for creature in CreatureRegistry.all():
		for button in 2:
			for direction in 5:
				var attack := creature.get_attack(button, direction)
				if attack.impulse.y != 0.0 or not attack.usable_on_ground:
					continue
				await start(creature.id, &"pyrax")
				f(1).position.x = 60
				f().position.x = 240
				_fill(f())
				if attack.grants_charge:
					f().set_charges(0)
				_p1.hold([[], [UP], [DOWN], [RIGHT], [LEFT]][direction] + [A if button == 0 else B])
				step()
				_p1.hold([])
				var frames := 0
				while f().runner.is_running() and frames < 200:
					step()
					# L'hitstop di un colpo a segno non fa parte della mossa.
					frames += int(f().hitstop == 0)
				# Lo Schianto di coda a vuoto resta incastrato 16 tick.
				var expected := attack.total_frames() + (16 if creature.id == &"shadow_razor" and attack == creature.special_down else 0)
				check(frames == expected, "%s %s: %d frame invece di %d"
					% [creature.id, attack.display_name, frames, expected])


# --- Dune Titan -----------------------------------------------------------

func test_titan_specification() -> void:
	var titan := _creature(&"dune_titan")
	# danno, startup, active, recovery, angolo, cooldown, sprite
	var expected := {
		&"normal_neutral": [6, 8, 5, 15, 30, 0, 7], &"normal_forward": [10, 10, 5, 20, 35, 0, 9],
		&"normal_up": [8, 9, 5, 17, 85, 0, 8], &"normal_down": [9, 13, 3, 23, null, 0, 8],
		&"normal_back": [8, 9, 6, 18, null, 0, 8], &"special_neutral": [0, 19, 10, 37, null, 300, 10],
		&"special_forward": [16, 40, 15, 30, 40, 180, 12], &"special_up": [12, 13, 7, 35, null, 0, 10],
		&"special_back": [7, 10, 8, 22, null, 0, 8],
	}
	for slot: StringName in expected:
		var attack: AttackData = titan.get(slot)
		var row: Array = expected[slot]
		check(attack.damage == row[0] and attack.startup == row[1] and attack.active == row[2]
			and attack.recovery == row[3] and attack.cooldown == row[5], "%s: frame data" % slot)
		check(row[4] == null or attack.launch_angle == row[4], "%s: angolo" % slot)
		check(titan.sprite_frames.get_frame_count(attack.slot) == row[6], "%s: numero di sprite" % slot)
	# Il peso entra una volta sola: la velocita' e' moltiplicata per radice(100 / peso).
	var neutral := titan.stats.duplicate() as CreatureStats
	neutral.weight = 100.0
	var attack := titan.normal_neutral
	check(is_equal_approx(Knockback.launch_speed(attack, 80, titan.stats) / Knockback.launch_speed(attack, 80, neutral),
		sqrt(100.0 / titan.stats.weight)), "resistenza applicata una sola volta")
	check(titan.stats.knockback_taken == 1.0, "nessun secondo moltiplicatore")


func test_titan_roar_stuns_without_chaining() -> void:
	await start(&"dune_titan", &"pyrax")
	_face_off(-45) # Alle spalle: l'onda e' circolare.
	_p1.hold([B]); step(); _p1.hold([])
	var roar := f().data.special_neutral
	step(roar.startup)
	check(f(1).state == Fighter.State.STUNNED and f(1).percent == 0.0, "stordito senza danno")
	_p2.hold([A])
	step(Knockback.hitstop_frames(0.0) + roar.stun_frames - 1)
	check(f(1).state == Fighter.State.STUNNED, "non puo' agire per 24 frame")
	step(2)
	check(f(1).state != Fighter.State.STUNNED, "poi torna libero")
	_p2.hold([])
	step(60)
	# Anche senza cooldown un secondo ruggito ravvicinato non ha effetto.
	f().runner.reset()
	_face_off(-45)
	_p1.hold([B]); step(); _p1.hold([])
	step(roar.startup + roar.active)
	check(f(1).state != Fighter.State.STUNNED, "immune allo stordimento ripetuto")
	step(200)
	f().runner.reset()
	_face_off(-45)
	_p1.hold([B]); step(); _p1.hold([])
	step(roar.startup + 1)
	check(f(1).state == Fighter.State.STUNNED, "l'immunita' finisce")
	await start(&"dune_titan", &"pyrax")
	_face_off(110)
	_p1.hold([B]); step(40)
	check(f(1).state != Fighter.State.STUNNED, "fuori portata")


func test_titan_burrowing_charge() -> void:
	await start(&"dune_titan", &"pyrax")
	f(1).position.x = 60
	f().position.x = 200
	var body := f().hurtboxes()
	check(body.size() == 3, "tre zone vulnerabili")
	_p1.hold([RIGHT, B]); step(); _p1.hold([])
	var charge := f().data.special_forward
	step(charge.burrow_start)
	check(f().is_burrowed() and f().visual.visible and f().visual.offset.y > -105.0, "affonda nel terreno")
	check(f().hurtboxes() == ([Rect2(f().position + Vector2(-19, -9), Vector2(38, 9))] as Array[Rect2]) and f().can_be_hit(), "vulnerabile solo in basso")
	step(36)
	check(absf(f().position.x - 284.0) < 0.6, "almeno 84 px sottoterra: %s" % f().position.x)
	check(not f().is_burrowed() and f().runner.is_active(), "riemerge al primo tick attivo")
	step(70)
	check(f().state == Fighter.State.IDLE and f().is_on_floor(), "torna neutrale")
	_p1.hold([RIGHT, B]); step(); _p1.hold([])
	check(not f().runner.is_running(), "cooldown di 3 secondi")
	# Colpita durante lo scavo da un colpo basso: si interrompe e torna visibile.
	await start(&"dune_titan", &"pyrax")
	_p1.hold([RIGHT, B]); step(6); _p1.hold([])
	check(f().is_burrowed(), "sottoterra")
	f().receive_hit(f(1).data.normal_down, -1)
	step()
	check(not f().is_burrowed() and f().visual.visible and f().hurtboxes().size() == 3, "sprite e hurtbox ripristinati")
	# In aria non parte.
	await start(&"dune_titan", &"pyrax")
	f().position.y = 100
	step(2)
	_p1.hold([RIGHT, B]); step(3)
	check(not f().runner.is_running(), "solo a terra")
	# Verso il vuoto il centro resta a 28 px dal bordo.
	await start(&"dune_titan", &"pyrax")
	f().position.x = 380
	_p1.hold([RIGHT, B]); step(41); _p1.hold([])
	check(absf(f().position.x - (_battle.arena.ground.end.x - 28.0)) < 0.6, "si ferma prima del bordo: %s" % f().position.x)


func test_titan_never_burrows_off_the_edge() -> void:
	for side: int in [1, -1]:
		for keys: Array in [[RIGHT if side == 1 else LEFT, B], [DOWN, B]]:
			await start(&"dune_titan", &"pyrax")
			f(1).position.x = 240
			f().facing = side
			f().position.x = _battle.arena.ground.end.x - 22 if side == 1 else _battle.arena.ground.position.x + 22
			_p1.hold(keys); step()
			check(f().runner.is_running(), "scavo avviato")
			_p1.hold([RIGHT if side == 1 else LEFT])
			for i in 100:
				if not f().runner.is_running():
					break
				step()
			_p1.hold([])
			step(40)
			check(f().is_on_floor() and f().is_alive() and _battle.arena.ground.grow(1).has_point(f().position),
				"resta sul terreno: %s" % f().position)


func test_titan_ambush() -> void:
	await start(&"dune_titan", &"pyrax")
	_face_off(60)
	_p1.hold([DOWN, B]); step(); _p1.hold([]); step(10)
	check(f().is_burrowed(), "nascosto sul posto")
	step(60)
	check(is_equal_approx(f(1).percent, 13.0), "riemerge nel raggio: %s" % f(1).percent)


func _keys_for(slot: String, facing: int) -> Array:
	var forward := RIGHT if facing > 0 else LEFT
	var back := LEFT if facing > 0 else RIGHT
	var direction: Array = {"neutral": [], "up": [UP], "down": [DOWN], "forward": [forward], "back": [back]}[slot.get_slice("_", 1)]
	return direction + [A if slot.begins_with("normal") else B]


func _place_in_air(fighter: Fighter, at: Vector2) -> void:
	fighter.position = at
	fighter.velocity = Vector2.ZERO
	step(2)


func test_roster_matches_kit_json() -> void:
	var roster := _roster()
	check(roster.size() == CreatureRegistry.all().size() and roster.size() >= 14, "una scheda per creatura: %d" % roster.size())
	for id: StringName in roster:
		var creature := _creature(id)
		check(creature != null, "%s registrato" % id)
		var stats: Dictionary = roster[id].stats
		check(creature.stats.weight == stats.weight and creature.stats.walk_speed == stats.move_speed
			and creature.stats.run_speed == stats.run_speed and creature.stats.acceleration == stats.acceleration
			and creature.stats.deceleration == stats.deceleration and creature.stats.jump_force == stats.jump_force
			and creature.stats.gravity == stats.gravity and creature.stats.max_fall_speed == stats.max_fall_speed
			and is_equal_approx(creature.stats.air_control, stats.air_control), "%s: statistiche" % id)
		check(creature.stats.hurtbox_size == Vector2(roster[id].hurtbox_wh[0], roster[id].hurtbox_wh[1]), "%s: hurtbox" % id)
		for move: Dictionary in roster[id].moves:
			var attack: AttackData = creature.get(_slot(move))
			check(attack.damage == move.damage and attack.startup == move.startup and attack.active == move.active
				and attack.recovery == move.recovery and attack.cooldown == move.cooldown
				and is_equal_approx(attack.launch_multiplier, move.kb) and attack.display_name == move.name.replace("\u2019", "'")
				and attack.slot == StringName(move.id), "%s %s: dati" % [id, move.id])
			# Nei colpi sui due lati il verso lo da' il bersaglio: 150 gradi diventano 30.
			var mirrored: bool = move.angle_deg != null and move.has("hit_shape") and move.angle_deg > 120
			check(move.angle_deg == null or attack.launch_angle == (180.0 - move.angle_deg if mirrored else move.angle_deg), "%s %s: angolo" % [id, move.id])
			check(attack.usable_on_ground == ("T" in move.use) and attack.usable_in_air == ("A" in move.use), "%s %s: uso" % [id, move.id])


## Ogni mossa parte (o e' vietata) nei due versi, a terra e in aria.
func test_wild_usage() -> void:
	await _check_usage(GROUPS.wild)


func test_wind_usage() -> void:
	await _check_usage(GROUPS.wind)


func test_fury_usage() -> void:
	await _check_usage(GROUPS.fury)


func test_water_usage() -> void:
	await _check_usage(GROUPS.water)


func test_stone_usage() -> void:
	await _check_usage(GROUPS.stone)


func _check_usage(ids: Array) -> void:
	var roster := _roster()
	for id: StringName in ids:
		for airborne in [false, true]:
			for facing: int in [1, -1]:
				await start(id, &"pyrax")
				for move: Dictionary in roster[id].moves:
					var slot := _slot(move)
					# Stato libero con risorse piene, senza rifare il conto alla rovescia.
					f(1).position = Vector2(60 if facing > 0 else 420, 204)
					f().spawn(Vector2(240, 80 if airborne else 204), facing)
					_p1.hold([]); step(2)
					if airborne:
						f().position = Vector2(240, 80)
						f().velocity = Vector2.ZERO
					f().facing = facing
					_fill(f())
					var before := f().ability.icons()
					_p1.hold(_keys_for(slot, facing)); step()
					var allowed: bool = ("A" if airborne else "T") in move.use
					if move.id == "special_neutral" and f().runner.attack == null and allowed:
						allowed = not f().data.special_neutral.grants_charge # Gia' al massimo.
					check(f().runner.is_running() == allowed, "%s %s aria=%s verso=%d" % [id, slot, airborne, facing])
					if allowed:
						check(f().runner.attack == f().data.get(slot) and f().facing == facing, "%s %s: mossa sbagliata" % [id, slot])
					else:
						check(f().ability.icons() == before, "%s %s: spesa non dovuta" % [id, slot])


## Il colpo entra dal primo all'ultimo tick attivo e mai fuori; un solo impatto per attivazione.
func test_wild_window() -> void:
	await _check_window(GROUPS.wild)


func test_wind_window() -> void:
	await _check_window(GROUPS.wind)


func test_fury_window() -> void:
	await _check_window(GROUPS.fury)


func test_water_window() -> void:
	await _check_window(GROUPS.water)


func test_stone_window() -> void:
	await _check_window(GROUPS.stone)


func _check_window(ids: Array) -> void:
	for id: StringName in ids:
		for move: Dictionary in _roster()[id].moves:
			var slot := _slot(move)
			var attack: AttackData = _creature(id).get(slot)
			if not attack.has_hitbox() or attack.damage == 0.0 or attack.grab:
				continue
			var airborne := not attack.usable_on_ground
			var last := attack.startup + attack.active - 1
			for tick: int in [attack.startup - 1, attack.startup, last, last + 1]:
				await start(id, &"pyrax")
				f(1).position = Vector2(60, 200)
				f().position.x = 240
				if airborne:
					_place_in_air(f(), Vector2(240, 60))
				_fill(f())
				_p1.hold(_keys_for(slot, 1)); step(); _p1.hold([])
				step(tick - 1)
				# Il bersaglio compare nella hitbox solo in questo tick.
				f(1).position = attack.hitbox_at(f().position, 1).get_center() + Vector2(0, 19)
				f(1).velocity = Vector2.ZERO
				step()
				var expected := tick >= attack.startup and tick <= last
				check((f(1).percent > 0.0) == expected, "%s %s tick %d: colpo=%s" % [id, slot, tick, f(1).percent])
				var once := f(1).percent
				step(attack.active)
				check(f(1).percent == once or once == 0.0, "%s %s: piu' di un impatto" % [id, slot])


func test_wild_exact_distances() -> void:
	for row: Array in [[&"ember_wing", "normal_forward", 48.0], [&"ember_wing", "special_forward", 70.0],
			[&"ember_wing", "special_back", -28.0], [&"storm_fang", "special_forward", 56.0], [&"storm_fang", "special_back", -24.0],
			[&"savage_rex", "special_forward", 96.0], [&"savage_rex", "normal_down", 16.0], [&"bubble_spirit", "special_forward", 52.0],
			[&"thunder_ape", "special_back", -34.0], [&"solar_ram", "special_forward", 60.0], [&"dune_titan", "normal_forward", 18.0]]:
		for facing: int in [1, -1]:
			await start(row[0], &"pyrax")
			f(1).position.x = 40 # Lontano: ricadendo addosso sposterebbe la creatura.
			f(1).lives = 3
			f().position.x = 240
			f().facing = facing
			var target := f(1)
			target.invulnerable = 999
			_p1.hold(_keys_for(row[1], facing)); step(); _p1.hold([])
			while f().runner.is_running():
				step()
			check(absf((f().position.x - 240.0) * facing - row[2]) < 0.6, "%s %s: %.1f px invece di %.0f"
				% [row[0], row[1], (f().position.x - 240.0) * facing, row[2]])


func test_wild_cooldown_starts_on_first_active_tick() -> void:
	await start(&"ember_wing", &"pyrax")
	f(1).position.x = 60
	var charge := f().data.special_forward
	_p1.hold([RIGHT, B]); step(); _p1.hold([])
	step(charge.startup - 1)
	check(not f().runner.cooldowns().has(charge), "nessuna ricarica prima del colpo")
	step()
	check(f().runner.cooldowns().get(charge) == 120, "120 tick dal primo attivo")
	# Interrotta prima del colpo: nulla da ricaricare.
	await start(&"ember_wing", &"pyrax")
	_p1.hold([RIGHT, B]); step(4); _p1.hold([])
	f().receive_hit(f(1).data.normal_neutral, 1)
	check(f().runner.cooldowns().is_empty(), "interrotta: nessuna ricarica")
	f().runner.start(charge)
	step(40)
	f().position = Vector2(700, 100)
	step(Battle.RESPAWN_FRAMES + 2)
	check(f().is_alive() and f().runner.cooldowns().is_empty(), "azzerata al respawn")


func _b2_double_jump() -> void:
	_tap([UP])
	step(18)
	_tap([UP])
	check(f().jumps_left == 0 and f().velocity.y < 0, "secondo salto")


func _b2_hover_count(limit: int) -> int:
	var held := 0
	var altitude := 0.0
	for tick in limit:
		step()
		if f().gliding:
			if held == 0:
				altitude = f().position.y
			held += 1
			check(absf(f().position.y - altitude) < 0.01 and f().velocity.y == 0.0, "quota costante")
			check(f().visual.animation == &"glide", "ali in volo")
		elif held > 0:
			check(f().velocity.y > 0.0, "riparte la caduta")
			break
	return held


func test_ember_glide() -> void:
	await start(&"ember_wing", &"pyrax")
	_p1.hold([UP])
	check(_b2_hover_count(75) == 0, "tenere Su dopo un salto non basta")
	_p1.hold([])
	step(12)
	_b2_double_jump()
	check(_b2_hover_count(230) == 180, "tre secondi senza tenere Su")
	step(70)
	check(f().is_on_floor(), "atterraggio dopo il volo")
	_b2_double_jump()
	step(35)
	f().receive_hit(f(1).data.normal_neutral, 1)
	check(f().ability.status() == "", "il colpo interrompe il volo")


func test_ember_fireball_and_dive() -> void:
	await start(&"ember_wing", &"pyrax")
	f().position.x = 100
	f(1).position = Vector2(240, 40)
	f(1).invulnerable = 999
	_p1.hold([B]); step(); _p1.hold([])
	step(f().data.special_neutral.startup)
	check(_battle.projectiles.size() == 1, "un proiettile al primo tick attivo")
	var ball := _battle.projectiles[0]
	var from := ball.position.x
	step(30)
	check(is_equal_approx(ball.position.x - from, 100.0), "200 px/s")
	var age := ball.age
	while not _battle.projectiles.is_empty() and age < 100:
		step()
		age += 1
	check(age == 54, "dura 54 tick: %d" % age)
	# Atterrando durante il cono il colpo si spegne ma il recupero resta intero.
	await start(&"ember_wing", &"pyrax")
	f(1).position.x = 60
	_place_in_air(f(), Vector2(240, 60))
	var dive := f().data.special_down
	_p1.hold([DOWN, B]); step(); _p1.hold([])
	step(dive.startup + 1)
	check(f().velocity.y <= 40.0 and f().runner.is_active(), "caduta rallentata")
	f().position.y = 204.6
	step()
	check(f().is_on_floor() and f().runner.is_running() and not f().runner.is_active(), "cono interrotto a terra")
	var left := 0
	while f().runner.is_running():
		step()
		left += 1
	check(absi(left - dive.recovery) <= 1, "recupero mantenuto: %d" % left)


func test_storm_charges() -> void:
	await start(&"storm_fang", &"pyrax")
	f().position.x = 120
	f(1).position.x = 400
	for expected in [1, 2, 3]:
		_p1.hold([B]); step(); _p1.hold([])
		step(f().data.special_neutral.startup - 1)
		check(f().charges == expected - 1, "la carica arriva solo al tick attivo")
		step()
		check(f().charges == expected, "carica %d" % expected)
		step(60)
	check(f().ability.power > 0, "elettrificato alla terza")
	f().position = Vector2(700, 100)
	step(Battle.RESPAWN_FRAMES + 2)
	check(f().charges == 0 and f().ability.power == 0, "azzerate al respawn")


func test_wild_mirror_instances_are_independent() -> void:
	for id: StringName in [&"ember_wing", &"storm_fang"]:
		await start(id, id)
		f(0).position.x = 100
		f(1).position.x = 380
		_p1.hold([B]); step(); _p1.hold([])
		check(f(0).runner.is_running() and not f(1).runner.is_running(), "input separati")
		step(35)
		check(not f(0).runner.cooldowns().is_empty() and f(1).runner.cooldowns().is_empty(), "ricariche separate")
		check(f(0).stats.max_charges == 0 or (f(0).charges == 1 and f(1).charges == 0), "cariche separate")
		f(0).glide_left = 3
		check(f(1).glide_left == f(1).stats.glide_frames, "planata separata")


func test_wild_launch_at_low_and_high_percent() -> void:
	for id: StringName in [&"ember_wing", &"storm_fang"]:
		var distances: Array[float] = []
		for percent: float in [0.0, 100.0]:
			await start(id, &"dune_titan")
			_face_off(44)
			f(1).percent = percent
			_p1.hold([RIGHT, A]); step(); _p1.hold([])
			step(16)
			var hit_at := f(1).position
			step(25)
			distances.append(f(1).position.distance_to(hit_at))
		print("      %s: lancio %.0f px a 0%%, %.0f px a 100%%" % [id, distances[0], distances[1]])
		check(distances[1] > distances[0] * 1.5, "%s: il lancio cresce" % id)


func test_vertical_wins_on_diagonals() -> void:
	await start(&"ember_wing", &"pyrax")
	_p1.hold([DOWN]); step(2); _p1.hold([DOWN, RIGHT, A]); step()
	check(f().runner.attack == f().data.normal_down, "giu' + avanti = giu'")


## Il tremolio dell'inquadratura non deve toccare la fisica.
func test_screen_shake_does_not_move_fighters() -> void:
	await start(&"dune_titan", &"pyrax")
	var before := f().global_position
	for i in 60:
		_battle._shake = 8.0
		step()
		check(f().is_on_floor() and f().global_position.is_equal_approx(before), "creatura spostata dal tremolio")


const GROUPS := {
	"wild": [&"dune_titan", &"ember_wing", &"storm_fang"],
	"wind": [&"gale_crown", &"solar_ram"],
	"fury": [&"savage_rex", &"shadow_razor", &"thunder_ape"],
	"water": [&"abyss_leviathan", &"bubble_spirit", &"blast_fist"],
	"stone": [&"inferno_blade", &"spike_tyrant", &"plague_eclipse"],
}


## Schede del kit, lette dalla fonte numerica.
func _roster() -> Dictionary:
	var result := {}
	for creature in CreatureRegistry.all():
		result[creature.id] = JSON.parse_string(FileAccess.get_file_as_string("res://creatures/%s/data.json" % creature.id))
	return result


func _slot(move: Dictionary) -> String:
	return String(move.id).replace("backward", "back")


## Risorse sufficienti per ogni mossa.
func _fill(fighter: Fighter) -> void:
	fighter.set_charges(fighter.stats.max_charges)
	if "seals" in fighter.ability:
		fighter.ability.seals = 3
		fighter.ability._seal_left = 999


# --- Prove specifiche delle schede ----------------------------------------

func _duel(a: StringName, b: StringName, gap := 40.0) -> void:
	await start(a, b)
	_face_off(gap)


func _press(keys: Array, ticks: int) -> void:
	_p1.hold(keys); step(); _p1.hold([]); step(ticks)


func _dummy(damage: float) -> AttackData:
	var attack := AttackData.new()
	attack.damage = damage
	attack.launch_multiplier = 1.0
	return attack


func test_kit_launch_formula() -> void:
	var stats := CreatureStats.new()
	stats.weight = 100.0
	var attack := _dummy(10.0)
	check(is_equal_approx(Knockback.launch_speed(attack, 10.0, stats), 170.5), "0%% prima del colpo: 170,5")
	check(is_equal_approx(Knockback.launch_speed(attack, 110.0, stats), 355.5), "100%% prima del colpo: 355,5")
	stats.weight = 150.0
	check(Knockback.launch_speed(attack, 110.0, stats) < 355.5, "piu' peso, meno lancio")
	check(Knockback.launch_velocity(300.0, 150.0, 1).x < 0.0, "150 gradi lancia dietro")


func test_gale_ring_reflects() -> void:
	await start(&"gale_crown", &"ember_wing")
	f().position.x = 200
	f(1).position.x = 290
	_press([DOWN, B], 10)
	check(f().ability.ring_left == 100, "anello al primo tick attivo")
	_p2.hold([B]); step(); _p2.hold([])
	var reflected := false
	for i in 80:
		step()
		reflected = reflected or _battle.projectiles.any(func(p: Projectile) -> bool: return p.reflected and p.shooter == f())
	check(reflected and f().ability.ring_left == 0, "sfera deviata, campo spento")
	check(f().percent == 0.0 and is_equal_approx(f(1).percent, 10.0), "colpisce il lanciatore una volta: %s" % f(1).percent)
	# Due anelli: al secondo riflesso la sfera si dissolve.
	await start(&"gale_crown", &"gale_crown")
	f().position.x = 200
	f(1).position.x = 280
	f().ability.ring_left = 100
	f(1).ability.ring_left = 100
	var ball := AttackData.new()
	ball.projectile = ProjectileData.new()
	_battle._on_projectile_requested(ball, f())
	step(60)
	check(_battle.projectiles.is_empty() and f().percent == 0.0 and f(1).percent == 0.0, "dissolta senza danni")
	# Il corpo a corpo passa.
	await _duel(&"gale_crown", &"pyrax")
	f().ability.ring_left = 100
	_p2.hold([A]); step(12); _p2.hold([])
	check(f().percent > 0.0 and f().ability.ring_left > 0, "l'anello non ferma i colpi diretti")


func test_ram_furnace() -> void:
	await start(&"solar_ram", &"pyrax")
	f().position.x = 200
	f(1).position.x = 60
	f().set_charges(2)
	_press([DOWN, B], 3)
	check(not f().runner.is_running(), "con due finestre non parte")
	step(10)
	f().set_charges(3)
	_press([DOWN, B], 28)
	check(f().charges == 3 and f().runner.frame == 28, "ancora cariche")
	step()
	f().receive_hit(f(1).data.normal_neutral, 1)
	check(f().charges == 3, "interrotta al tick 29: restano accese")
	step(100)
	f().spawn(Vector2(200, 204), 1)
	step(3)
	f().set_charges(3)
	f(1).position.x = 260
	f(1).percent = 0.0
	_press([DOWN, B], 30)
	check(f().charges == 0, "al tick 30 consuma tutto")
	step(3)
	check(is_equal_approx(f(1).percent, 19.0), "detona nel raggio: %s" % f(1).percent)
	await _duel(&"solar_ram", &"pyrax", 36)
	_press([A], 12)
	check(f().charges == 1, "un normale a segno accende una finestra")
	step(224)
	check(f().charges == 1, "non ancora spenta")
	step(26)
	check(f().charges == 0, "si spegne dopo 240 tick")


func test_blast_beats_counter() -> void:
	await start(&"shadow_razor", &"solar_ram")
	f().position.x = 200
	f(1).position.x = 250
	f(1).set_charges(3)
	_p2.hold([DOWN, B]); step(); _p2.hold([])
	step(26)
	_press([LEFT, B], 6)
	check(is_equal_approx(f().percent, 19.0), "la detonazione ad area supera la schivata: %s" % f().percent)


func test_rex_frenzy() -> void:
	for row: Array in [[83.0, 14.0, 28], [84.0, 16.0, 34]]:
		for contact in [true, false]:
			await start(&"savage_rex", &"pyrax")
			f().position.x = 200
			f(1).position.x = 260 if contact else 60
			f().percent = row[0]
			var charge := f().data.special_forward
			_press([RIGHT, B], charge.startup + charge.active - 1)
			while f().hitstop > 0:
				step()
			var recovery := 0
			while f().runner.is_running() and recovery < 90:
				step()
				recovery += int(f().hitstop == 0)
			if contact:
				check(is_equal_approx(f(1).percent, row[1]), "danno a %d%%: %s" % [row[0], f(1).percent])
			else:
				check(absi(recovery - int(row[2])) <= 1, "recupero a vuoto a %d%%: %d" % [row[0], recovery])


func test_razor_counter_window() -> void:
	var dodge := _creature(&"shadow_razor").special_back
	for tick: int in [dodge.startup, dodge.startup + dodge.active - 1, dodge.startup + dodge.active]:
		await _duel(&"shadow_razor", &"pyrax", 34)
		var blow := f(1).data.normal_neutral
		# Il morso di Pyrax diventa attivo esattamente al tick voluto.
		for i in 40:
			if i == 20 - blow.startup: _p2.hold([A])
			elif i == 21 - blow.startup: _p2.hold([])
			if i == 20 - tick: _p1.hold([LEFT, B])
			elif i == 21 - tick: _p1.hold([])
			step()
		if tick < dodge.startup + dodge.active:
			check(f().percent == 0.0 and is_equal_approx(f(1).percent, 11.0), "tick %d: annullato e risposta (%s, %s)" % [tick, f().percent, f(1).percent])
		else:
			check(f().percent > 0.0 and f(1).percent == 0.0, "fuori finestra il colpo passa")
	# Un proiettile passa.
	await start(&"shadow_razor", &"ember_wing")
	f().position.x = 200
	var ball := AttackData.new()
	ball.damage = 5.0
	ball.projectile = ProjectileData.new()
	f(1).position = Vector2(232, 204)
	f(1).facing = -1
	_press([LEFT, B], 2)
	_battle._on_projectile_requested(ball, f(1))
	step(3)
	check(is_equal_approx(f().percent, 5.0), "il proiettile non si intercetta: %s" % f().percent)


func test_ape_grabs() -> void:
	await _duel(&"thunder_ape", &"pyrax", 36)
	var grab := f().data.special_forward
	_press([RIGHT, B], grab.startup)
	check(f(1).state == Fighter.State.GRABBED and f(1).percent == 0.0, "agganciato senza danno")
	step(9)
	check(is_equal_approx(f(1).percent, 14.0) and f(1).state == Fighter.State.HITSTUN, "lanciato una volta: %s" % f(1).percent)
	check(f(1).grab_immunity > 0, "immune a nuove prese")
	# Alle spalle.
	await _duel(&"thunder_ape", &"pyrax", 24)
	_press([DOWN, B], 30)
	check(is_equal_approx(f(1).percent, 12.0) and f(1).velocity.x < 0.0, "ribaltato dietro")
	# Bersaglio in aria: niente presa.
	await _duel(&"thunder_ape", &"pyrax", 30)
	f(1).position.y = 188
	f(1).velocity.y = -120
	_press([DOWN, B], 9)
	check(f(1).state != Fighter.State.GRABBED, "solo a terra")
	# Due prese insieme si annullano con 12 tick di recupero.
	await _duel(&"thunder_ape", &"thunder_ape", 30)
	_p1.hold([DOWN, B]); _p2.hold([DOWN, B]); step(); _p1.hold([]); _p2.hold([])
	step(f().data.special_down.startup)
	for i in 2:
		check(f(i).state == Fighter.State.ATTACK and f(i).percent == 0.0
			and f(i).runner.attack.total_frames() - f(i).runner.frame == 12, "presa %d fallita" % i)
	step(14)
	check(not f(0).runner.is_running() and not f(1).runner.is_running(), "entrambi liberi")
	# Chi afferra viene colpito: rilascio senza danni.
	await _duel(&"thunder_ape", &"pyrax", 24)
	_press([DOWN, B], 9)
	check(f(1).state == Fighter.State.GRABBED, "preso")
	f().receive_hit(_dummy(5.0), 1)
	check(f(1).state != Fighter.State.GRABBED and f(1).percent == 0.0, "rilasciato senza danni")
	# KO di chi afferra: il bersaglio torna libero.
	await _duel(&"thunder_ape", &"pyrax", 24)
	_press([DOWN, B], 9)
	_battle._eliminate(f())
	step(2)
	check(f(1).state != Fighter.State.GRABBED, "libero dopo il KO")
	# Passo ombra non ferma le prese.
	await _duel(&"thunder_ape", &"shadow_razor", 24)
	_p1.hold([DOWN, B]); step(5); _p2.hold([DOWN, B]); step(25)
	check(is_equal_approx(f(1).percent, 12.0), "la presa supera la schivata: %s" % f(1).percent)


func test_leviathan_pools() -> void:
	await start(&"abyss_leviathan", &"pyrax")
	f(1).position = Vector2(400, 204)
	var spots: Array[float] = []
	for x: float in [100.0, 180.0, 260.0]:
		f().position.x = x
		f().facing = 1
		var ball := f().data.special_neutral
		_battle._on_projectile_requested(ball, f())
		step(31)
		spots.append(_battle.zones[-1].position.x)
	var pools := _battle.zones_of(f(), FieldZone.Kind.POOL)
	check(pools.size() == 2 and pools[0].position.x == spots[1] and pools[1].position.x == spots[2], "restano le ultime due")
	# Bersaglio dentro la pozza e fuori dal raggio; poi sovrapposti.
	f().position.x = pools[0].position.x - 90
	f(1).position.x = pools[0].position.x
	f(1).percent = 0.0
	_press([DOWN, B], 24)
	check(is_equal_approx(f(1).percent, 12.0), "scarica nella pozza: %s" % f(1).percent)
	check(_battle.zones_of(f(), FieldZone.Kind.POOL).is_empty(), "pozze consumate")
	await _duel(&"abyss_leviathan", &"pyrax", 30)
	_battle.add_zone(FieldZone.Kind.POOL, f(), f(1).position.x, 44, 240, 2)
	_press([DOWN, B], 24)
	check(is_equal_approx(f(1).percent, 12.0), "onda e pozza: un solo danno")
	_battle.add_zone(FieldZone.Kind.POOL, f(), 100, 44, 240, 2)
	step(260)
	check(_battle.zones.is_empty(), "scade")


func test_bubble_foam() -> void:
	var stopping: Array[int] = []
	for foam in [false, true]:
		await start(&"bubble_spirit", &"pyrax")
		f().position.x = 90
		f(1).position.x = 240
		if foam:
			_battle.add_zone(FieldZone.Kind.FOAM, f(), 250, 88, 180, 1)
		step(2)
		f(1).velocity.x = 120
		var ticks := 0
		while f(1).velocity.x > 0.0 and ticks < 100:
			step()
			ticks += 1
		stopping.append(ticks)
	check(stopping[1] > stopping[0], "frena piu' tardi: %s" % [stopping])
	f(1).position.x = 380
	step()
	check(f(1).decel_factor == 1.0 and f(1).accel_factor == 1.0, "ripristino in uscita")
	for own in [false, true]:
		await start(&"bubble_spirit", &"pyrax")
		f().position.x = 200
		f(1).position = Vector2(60, 204)
		if own:
			_battle.add_zone(FieldZone.Kind.FOAM, f(), 200, 88, 180, 1)
		_press([RIGHT, B], 40)
		check(absf(f().position.x - (274.0 if own else 252.0)) < 0.6, "surf: %s" % f().position.x)
	_battle.add_zone(FieldZone.Kind.FOAM, f(), 100, 88, 180, 1)
	check(_battle.zones_of(f(), FieldZone.Kind.FOAM).size() == 1, "una sola pista")


func test_blast_fuses() -> void:
	await start(&"blast_fist", &"pyrax")
	f().position.x = 200
	f(1).position.x = 60
	check(f().charges == 1, "parte con una capsula")
	_press([DOWN, B], 12)
	check(f().charges == 0 and _battle.zones.size() == 1 and _battle.zones[0].position.x == 218.0, "mina posata")
	_press([DOWN, B], 2)
	step(40)
	f().set_charges(1)
	f(1).position.x = 245
	f(1).percent = 0.0
	_press([RIGHT, B], 20)
	check(f().charges == 0 and _battle.zones.size() == 1 and _battle.zones[0].bearer == f(1), "il marchio sostituisce la mina")
	check(is_equal_approx(f(1).percent, 10.0), "danno del pugno: %s" % f(1).percent)
	var left := _battle.zones[0].left
	step(left - 2)
	check(is_equal_approx(f(1).percent, 10.0), "la prima miccia non esplode")
	step(20)
	check(is_equal_approx(f(1).percent, 16.0) and _battle.zones.is_empty(), "il marchio esplode una volta: %s" % f(1).percent)
	await start(&"blast_fist", &"pyrax")
	f().position.x = 200
	f(1).position.x = 60
	_press([RIGHT, B], 20)
	check(f().charges == 1, "a vuoto la capsula resta")


func test_inferno_temper() -> void:
	await start(&"inferno_blade", &"dune_titan")
	f().position.x = 120
	f(1).position.x = 380
	for i in 2:
		_press([B], 100)
	check(f().charges == 2, "due livelli")
	for expected: float in [16.0, 14.0]:
		f().position = Vector2(200, 204)
		f().facing = 1
		f(1).spawn(Vector2(250, 204), -1)
		_press([RIGHT, B], 30)
		check(is_equal_approx(f(1).percent, expected), "fendente: %s" % f(1).percent)
		check(f().charges == 1, "livello residuo: %d" % f().charges)
		step(90)
	step(320)
	check(f().charges == 0, "si raffredda")


func test_tyrant_spines() -> void:
	await start(&"spike_tyrant", &"pyrax")
	check(f().charges == 1, "parte con una spina")
	step(181)
	check(f().charges == 2, "ricresce")
	f().set_charges(3)
	f().receive_hit(_dummy(10.0), 1)
	check(is_equal_approx(f().percent, 9.1), "con tre spine: %s" % f().percent)
	f().spawn(Vector2(200, 204), 1)
	step(3)
	f().set_charges(3)
	f(1).position.x = 240
	f(1).percent = 0.0
	_press([DOWN, B], 20)
	check(is_equal_approx(f(1).percent, 16.0) and f().charges == 0, "+2 per spina: %s" % f(1).percent)
	f().percent = 0.0
	f().receive_hit(_dummy(10.0), 1)
	check(is_equal_approx(f().percent, 10.0), "senza spine: %s" % f().percent)
	step(120)
	f().spawn(Vector2(200, 204), 1)
	step(3)
	f().set_charges(0)
	_press([B], 2)
	check(not f().runner.is_running(), "la scheggia richiede una spina")


func test_plague_seals() -> void:
	await _duel(&"plague_eclipse", &"dune_titan", 34)
	for i in 3:
		_face_off(34)
		f(1).velocity = Vector2.ZERO
		_press([A], 45)
		check(f().ability.seals == i + 1, "sigillo %d: %d" % [i + 1, f().ability.seals])
	f(1).position.x = 60
	_press([DOWN, B], 10)
	f().receive_hit(_dummy(1.0), 1)
	check(f().ability.seals == 3, "interrotta: sigilli intatti")
	step(60)
	f().ability.seals = 3
	f().ability._seal_left = 240
	_press([DOWN, B], 75)
	check(f().ability.seals == 0 and f().ability.form_left > 0, "trasformata")
	_face_off(34)
	f().facing = 1
	f(1).percent = 0.0
	_press([A], 12)
	check(is_equal_approx(f(1).percent, 7.0) and f().ability.seals == 0, "+2 e nessun sigillo: %s" % f(1).percent)
	step(230)
	f().ability.seals = 2
	f().ability._seal_left = 240
	_battle._eliminate(f(1))
	check(f().ability.seals == 0, "spariscono con il KO del bersaglio")


func test_blocked_in_hitstun_and_cooldown() -> void:
	for id: StringName in _roster():
		await start(id, &"pyrax")
		f(1).position.x = 60
		f().receive_hit(_dummy(8.0), 1)
		_fill(f())
		var before := f().ability.icons()
		step(4)
		for keys: Array in [[A], [B], [RIGHT, B], [DOWN, B]]:
			_p1.hold(keys); step()
			check(not f().runner.is_running() and f().ability.icons() == before, "%s: niente mosse in hitstun" % id)
		f().spawn(Vector2(240, 204), 1)
		_p1.hold([]); step(3)
		_fill(f())
		var attack := f().data.special_forward
		f().runner.cooldowns()[attack] = 50
		_p1.hold([RIGHT, B]); step(2)
		check(f().runner.attack != attack, "%s: bloccata dalla ricarica" % id)


func test_respawn_protection_ends_on_attack() -> void:
	await start(&"ember_wing", &"pyrax")
	_battle._eliminate(f())
	step(Battle.RESPAWN_FRAMES + 1)
	check(f().is_alive() and f().invulnerable > 80, "protetta al rientro")
	_press([A], 1)
	check(f().invulnerable == 0, "la protezione finisce attaccando")


func test_double_ko_is_a_draw() -> void:
	await start(&"ember_wing", &"solar_ram", 1)
	f(0).position = Vector2(700, 100)
	f(1).position = Vector2(-300, 100)
	step()
	check(_battle.phase == Battle.Phase.FINISHED and _battle.winner == -1, "pareggio")


func test_ko_clears_entities() -> void:
	await start(&"abyss_leviathan", &"blast_fist")
	_battle.add_zone(FieldZone.Kind.POOL, f(), 150, 44, 240, 2)
	f(1).ability._light(150.0).bearer = f()
	_battle._on_projectile_requested(f().data.special_neutral, f())
	_battle._eliminate(f())
	step()
	check(_battle.zones.is_empty() and _battle.projectiles.is_empty(), "nessun residuo")


func test_mirror_of_every_new_fighter() -> void:
	for id: StringName in _roster():
		await start(id, id)
		f(0).position.x = 90
		f(1).position.x = 390
		var before := f(1).ability.icons()
		check(f(0).ability != f(1).ability, "%s: abilita' distinte" % id)
		_press([B], 40)
		check(f(1).ability.icons() == before and f(1).runner.cooldowns().is_empty(), "%s: contatori indipendenti" % id)


func test_pause_freezes_fuses_and_projectiles() -> void:
	await start(&"blast_fist", &"ember_wing")
	f().ability._light(150.0)
	_battle._on_projectile_requested(f(1).data.special_neutral, f(1))
	var left := _battle.zones[0].left
	var at := _battle.projectiles[0].position
	check(_battle.process_mode != Node.PROCESS_MODE_ALWAYS, "la battaglia segue la pausa")
	get_tree().paused = true
	for i in 10:
		await get_tree().process_frame
	check(_battle.zones[0].left == left and _battle.projectiles[0].position == at, "micce e proiettili fermi")
	get_tree().paused = false


func test_rage_is_optional() -> void:
	await start(&"ember_wing", &"pyrax")
	f().percent = 99.0
	f().receive_hit(_dummy(5.0), 1)
	check(f().rage_left == 0, "senza modalita' non si attiva")
	GameSession.rage_enabled = true
	await start(&"ember_wing", &"pyrax")
	f().percent = 99.0
	f().receive_hit(_dummy(5.0), 1)
	check(f().rage_left == Fighter.RAGE_FRAMES and f().ability.get("_rage_flight_ready") == true, "riserva di volo")
	step(400)
	f().receive_hit(_dummy(5.0), 1)
	check(f().rage_left == 0, "una volta per vita")
	for row: Array in [[&"solar_ram", 1], [&"blast_fist", 2]]:
		await start(row[0], &"pyrax")
		f().percent = 99.0
		f().receive_hit(_dummy(5.0), 1)
		check(f().charges == row[1], "%s: risorsa all'attivazione" % row[0])
	await start(&"plague_eclipse", &"pyrax")
	_face_off(34)
	f().rage_left = 300
	_press([A], 12)
	check(f().ability.seals == 2, "due sigilli")
	await start(&"gale_crown", &"pyrax")
	f().rage_left = 300
	_press([DOWN, B], 10)
	check(f().ability.ring_left == 145, "anello piu' lungo")
	f().spawn(Vector2(200, 204), 1)
	check(f().rage_left == 0, "azzerata al rientro")
	GameSession.rage_enabled = false


# --- Pose base di prova ----------------------------------------------------

func test_base_models_match_manifest() -> void:
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/data/base_models.json"))
	check(manifest.fighters.size() == 14, "14 modelli")
	for entry: Dictionary in manifest.fighters:
		check(_creature(StringName(entry.id)) != null, "%s esiste nel gioco" % entry.id)
		for size: String in ["standard", "grande"]:
			var image := (load("res://creatures/%s/%s/base.png" % [entry.id, "art" if size == "standard" else "large"]) as Texture2D).get_image()
			var expected := Rect2i(entry[size].rect[0], entry[size].rect[1], entry[size].rect[2], entry[size].rect[3])
			# Il manifest di Bubble Spirit include una colonna trasparente in piu' sulla coda.
			var used := image.get_used_rect()
			check(image.get_size() == Vector2i(192, 128) and expected.encloses(used) and expected.size.x - used.size.x <= 1
				and expected.size.y == used.size.y and used.end.y == 105,
				"%s %s: tela o appoggio" % [entry.id, size])


## La stessa sequenza di comandi deve dare la stessa partita con e senza le pose di prova.
func test_base_models_do_not_touch_gameplay() -> void:
	check(not GameSession.test_models, "spenta di default")
	var results: Array = []
	for enabled in [false, true]:
		GameSession.test_models = enabled
		await start(&"storm_fang", &"inferno_blade")
		_face_off(60)
		var trace: Array = []
		for i in 240:
			_p1.hold([RIGHT, A] if i % 50 < 4 else ([UP, B] if i % 50 == 25 else [LEFT] if i % 50 > 40 else []))
			_p2.hold([LEFT, B] if i % 70 < 3 else [])
			step()
			for fighter in _battle.fighters:
				trace.append([fighter.position, fighter.percent, fighter.state, fighter.facing, fighter.hurtbox(),
					fighter.visual.animation, fighter.visual.frame])
				check(fighter.visual.visible != enabled or not fighter.is_alive(), "disegno animato nascosto solo con la prova attiva")
		results.append(trace)
	check(results[0] == results[1], "partita identica")
	var model := f().visual._model
	check(model != null and model.offset == Vector2(0, -41) and model.scale == Vector2.ONE
		and model.flip_h == (f().facing < 0), "posa allineata e specchiata una volta")
	_battle.set_test_models(false)
	check(f().visual.visible and f().visual._model == null, "ripristino")
	# Senza posa corrispondente resta il disegno abituale.
	await start(&"voltyx", &"dune_titan")
	_battle.set_test_models(true)
	check(f().visual.visible and f().visual._model == null and not f(1).visual.visible, "Voltyx resta animato")
	_battle.set_test_models(false)


func test_static_poses_replace_silhouettes() -> void:
	var still: Array[StringName] = []
	for creature in CreatureRegistry.all():
		if creature.static_pose:
			if creature.id in FOURTEEN:
				still.append(creature.id)
			check(creature.sprite_frames.get_frame_texture(&"idle", 0).resource_path == "res://creatures/%s/art/base.png" % creature.id
				and creature.sprite_origin == Vector2(96, 105), "%s: posa e appoggio" % creature.id)
		check(creature.get_portrait().get_size() == Vector2(36, 36) or creature.portrait == null, "%s: ritratto 36x36" % creature.id)
	check(still.size() == 8 and &"shadow_razor" not in still and &"inferno_blade" not in still and &"savage_rex" not in still and &"ember_wing" not in still and &"pyrax" not in still, "otto pose: %s" % [still])
	for facing: int in [1, -1]:
		await start(&"thunder_ape", &"pyrax")
		f(1).position.x = 60 if facing > 0 else 420
		f().facing = facing
		_p1.hold([RIGHT if facing > 0 else LEFT, A]); step(); _p1.hold([])
		var least := 0.0
		var most := 0.0
		while f().runner.is_running():
			var shift := f().visual.position.x * facing
			check(f().visual.position == f().visual.position.round(), "pixel interi")
			least = minf(least, shift)
			most = maxf(most, shift)
			step()
		check(least <= -3.0 and most == 8.0 and f().visual.position == Vector2.ZERO, "si raccoglie e scatta: %s %s" % [least, most])


func test_stages_match_catalog_measures() -> void:
	for id: String in SCENERIES:
		for width in GameSession.STAGE_WIDTHS:
			_stage = id
			_stage_width = width
			await start(&"pyrax", &"gorhorn")
			var tag := "%s %d" % [id, width]
			var arena := _battle.arena
			var left := 240.0 - width * 0.5
			var right := 240.0 + width * 0.5
			check(arena.ground.position == Vector2(left, 203) and arena.ground.end.x == right, "%s: piano" % tag)
			check(arena.limits == Rect2(left - 85, -32, width + 170, 334), "%s: limiti %s" % [tag, arena.limits])
			step(10)
			for i in 2:
				check(f(i).is_on_floor() and absf(f(i).position.y - 203.0) < 0.2 and absf(f(i).position.x - [128.0, 352.0][i]) < 1.0,
					"%s: appoggio iniziale %s" % [tag, f(i).position])
			# Ai due estremi restano appoggiati e inquadrati.
			f().position = Vector2(left + 12, 203)
			f(1).position = Vector2(right - 12, 203)
			step(5)
			var zoom: float = arena.stage.cam.zoom.x
			for i in 2:
				check(f(i).is_on_floor() and f(i).is_alive(), "%s: in piedi sul bordo" % tag)
				check(absf(f(i).position.x - arena.stage.cam.position.x) * zoom < 240.0, "%s: bordo inquadrato" % tag)
			for point: Vector2 in [Vector2(left - 84, 100), Vector2(right + 84, 100), Vector2(240, -31), Vector2(240, 301)]:
				check(not arena.is_out(point), "%s: ancora dentro %s" % [tag, point])
			for point: Vector2 in [Vector2(left - 86, 100), Vector2(right + 86, 100), Vector2(240, -33), Vector2(240, 303)]:
				check(arena.is_out(point), "%s: fuori %s" % [tag, point])


func test_stage_platform_is_one_way() -> void:
	_stage = "crystal"
	await start(&"pyrax", &"gorhorn")
	step(5)
	var edge := _battle.arena.ground.end.x
	for fall: float in [60.0, 320.0, 900.0]:
		f().position = Vector2(edge - 6, 120)
		f().velocity = Vector2(0, fall)
		step(90)
		check(f().is_on_floor() and absf(f().position.y - 203.0) < 0.2, "atterra sul bordo a %d: %s" % [fall, f().position])
	f().position = Vector2(300, 262)
	f().velocity = Vector2(0, -420)
	var highest := 999.0
	for i in 120:
		step()
		highest = minf(highest, f().position.y)
	check(highest < 200.0 and f().is_on_floor(), "risale dal basso e si appoggia: %s" % highest)


func test_stage_knockout_and_camera() -> void:
	_stage = "moga"
	_stage_width = 640
	await start(&"pyrax", &"gorhorn")
	f().position = Vector2(-60, 203)
	step(60)
	check(f().is_alive(), "fuori dal vecchio schermo ma ancora in gioco")
	var before: Vector2 = _battle.arena.stage.cam.position
	f().position = Vector2(-200, 150)
	step(2)
	check(not f().is_alive() and f().lives == 2 and before != Vector2.ZERO, "eliminato oltre il limite")
	step(80)
	check(absf(_battle.arena.stage.cam.position.x - f(1).position.x) < 4.0, "segue il superstite: %s" % _battle.arena.stage.cam.position)
	step(30)
	check(f().is_alive() and f().percent == 0.0 and f().position.x > 0.0, "rientra")
	# Eliminazione simultanea all'ultima vita: pareggio.
	await start(&"pyrax", &"gorhorn", 1)
	f().position = Vector2(-200, 100)
	f(1).position = Vector2(700, 100)
	step(2)
	check(_battle.phase == Battle.Phase.FINISHED and _battle.winner == -1, "pareggio")
	step(60)


func test_stage_choice_is_kept_and_validated() -> void:
	GameSession.set_stage("forest", 800)
	check(GameSession.stage_id == "forest" and GameSession.stage_width == 800, "scelta memorizzata")
	GameSession.set_stage("sconosciuta", 123)
	check(GameSession.stage_id == "plains" and GameSession.stage_width == 640, "valori predefiniti")


func test_every_creature_fights_on_a_stage() -> void:
	seed(7)
	var all := CreatureRegistry.all()
	for i in range(0, all.size(), 2):
		_stage = SCENERIES[(i / 2) % SCENERIES.size()]
		_stage_width = GameSession.STAGE_WIDTHS[(i / 2) % 3]
		await start(all[i].id, all[(i + 1) % all.size()].id)
		for n in 45:
			for p: ScriptedInput in [_p1, _p2]:
				p.hold([[LEFT, RIGHT, UP, DOWN].pick_random(), [A, B, UP].pick_random()])
			step(14)
			_p1.hold([])
			_p2.hold([])
			step(6)
		for k in 2:
			check(is_finite(f(k).position.x) and (not f(k).is_alive() or not _battle.arena.is_out(f(k).center())), "%s su %s" % [f(k).data.id, _stage])


func test_idle_set_loops_at_declared_pace() -> void:
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/data/idle.json"))
	check(spec.fighters.size() == 14, "14 attese")
	for entry: Dictionary in spec.fighters:
		var id := StringName(entry.id)
		var data := _creature(id)
		if data.idle_set == null:
			continue # Scollegata con tools/art/use_idle.gd.
		await start(id, id)
		var ticks := int(entry.frame_ticks)
		f()._set_state(Fighter.State.IDLE)
		for i in 16 * ticks + ticks:
			f().visual.refresh()
			var expected := f().state_frame / ticks % 16
			check(f().visual.animation == &"idle" and f().visual.frame == expected, "%s tick %d: posa %d" % [id, f().state_frame, f().visual.frame])
			step()
		# I due versi sono speculari rispetto ai piedi.
		check(f().visual.offset == Vector2(-96, -105) and f(1).visual.offset == Vector2(-96, -105) and f(1).visual.flip_h, "%s: appoggio" % id)
		# Le altre animazioni sono ancora quelle della creatura.
		for anim in data.sprite_frames.get_animation_names():
			if anim == &"idle":
				continue
			var shown := data.shown_frames()
			check(shown.get_frame_count(anim) == data.sprite_frames.get_frame_count(anim), "%s %s: pose" % [id, anim])
			if not data.static_pose:
				check(shown.get_frame_texture(anim, 0) == data.sprite_frames.get_frame_texture(anim, 0), "%s %s: disegno" % [id, anim])
		check(data.sprite_frames != data.shown_frames(), "%s: risorsa originale intatta" % id)


func test_idle_set_leaves_and_returns() -> void:
	for id: StringName in [&"solar_ram", &"gale_crown"]:
		await start(id, &"pyrax")
		var origin := f().data.sprite_origin
		_p1.hold([RIGHT]); step(4)
		check(f().visual.animation == &"walk" and f().visual.offset == -origin, "%s: cammina con il proprio appoggio" % id)
		_p1.hold([]); step(30)
		check(f().visual.animation == &"idle" and f().visual.offset == Vector2(-96, -105), "%s: torna in attesa" % id)
		_p1.hold([A]); step(); _p1.hold([])
		check(f().visual.animation == f().data.clip(f().runner.attack.animation), "%s: attacco immediato" % id)
		step(60)
		_p1.hold([UP]); step(8); _p1.hold([])
		check(f().visual.animation == f().data.clip(&"jump"), "%s: salto" % id)
		step(90)
		check(f().visual.animation == &"idle", "%s: attesa dopo l'atterraggio" % id)


# --- Classic -------------------------------------------------------------

const FOURTEEN: Array[StringName] = [&"ember_wing", &"dune_titan", &"storm_fang", &"abyss_leviathan", &"savage_rex",
	&"blast_fist", &"shadow_razor", &"inferno_blade", &"thunder_ape", &"bubble_spirit", &"spike_tyrant",
	&"plague_eclipse", &"gale_crown", &"solar_ram"]


func _classic_duel(p1: StringName, p2: StringName, gap := 0.0, side := 1) -> void:
	await start(p1, p2)
	if gap > 0.0:
		_place_duel(gap, side)


## side 1: il primo giocatore a sinistra; -1: a destra.
func _place_duel(gap: float, side := 1, center := 240.0) -> void:
	f().position.x = center - gap * 0.5 * side
	f(1).position.x = center + gap * 0.5 * side
	_battle._order = side
	step(2)


## Un tick con i comandi dati, rilasciati subito dopo.
func _tap(keys: Array, who: ScriptedInput = null) -> void:
	var pad := who if who else _p1
	pad.hold(keys)
	step()
	pad.hold([])


func _touching(id: StringName, rival: StringName) -> float:
	var gap := 0.0
	for creature: CreatureData in [_creature(id), _creature(rival)]:
		var half := creature.stats.hurtbox_size.x * 0.5
		gap += half + maxf(creature.front - half, 0.0) * _shared_rules.front_share
	return gap


func test_classic_reference_combo() -> void:
	for side: int in [1, -1]:
		for finish: Array in [[&"", 17.0, &"chain_3"], [UP, 18.0, &"normal_up"], [DOWN, 17.0, &"normal_down"]]:
			await _classic_duel(&"ember_wing", &"dune_titan", 58.0, side)
			check(f(1).hit_points() == 164.0, "i PV della creatura")
			for tick in 40:
				var keys: Array = [A] if tick in [0, 6, 14] else []
				if tick == 14 and finish[0] != &"":
					keys.append(finish[0])
				_p1.hold(keys)
				step()
				if tick == 25:
					check(f().chain_stage == 3 and f().runner.attack.slot == finish[2], "finale %s: %s" % [finish[2], f().chain_stage])
			check(is_equal_approx(f(1).percent, finish[1]), "lato %d %s: %s danni" % [side, finish[2], f(1).percent])


## Tutte le catene di tutti contro tutti, nei due versi, a contatto dei corpi.
func _all_chains(ids: Array) -> void:
	var count := 0
	for id: StringName in ids:
		for rival in FOURTEEN:
			await _classic_duel(id, rival)
			for side: int in [1, -1]:
				for finish: Variant in [null, UP, DOWN]:
					for i in 2:
						f(i).spawn(_battle._spawn_point(i), 1)
					_place_duel(_touching(id, rival), side)
					var data := f().data
					var last := data.chain_3 if finish == null else (data.normal_up if finish == UP else data.normal_down)
					_tap([A])
					var guard := 0
					var stages := [1]
					var pressed := 1
					while f().state == Fighter.State.ATTACK and guard < 90:
						var keys: Array = []
						if f().chain_stage == pressed and pressed < 3 and f()._contact_frame >= 0:
							pressed += 1
							keys = [A] if pressed < 3 or finish == null else [A, finish]
						_p1.hold(keys)
						step()
						if f().chain_stage != 0 and f().chain_stage != stages[-1]:
							stages.append(f().chain_stage)
						guard += 1
					_p1.hold([])
					var raw := data.normal_neutral.damage + data.chain_2.damage + last.damage
					# Resistenze (spine) a parte: conta che siano arrivati tutti e tre.
					check(stages == [1, 2, 3] and f(1).percent >= raw * 0.9 and f(1).percent <= raw + 0.01,
						"%s su %s lato %d %s: %s %s/%s" % [id, rival, side, finish, stages, f(1).percent, raw])
					count += 1
	check(count == ids.size() * 14 * 6, "catene provate: %d" % count)


func test_classic_every_chain_a() -> void:
	await _all_chains(FOURTEEN.slice(0, 4))


func test_classic_every_chain_b() -> void:
	await _all_chains(FOURTEEN.slice(4, 8))


func test_classic_every_chain_c() -> void:
	await _all_chains(FOURTEEN.slice(8, 11))


func test_classic_every_chain_d() -> void:
	await _all_chains(FOURTEEN.slice(11, 14))


func test_classic_single_press_and_whiff() -> void:
	await _classic_duel(&"ember_wing", &"dune_titan", 58.0)
	_p1.hold([A]); step(60)
	check(is_equal_approx(f(1).percent, 6.0) and f().state != Fighter.State.ATTACK, "A tenuto: un solo colpo, %s" % f(1).percent)
	# A vuoto la serie non prosegue.
	await _classic_duel(&"ember_wing", &"dune_titan", 200.0)
	_tap([A]); step(3); _tap([A])
	while f().state == Fighter.State.ATTACK:
		check(f().runner.attack.slot == &"normal_neutral" and f().chain_stage == 1, "nessun seguito a vuoto")
		step()
	# Oltre la finestra di 8 tick il seguito non parte.
	for late: int in [8, 9]:
		await _classic_duel(&"ember_wing", &"dune_titan", 58.0)
		_tap([A])
		while f()._contact_frame < 0:
			step()
		while f().runner.frame - f()._contact_frame < late - 1:
			step()
		_tap([A])
		check((f().chain_stage == 2) == (late == 8), "pressione a %d tick dal contatto: %d" % [late, f().chain_stage])


## Senza seguito il rivale torna libero 4 tick prima, anche stretto al muro.
func test_classic_no_wall_loop() -> void:
	for id in FOURTEEN:
		await _classic_duel(id, &"dune_titan")
		for spot: float in [240.0, 545.0]:
			f().spawn(_battle._spawn_point(0), 1)
			f(1).spawn(_battle._spawn_point(1), -1)
			var gap := _touching(id, &"dune_titan")
			f(1).position.x = spot
			f().position.x = spot - gap
			step(2)
			_tap([A])
			while f()._contact_frame < 0 and f().state == Fighter.State.ATTACK:
				step()
			check(f(1).state == Fighter.State.HITSTUN, "%s: a segno" % id)
			var free_at := [0, 0]
			for tick in 80:
				step()
				for i in 2:
					if free_at[i] == 0 and f(i).state not in [Fighter.State.ATTACK, Fighter.State.HITSTUN]:
						free_at[i] = tick
			check(free_at[0] - free_at[1] >= 4, "%s a %d: attaccante %d, difensore %d" % [id, spot, free_at[0], free_at[1]])
			# Il difensore al muro puo' davvero agire prima del colpo successivo.
			f().spawn(_battle._spawn_point(0), 1)
			f(1).spawn(_battle._spawn_point(1), -1)
			f(1).position.x = spot
			f().position.x = spot - gap
			step(2)
			_tap([A])
			var escaped := false
			for tick in 120:
				# Preme di nuovo solo da libero: nessuna catena.
				_p1.hold([A] if f().state != Fighter.State.ATTACK and tick % 2 == 0 else [])
				_p2.hold([JUMP] if tick % 2 == 0 else [])
				step()
				escaped = escaped or f(1).state in [Fighter.State.JUMP_SQUAT, Fighter.State.AIR]
			_p1.hold([]); _p2.hold([])
			check(escaped, "%s a %d: il difensore riesce a saltare" % [id, spot])


func test_classic_charge() -> void:
	for data in CreatureRegistry.all():
		if data.id not in FOURTEEN:
			continue
		for held: int in [1, 7, 8, 22, 36, 60]:
			await _classic_duel(data.id, &"pyrax", 46.0 if held > 0 else 0.0)
			_p1.hold([RIGHT, A]); step()
			check(f().state == Fighter.State.CHARGE, "%s: carica" % data.id)
			var ticks := 0
			while f().state == Fighter.State.CHARGE:
				ticks += 1
				if ticks >= held:
					_p1.hold([])
				step()
			_p1.hold([])
			var q := clampf((mini(held, 36) - 8) / 28.0, 0.0, 1.0)
			check(ticks == mini(held, 36), "%s: rilascio a %d" % [data.id, ticks])
			check(f().runner.attack == data.normal_forward and f().runner.extra_recovery == roundi(6 * q)
				and is_equal_approx(f().runner.bonus_damage, data.normal_forward.damage * 0.5 * q), "%s %d tick: bonus %s" % [data.id, held, f().runner.bonus_damage])
			step(20)
			check(is_equal_approx(f(1).percent, data.normal_forward.damage * (1 + 0.5 * q)), "%s %d tick: %s danni" % [data.id, held, f(1).percent])
	# Un colpo la interrompe, senza armatura.
	await _classic_duel(&"ember_wing", &"dune_titan", 58.0)
	_p1.hold([RIGHT, A]); step(2)
	_p2.hold([A]); step(); _p2.hold([]); step(8)
	check(f().state == Fighter.State.HITSTUN and f().percent == 6.0, "carica interrotta")
	step(60)
	check(f(1).percent == 0.0, "nessun colpo dopo l'interruzione")


func test_classic_dodge() -> void:
	for at: int in [2, 3, 8, 9]:
		await _classic_duel(&"ember_wing", &"dune_titan", 70.0)
		_tap([DODGE], _p2)
		while f(1).state_frame < at - 1:
			step()
		# Un colpo attivo proprio in quel tick, largo quanto basta.
		var probe := f().data.normal_neutral.duplicate() as AttackData
		probe.hitbox_size = Vector2(900, 80)
		probe.startup = 1
		f()._begin_attack(probe, Vector2.ZERO)
		f().runner.attack.active = 1
		step()
		check(f(1).percent == (0.0 if at in [3, 8] else 6.0), "schivata al tick %d: %s danni" % [at, f(1).percent])
	await _classic_duel(&"ember_wing", &"dune_titan", 200.0)
	var from := f().position.x
	_p1.hold([DODGE, RIGHT]); step(); _p1.hold([])
	var ticks := 1
	while f().state == Fighter.State.DODGE:
		step()
		ticks += 1
	check(absf(f().position.x - from - 42.0) < 1.0 and ticks == 23, "42 px in 22 tick: %s, %d" % [f().position.x - from, ticks])
	step(20)
	_tap([DODGE]); step(8)
	check(f().state != Fighter.State.DODGE, "in ricarica")
	step(20)
	from = f().position.x
	_tap([DODGE]); step(24)
	check(absf(f().position.x - from + 42.0) < 1.0, "senza direzione arretra: %s" % (f().position.x - from))
	# Non cancella un attacco in corso, non parte in aria ne' da spenta.
	step(60)
	_tap([A]); step(8); _tap([DODGE])
	check(f().state == Fighter.State.ATTACK, "nessuna cancellazione")
	step(40); _tap([JUMP]); step(12); _tap([DODGE])
	check(f().state == Fighter.State.AIR, "solo a terra")
	step(120)
	GameSession.dodge_enabled = false
	_tap([DODGE]); step(2)
	check(f().state != Fighter.State.DODGE and f().dodge_cooldown == 0, "opzione spenta")
	# Non attraversa il rivale e si ferma al muro.
	await _classic_duel(&"ember_wing", &"dune_titan", 60.0)
	_p1.hold([DODGE, RIGHT]); step(); _p1.hold([]); step(25)
	check(f().position.x < f(1).position.x, "nessun attraversamento")
	f().position.x = _battle.arena.ground.position.x + 25
	step(60)
	_p1.hold([DODGE, LEFT]); step(); _p1.hold([]); step(25)
	check(is_equal_approx(f().position.x, _battle.arena.ground.position.x + 23), "muro: %s" % f().position.x)
	# La presa raggiunge chi schiva; il proiettile no.
	await _classic_duel(&"thunder_ape", &"ember_wing", 50.0)
	_p2.hold([DODGE]); _p1.hold([]); step(); _p2.hold([]); step(3)
	f()._begin_attack(f().data.special_down, Vector2.ZERO)
	f().runner.frame = f().data.special_down.startup - 1
	f().position.x = f(1).position.x - 46.0
	step()
	check(f(1).state == Fighter.State.GRABBED, "presa durante la schivata")


func test_classic_aerials_and_sides() -> void:
	for id in FOURTEEN:
		await _classic_duel(id, &"pyrax", 260.0)
		_p1.hold([UP]); step(12)
		check(f().state == Fighter.State.AIR and f().jumps_left == f().stats.max_jumps - 1, "%s: su salta, tenerlo premuto non spende il secondo salto" % id)
		_p1.hold([]); step(90)
		_tap([JUMP]); step(6)
		_tap([DOWN, A])
		check(f().runner.is_running() and f().runner.attack.slot == &"air_down", "%s: colpo in discesa" % id)
		var frame_after := -1
		while f().state == Fighter.State.ATTACK:
			var airborne := not f().is_on_floor()
			step()
			if airborne and f().is_on_floor() and f().state == Fighter.State.ATTACK:
				frame_after = f().runner.frame
				check(frame_after >= f().runner.attack.startup + f().runner.attack.active, "%s: atterrando si chiude" % id)
		step(60)
		# In aria avanti + A e' immediato: niente carica.
		_tap([JUMP]); step(5); _tap([RIGHT, A])
		check(f().state == Fighter.State.ATTACK and f().runner.attack.slot == &"normal_forward", "%s: avanti in aria" % id)
		step(90)
		# Due salti in tutto.
		_tap([JUMP]); step(10); _tap([JUMP]); step(10)
		check(f().jumps_left == 0, "%s: due salti" % id)
		step(150)
	# Saltando sopra la testa si cambia lato e il verso segue.
	await _classic_duel(&"shadow_razor", &"dune_titan", 60.0)
	_p1.hold([RIGHT, JUMP]); step(4); _p1.hold([RIGHT]); step(18); _p1.hold([RIGHT, JUMP]); step(3); _p1.hold([RIGHT]); step(50); _p1.hold([])
	step(20)
	check(f().position.x > f(1).position.x and f().facing == -1 and f(1).facing == 1, "cambio lato: %s %s" % [f().position.x, f(1).position.x])


func test_classic_walls() -> void:
	for stage: Array in [["moga", 374], ["forest", 640], ["crystal", 800]]:
		_stage = stage[0]
		_stage_width = stage[1]
		for index in 7:
			await start(FOURTEEN[index * 2], FOURTEEN[index * 2 + 1])
			var ground := _battle.arena.ground
			for side: int in [-1, 1]:
				for slot: String in ["normal_forward", "special_forward", "special_down", "special_back", "special_up"]:
					for i in 2:
						f(i).spawn(_battle._spawn_point(i), 1)
						f(i).set_charges(f(i).stats.max_charges)
						f(i).runner.reset()
					f().position.x = ground.position.x + 60 if side < 0 else ground.end.x - 60
					f(1).position.x = ground.position.x + 24 if side < 0 else ground.end.x - 24
					_battle._order = side
					_battle.freeze = 0 # Il fermo dell'ultimo colpo rimanderebbe la separazione.
					step(2)
					for i in 2:
						var attack: AttackData = f(i).data.get(slot)
						if f(i).state != Fighter.State.ATTACK and attack.usable_on_ground:
							f(i)._begin_attack(attack, Vector2.ZERO)
						for n in 60:
							step()
							for k in 2:
								var half := f(k).stats.hurtbox_size.x * 0.5
								if f(k).position.x < ground.position.x + half - 0.01 or f(k).position.x > ground.end.x - half + 0.01:
									check(false, "%s %s: fuori dai muri a %s" % [f(k).data.id, slot, f(k).position.x])
							if not f().is_burrowed() and not f(1).is_burrowed() and absf(f().position.y - f(1).position.y) < 10:
								check(absf(f().position.x - f(1).position.x) >= f().half_width() + f(1).half_width() - 0.01, "corpi separati")
					check(f().is_alive() and f(1).is_alive(), "nessuna espulsione")
			step(80)
			check(f().is_on_floor() and f(1).is_on_floor(), "di nuovo a terra")


## La spinta non dipende dai danni gia' subiti e ha un tetto.
func test_classic_push_is_fixed() -> void:
	for id in FOURTEEN:
		var data := _creature(id)
		for slot: String in ["normal_neutral", "normal_up", "normal_down", "normal_forward", "normal_back", "chain_2", "chain_3", "air_down", "special_neutral", "special_up", "special_down", "special_forward", "special_back"]:
			var attack: AttackData = data.get(slot)
			check(Knockback.classic_speed(attack, attack.damage + 8.0, data.stats) <= 250.0, "tetto 250")
	await _classic_duel(&"ember_wing", &"dune_titan", 58.0)
	var travelled: Array[float] = []
	for already: float in [0.0, 120.0]:
		f(1).spawn(_battle._spawn_point(1), -1)
		f().spawn(_battle._spawn_point(0), 1)
		_place_duel(58.0)
		f(1).percent = already
		var from := f(1).position.x
		_p1.hold([RIGHT, A]); step(); _p1.hold([]); step(50)
		travelled.append(f(1).position.x - from)
		check(f(1).percent == already + 9.0, "9 danni")
	check(absf(travelled[0] - travelled[1]) < 0.01 and travelled[0] > 5.0, "stessa spinta: %s" % [travelled])


func test_classic_rounds() -> void:
	await _classic_duel(&"storm_fang", &"storm_fang", 50.0)
	# Doppio KO: nessun punto, stesso round.
	for i in 2:
		f(i).percent = f(i).stats.max_hp - 1.0
	_p1.hold([A]); _p2.hold([A]); step(); _p1.hold([]); _p2.hold([]); step(8)
	check(_battle.phase == Battle.Phase.ROUND_OVER and _battle.rounds_won == [0, 0] and _battle.round_winner == -1, "doppio KO")
	step(Battle.ROUND_RESULT)
	check(_battle.phase == Battle.Phase.COUNTDOWN and _battle.round_number == 1 and f().hit_points() == f().stats.max_hp, "round ripetuto")
	step(Battle.ROUND_INTRO)
	# Round vinto: si azzera tutto cio' che era in campo.
	f().set_charges(2)
	f().dodge_cooldown = 30
	f().runner._cooldowns[f().data.special_forward] = 100
	_battle.add_zone(FieldZone.Kind.POOL, f(1), 240, 44, 240, 2)
	_battle._on_projectile_requested(_creature(&"abyss_leviathan").special_neutral, f(1))
	f(1).percent = f(1).stats.max_hp
	step()
	check(_battle.phase == Battle.Phase.ROUND_OVER and _battle.rounds_won == [1, 0], "un punto")
	var held := f().position
	_p1.hold([RIGHT]); step(40); _p1.hold([])
	check(f().position == held, "simulazione ferma sul risultato")
	step(Battle.ROUND_RESULT)
	check(_battle.round_number == 2 and _battle.zones.is_empty() and _battle.projectiles.is_empty() and f().charges == 0
		and f().dodge_cooldown == 0 and f().runner.cooldowns().is_empty() and f(1).percent == 0.0 and f().velocity == Vector2.ZERO, "campo e risorse azzerati")
	check(absf(f(1).position.x - f().position.x - 108.0) < 0.5, "distanza iniziale")
	step(Battle.ROUND_INTRO)
	f().percent = f().stats.max_hp
	step()
	check(_battle.rounds_won == [1, 1], "un round pari")
	step(Battle.ROUND_RESULT + Battle.ROUND_INTRO)
	check(_battle.round_number == 3, "terzo round")
	f(1).percent = f(1).stats.max_hp + 1.0
	step()
	check(_battle.phase == Battle.Phase.FINISHED and _battle.winner == 0 and _battle.rounds_won == [2, 1], "primo a due")
	step(200)
	check(_battle.phase == Battle.Phase.FINISHED, "resta conclusa")
	await _classic_duel(&"storm_fang", &"abyss_leviathan")
	check(_battle.rounds_won == [0, 0] and _battle.round_number == 1, "rivincita da zero")


func test_classic_grabs_counter_reflect() -> void:
	# Ribaltamento: alle spalle, cambiando lato.
	await _classic_duel(&"thunder_ape", &"dune_titan", 50.0)
	_tap([DOWN, B]); step(60)
	check(f(1).percent == 12.0 and f(1).position.x < f().position.x, "lancio alle spalle: %s" % (f(1).position.x - f().position.x))
	# Anche con le spalle al muro nessuno esce.
	await _classic_duel(&"thunder_ape", &"dune_titan")
	f().position.x = _battle.arena.ground.position.x + 21
	f(1).position.x = f().position.x + 50
	step(2)
	_tap([DOWN, B]); step(60)
	check(f(1).percent == 12.0 and f(1).position.x >= _battle.arena.ground.position.x + 27.9, "presa al muro: %s" % f(1).position.x)
	# Contrattacco anche su un colpo della catena: la serie si spezza.
	await _classic_duel(&"ember_wing", &"shadow_razor", 46.0)
	_tap([A]); step(1)
	_tap([RIGHT, B], _p2)
	_tap([A])
	step(40)
	check(f(1).percent == 0.0 and f().percent == 11.0, "contrattacco: %s %s" % [f().percent, f(1).percent])
	# Riflesso.
	await _classic_duel(&"ember_wing", &"gale_crown", 120.0)
	_tap([DOWN, B], _p2); step(12)
	_tap([B]); step(120)
	check(f(1).percent == 0.0 and f().percent == 10.0, "palla riflessa: %s %s" % [f().percent, f(1).percent])


func test_classic_passives() -> void:
	# Frenesia da 70 PV in giu', anche con Rabbia spenta.
	await _classic_duel(&"savage_rex", &"pyrax", 60.0)
	for lost: float in [83.0, 84.0]:
		f().percent = lost
		check(f().ability.run_factor() == (1.12 if lost >= 84.0 else 1.0), "frenesia a %s" % lost)
	# I colpi della catena contano come normali.
	await _classic_duel(&"plague_eclipse", &"dune_titan", 50.0)
	for tick in 40:
		_p1.hold([A] if tick in [0, 6, 14] else []); step()
	check(f().ability.icons().x == 3, "tre sigilli: %s" % f().ability.icons())
	await _classic_duel(&"solar_ram", &"dune_titan", 50.0)
	for tick in 40:
		_p1.hold([A] if tick in [0, 6, 14] else []); step()
	check(f().charges == 3, "tre finestre: %d" % f().charges)
	# Spine: meno danno prima della spinta.
	await _classic_duel(&"ember_wing", &"spike_tyrant", 56.0)
	f(1).set_charges(3)
	_tap([A]); step(8)
	check(is_equal_approx(f(1).percent, 6.0 * 0.91), "spine: %s" % f(1).percent)
	# Mina: danno ritardato che puo' decidere il round.
	await _classic_duel(&"blast_fist", &"pyrax", 60.0)
	_tap([DOWN, B]); step(20)
	f(1).position.x = f().position.x + 30
	f(1).percent = 146.0
	step(100)
	check(_battle.rounds_won == [1, 0], "KO della mina")


func test_classic_specials_and_random_play() -> void:
	seed(11)
	var fights_with_damage := 0
	for index in 9:
		var all := CreatureRegistry.all()
		_stage = SCENERIES[index % SCENERIES.size()]
		_stage_width = GameSession.STAGE_WIDTHS[index % 3]
		await start(all[index * 2 % all.size()].id, all[(index * 2 + 1 + index / 7) % all.size()].id)
		var ground := _battle.arena.ground
		for n in 220:
			for p: ScriptedInput in [_p1, _p2]:
				p.hold([[LEFT, RIGHT, UP, DOWN].pick_random(), [A, B, JUMP, DODGE, GUARD, A].pick_random()])
			for k in randi_range(2, 14):
				step()
				for i in 2:
					var half := f(i).stats.hurtbox_size.x * 0.5
					if not (f(i).position.x >= ground.position.x + half - 0.01 and f(i).position.x <= ground.end.x - half + 0.01 and f(i).position.y <= ground.position.y + 1.5):
						check(false, "%s fuori: %s" % [f(i).data.id, f(i).position])
			_p1.hold([]); _p2.hold([]); step()
			if _battle.phase == Battle.Phase.FINISHED:
				break
		fights_with_damage += int(f().percent > 0.0 or f(1).percent > 0.0 or _battle.rounds_won != [0, 0])
	check(fights_with_damage >= 6, "si colpiscono: %d su 9" % fights_with_damage)


func test_screen_mode() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ScreenMode.config_path))
	ScreenMode.load_choice()
	check(ScreenMode.fullscreen, "la prima volta si parte a schermo intero")
	ScreenMode.toggle()
	ScreenMode.fullscreen = true
	ScreenMode.load_choice()
	check(not ScreenMode.fullscreen, "la scelta resta salvata")
	for size: Vector2i in [Vector2i(1920, 1080), Vector2i(3840, 2160), Vector2i(2560, 1440), Vector2i(1600, 900), Vector2i(1440, 810)]:
		check(ScreenMode.fits_whole(size), "%s: scala intera" % size)
	for size: Vector2i in [Vector2i(1366, 768), Vector2i(1280, 720), Vector2i(400, 200)]:
		check(not ScreenMode.fits_whole(size), "%s: scala esatta" % size)
	check(ScreenMode.window_size(Vector2i(1920, 1040)) == Vector2i(1440, 810), "finestra 3x")
	check(ScreenMode.window_size(Vector2i(1366, 728)) == Vector2i(960, 540), "finestra 2x")
	check(ScreenMode.window_size(Vector2i(300, 200)) == Vector2i(480, 270), "finestra minima")
	ScreenMode.toggle()


func test_classic_input_defaults_and_old_files() -> void:
	# Chi aveva salvato i Maiusc li ritrova, con il lato giusto.
	for side: KeyLocation in [KEY_LOCATION_LEFT, KEY_LOCATION_RIGHT]:
		var shift := InputEventKey.new()
		shift.physical_keycode = KEY_SHIFT
		shift.location = side
		check(InputConfig.encode(InputConfig.decode(InputConfig.encode(shift), 0)) == InputConfig.encode(shift), "codifica del lato")
	# Un file precedente: L gia' usato per lo speciale, nessun salto salvato.
	var file := ConfigFile.new()
	file.set_value("p1", "up", ["key:%d" % KEY_W, "btn:0", "btn:11"])
	file.set_value("p1", "special", ["key:%d" % KEY_L, "btn:1"])
	file.save(InputConfig.config_path)
	InputConfig.reset_to_defaults(false)
	InputConfig._load()
	check(InputConfig.codes_for(0, &"special", InputConfig.Kind.KEYBOARD) == ["key:%d" % KEY_L], "rimappatura conservata")
	check(InputConfig.codes_for(0, GUARD, InputConfig.Kind.KEYBOARD).is_empty(), "nessun doppione su L")
	check(InputConfig.codes_for(0, GUARD, InputConfig.Kind.GAMEPAD) == ["btn:0"] and "btn:0" not in InputConfig.codes_for(0, &"up", InputConfig.Kind.GAMEPAD), "pad: parata separata da su")
	# Chi aveva spostato il salto ritrova li' la parata.
	file = ConfigFile.new()
	file.set_value("p1", "up", ["key:%d" % KEY_W, "btn:11"])
	file.set_value("p1", "jump", ["key:%d" % KEY_M, "btn:3"])
	file.save(InputConfig.config_path)
	InputConfig.reset_to_defaults(false)
	InputConfig._load()
	check(InputConfig.codes_for(0, GUARD, InputConfig.Kind.KEYBOARD) == ["key:%d" % KEY_M]
		and InputConfig.codes_for(0, GUARD, InputConfig.Kind.GAMEPAD) == ["btn:3"], "la parata eredita il tasto del salto")
	InputConfig.reset_to_defaults(false)
	DirAccess.remove_absolute(InputConfig.config_path)
	# Direzioni opposte annullate.
	await _classic_duel(&"ember_wing", &"pyrax", 200.0)
	_p1.hold([LEFT, RIGHT]); step(5)
	check(f().input.horizontal() == 0 and f().state == Fighter.State.IDLE, "opposti annullati")


## Regole e mosse nuove coincidono con i dati del pacchetto.
func test_classic_data_matches_package() -> void:
	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://rules/classic.json"))
	var rules := GameSession.rules()
	check(rules.hitstop_from == source.hitstop_from and is_equal_approx(rules.hitstop_per_damage, source.hitstop_per_damage)
		and rules.hitstop_max == int(source.hitstop_max), "fermo immagine")
	check(rules.wins == int(source.wins) and rules.hitstop == int(source.hitstop)
		and rules.starting_gap == source.starting_gap, "regole generali")
	check(rules.chain_window == int(source.chain.window) and rules.chain_hitstun == int(source.chain.hitstun)
		and rules.chain_break_gap == int(source.chain.break_gap) and rules.chain_finish_push == source.chain.finish_push, "catena")
	check(is_equal_approx(rules.front_share, source.front.share) and rules.front_ease == source.front.ease, "ingombro")
	for creature in CreatureRegistry.all():
		check(creature.front > 0.0 and creature.front == creature.measure_front(), "%s: rilanciare import_creatures.gd, il disegno e' cambiato" % creature.id)
	check(rules.frenzy_hp == source.frenzy_hp and rules.buried_box == Rect2(-19, -9, 38, 9) and rules.electric_ticks == int(source.electric.ticks)
		and rules.electric_charges == int(source.electric.charges) and rules.electric_speed == source.electric.speed
		and rules.electric_echo == int(source.electric.echo_delay) and rules.electric_mark == int(source.electric.mark_ticks), "elettricita' e scavo")
	for key: String in source.guard:
		check(is_equal_approx(rules.get("guard_" + key), source.guard[key]), "parata: %s" % key)
	check(rules.dodge_cooldown == int(source.dodge.cooldown) and rules.charge_max == int(source.charge.max_ticks), "schivata e carica")
	var compared := 0
	for entry: Dictionary in _roster().values():
		var data := _creature(StringName(entry.id))
		for move: Dictionary in entry.tech:
			var attack: AttackData = data.get(move.id)
			check(attack.damage == move.damage and attack.startup == int(move.startup) and attack.active == int(move.active)
				and attack.recovery == int(move.recovery) and attack.launch_angle == float(move.angle_deg)
				and is_equal_approx(attack.launch_multiplier, move.kb), "%s %s" % [entry.id, move.id])
			compared += 1
	check(compared == CreatureRegistry.all().size() * 3, "mosse confrontate: %d" % compared)


# --- Savage Rex ------------------------------------------------------------

func _rex(rival: StringName, gap: float, side := 1, lost := 0.0) -> void:
	await _classic_duel(&"savage_rex", rival, gap, side)
	f().percent = lost


func _steps_until_free(limit := 150) -> int:
	var count := 0
	while f().state == Fighter.State.ATTACK and count < limit:
		step()
		count += 1
	return count


## Tick per tick contro la simulazione di Prova_Tigrex.html (concept/savage_rex/tracce.json).
func test_classic_rex_matches_reference() -> void:
	for case: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://concept/savage_rex/tracce.json")):
		await _rex(&"savage_rex", case.gap, int(case.side), case.lost)
		var worst := [0.0, 0.0, 0.0, 0.0]
		var wrong := ""
		for i in int(case.steps):
			var input: Dictionary = case.inputs.get(str(i), {})
			var keys: Array = []
			if input.get("normal", false): keys.append(A)
			if input.get("special", false): keys.append(B)
			var x := int(input.get("x", 0)) * int(case.side)
			if x != 0: keys.append(RIGHT if x > 0 else LEFT)
			if input.get("y", 0) != 0: keys.append(UP if input.y < 0 else DOWN)
			_tap(keys)
			var expected: Array = case.trace[i]
			var now := [(f().position.x - 240.0) * case.side, (f(1).position.x - 240.0) * case.side,
				203.0 - f().position.y, 203.0 - f(1).position.y]
			for k in 4:
				worst[k] = maxf(worst[k], absf(now[k] - expected[k]))
			# La simulazione chiude la mossa a fine tick, il gioco all'inizio del successivo: si agisce nello stesso momento.
			var busy := int(f().state in [Fighter.State.ATTACK, Fighter.State.CHARGE])
			var busy_there := maxi(int(expected[5]), int(case.trace[i - 1][5]) if i > 0 else 0)
			if wrong == "" and (not is_equal_approx(f(1).percent, expected[4]) or busy != busy_there
					or _battle.projectiles.size() != int(expected[6])):
				wrong = "passo %d: danno %s/%s, attacco %d/%d, pietre %d/%d" % [i, f(1).percent, expected[4],
					busy, busy_there, _battle.projectiles.size(), expected[6]]
		check(wrong == "", "%s lato %d %s" % [case.name, case.side, wrong])
		check(worst.max() < 2.0, "%s lato %d: scarto massimo %s px" % [case.name, case.side, worst])


func test_classic_rex_roar() -> void:
	var roar := load("res://assets/sounds/roar.wav")
	for side: int in [1, -1]:
		for row: Array in [[58.0, 8.0], [84.0, 8.0], [87.0, 0.0], [150.0, 0.0]]:
			await _rex(&"savage_rex", row[0], side)
			for voice in Sfx._voices:
				voice.stop()
				voice.stream = null
			# Il bersaglio e' anche alle spalle: basta la distanza.
			f().facing = side
			_tap([B])
			if row[0] == 84.0:
				f().facing = -side
			step(70)
			check(f(1).percent == row[1], "urlo a %s: %s" % [row[0], f(1).percent])
			check(Sfx._voices.filter(func(voice: AudioStreamPlayer) -> bool: return voice.stream == roar).size() == 1, "un solo suono")
			if row[1] > 0.0:
				check((f(1).position.x - f().position.x) * side > row[0], "spinta verso l'esterno")
			_tap([B]); step(3)
			check(f().state != Fighter.State.ATTACK, "in ricarica")
	# Sopra la testa, nel raggio; e fuori raggio in alto.
	for row: Array in [[60.0, true], [80.0, false]]:
		await _rex(&"savage_rex", 58.0)
		f()._begin_attack(f().data.special_neutral, Vector2.ZERO)
		f().runner.frame = f().data.special_neutral.startup - 1
		f(1).position = f().position - Vector2(0, row[0])
		f(1).velocity = Vector2.ZERO
		step()
		check((f(1).percent > 0.0) == row[1], "urlo a quota %s" % row[0])
	# Doppio KO e doppio urlo.
	await _rex(&"savage_rex", 60.0)
	f().percent = f().stats.max_hp - 1.0
	f(1).percent = f(1).stats.max_hp - 1.0
	_p1.hold([B]); _p2.hold([B]); step(); _p1.hold([]); _p2.hold([]); step(20)
	check(_battle.round_winner == -1 and _battle.phase == Battle.Phase.ROUND_OVER and _battle.rounds_won == [0, 0], "doppio KO")
	step(Battle.ROUND_RESULT + Battle.ROUND_INTRO)
	check(f().runner.cooldowns().is_empty() and not f().ability.is_frenzied() and not f().ability._spin_queued, "tutto azzerato")
	_tap([B]); step(2)
	check(f().state == Fighter.State.ATTACK, "urlo di nuovo pronto")


func test_classic_rex_rocks() -> void:
	var throw := _creature(&"savage_rex").special_back.startup
	for side: int in [1, -1]:
		var back := LEFT if side > 0 else RIGHT
		# Interrotto un tick prima del lancio.
		await _rex(&"savage_rex", 180.0, side)
		_tap([back, B]); step(throw - 1)
		check(f().runner.frame == throw - 1 and _battle.projectiles.is_empty(), "nessuna pietra un tick prima")
		f().receive_hit(f(1).data.normal_neutral, -side)
		step(60)
		check(_battle.projectiles.is_empty() and f(1).percent == 0.0, "lancio interrotto")
		# Bersaglio addosso: tre pietre, un colpo; nessun danno dalla zampa.
		await _rex(&"savage_rex", 60.0, side)
		_tap([back, B]); step(throw)
		check(f(1).percent == 9.0 and _battle.projectiles.is_empty(), "un solo impatto: %s" % f(1).percent)
		step(60)
		check(f(1).percent == 9.0, "nessun danno aggiuntivo")
		# Scambio: entrambi lanciano, entrambi subiscono una volta.
		await _rex(&"savage_rex", 180.0, side)
		_p1.hold([back, B]); _p2.hold([RIGHT if side > 0 else LEFT, B]); step(); _p1.hold([]); _p2.hold([])
		step(throw)
		check(_battle.projectiles.size() == 6 or f().percent > 0.0, "sei pietre")
		step(80)
		check(f().percent <= 9.0 and f(1).percent <= 9.0, "scambio: %s %s" % [f().percent, f(1).percent])
	# Schivata e fine del volo.
	await _rex(&"savage_rex", 180.0)
	_tap([LEFT, B])
	while _battle.projectiles.is_empty():
		step()
	while f(1).position.x - _battle.projectiles[0].position.x > 56.0:
		step()
	f(1).input.cancel_opposites = true
	_tap([DODGE], _p2)
	step(3)
	var at_dodge := f(1).percent
	check(at_dodge == 0.0, "schivata")
	step(80)
	check(_battle.projectiles.is_empty(), "pietre rimosse")
	# Muro e fine round.
	await _rex(&"savage_rex", 58.0)
	f().position.x = _battle.arena.ground.position.x + 25
	f(1).position.x = f().position.x + 300
	_battle._order = 1.0
	step(2)
	_tap([LEFT, B]); step(throw + 2)
	check(_battle.projectiles.size() == 3, "tre pietre in volo")
	f(1).percent = f(1).stats.max_hp
	step(1 + Battle.ROUND_RESULT)
	check(_battle.projectiles.is_empty(), "nessuna pietra nel nuovo round")
	# Riflessione: la pietra cambia proprietario, il lancio resta un colpo solo.
	await _rex(&"gale_crown", 180.0)
	_tap([DOWN, B], _p2); step(20)
	_tap([LEFT, B]); step(140)
	check(f().percent + f(1).percent == 9.0 and (f().percent == 9.0 or f(1).percent == 9.0), "riflessa: %s %s" % [f().percent, f(1).percent])


func test_classic_rex_charge_spin() -> void:
	for side: int in [1, -1]:
		var ahead := RIGHT if side > 0 else LEFT
		# Senza contatto il seguito non parte.
		await _rex(&"savage_rex", 260.0, side)
		_tap([ahead, B])
		for i in 44:
			_tap([DOWN, B] if i % 3 == 0 else [])
			if f().state == Fighter.State.ATTACK:
				check(f().runner.attack.slot == &"special_forward", "nessuna rotazione a vuoto")
		check(f(1).percent == 0.0, "a vuoto")
		# Rotazione in ricarica: la carica resta sola.
		await _rex(&"savage_rex", 120.0, side)
		f().runner._cooldowns[f().data.special_down] = 100
		_tap([ahead, B]); step(20); _tap([DOWN, B]); step(60)
		check(f(1).percent == 14.0, "rotazione in ricarica: %s" % f(1).percent)
		# Troppo tardi, poi l'ultimo tick utile.
		for late: int in [8, 9]:
			await _rex(&"savage_rex", 120.0, side)
			_tap([ahead, B])
			while f()._contact_frame < 0:
				step()
			while f().runner.frame - f()._contact_frame < late - 1:
				step()
			var spin := f().data.special_down
			_tap([DOWN, B])
			check((f().runner.attack == spin) == (late == 8), "seguito a %d tick" % late)
			check(not f().runner.cooldowns().has(spin), "ricarica non ancora consumata")
			if late == 8:
				step(spin.startup)
				check(f().runner.cooldowns().has(spin), "ricarica dal primo tick attivo")
		# Rivale in salto sopra la carica.
		await _rex(&"savage_rex", 120.0, side)
		_tap([JUMP], _p2); step(10); _tap([ahead, B]); step(5)
		f(1).position.y = 110.0
		f(1).velocity = Vector2.ZERO
		step(12)
		check(f(1).percent == 0.0, "passa sotto chi salta")
		# Rivale con le spalle al muro: nessuno esce e la rotazione arriva.
		await _rex(&"savage_rex", 120.0, side)
		var ground := _battle.arena.ground
		f(1).position.x = ground.end.x - 25 if side > 0 else ground.position.x + 25
		f().position.x = f(1).position.x - 120 * side
		step(2)
		_tap([ahead, B])
		while f()._contact_frame < 0:
			step()
		step(2); _tap([DOWN, B]); step(70)
		check(f(1).percent == 25.0, "al muro: %s" % f(1).percent)
		for i in 2:
			check(f(i).position.x >= ground.position.x + 24.9 and f(i).position.x <= ground.end.x - 24.9, "dentro i muri")
		# Carica contro il muro a vuoto: si ferma e completa il recupero.
		await _rex(&"savage_rex", 58.0, side)
		f(1).position.x = ground.position.x + 25 if side > 0 else ground.end.x - 25
		f().position.x = ground.end.x - 60 if side > 0 else ground.position.x + 60
		_battle._order = -side
		step(3)
		f().facing = side
		f()._begin_attack(f().data.special_forward, Vector2.ZERO)
		var spent := _steps_until_free()
		check(spent == f().data.special_forward.total_frames(), "recupero completo al muro: %d, contatto %d" % [spent, f()._contact_frame])


func test_classic_rex_frenzy_rage_leap() -> void:
	await _rex(&"dune_titan", 200.0)
	for lost: float in [83.9, 84.0]:
		f().percent = lost
		step()
		check(f().ability.is_frenzied() == (lost >= 84.0) and (f().visual.modulate != Color.WHITE) == (lost >= 84.0), "Frenesia e tinta a %s" % (154.0 - lost))
	# Rage: una volta, 360 tick, raggio 48.
	GameSession.rage_enabled = true
	for gap: float in [76.0, 82.0, 88.0]:
		for raging in [false, true]:
			await _rex(&"savage_rex", gap)
			if raging:
				f().percent = 99.0
				step()
				check(f().rage_left == 360, "Rage per 360 tick")
				step(GameSession.rules().cut_ticks)
			f()._begin_attack(f().data.special_down, Vector2.ZERO)
			step(f().data.special_down.startup + 9)
			check((f(1).percent > 0.0) == (gap < 79.0 or raging and gap < 85.0), "rotazione a %s, Rage %s: %s" % [gap, raging, f(1).percent])
	GameSession.rage_enabled = false
	# Balzo: una volta per fase aerea, si ripristina atterrando.
	await _rex(&"dune_titan", 300.0)
	_tap([UP, B])
	var total := f().data.special_up.total_frames()
	var touched := false
	for i in total + 1:
		step()
		touched = touched or (i > 15 and f().is_on_floor())
	check(touched == (total > 45), "con i tempi di prova atterra durante il recupero: %s" % touched)
	_tap([UP, B]); step(2)
	check(touched or f().state != Fighter.State.ATTACK, "nessun secondo balzo in volo")
	_tap([UP, B]); step(2)
	check(not (f().state == Fighter.State.ATTACK and f().runner.frame < 5), "nessun secondo balzo in volo")
	step(90)
	_tap([UP, B]); step(2)
	check(f().state == Fighter.State.ATTACK, "di nuovo disponibile a terra: %s" % f().state)
	# Codata: due lati, solo in basso.
	for row: Array in [[58.0, 0.0, 8.0], [-58.0, 0.0, 8.0], [58.0, 40.0, 0.0]]:
		await _rex(&"savage_rex", 200.0)
		f()._begin_attack(f().data.normal_back, Vector2.ZERO)
		f().runner.frame = f().data.normal_back.startup - 1
		f(1).position = f().position + Vector2(row[0], -row[1])
		f(1).velocity = Vector2.ZERO
		_battle._order = signf(row[0])
		step()
		check(f(1).percent == row[2], "codata a %s: %s" % [row, f(1).percent])
	# Oltrepassato con un salto, il fronte si aggiorna.
	await _rex(&"dune_titan", 60.0)
	f(1).position.x = f().position.x - 100
	_battle._order = -1.0
	step(2)
	check(f().facing == -1, "fronte corretto")


# --- Beta 03: Ember Wing, Dune Titan e Savage Rex ---------------------------

const BETA: Array[StringName] = [&"ember_wing", &"dune_titan", &"savage_rex", &"storm_fang"]
## Set animati completi: ai quattro della Beta, che hanno anche le tracce di confronto, si aggiungono i nuovi.
const COMPLETE: Array[StringName] = [&"ember_wing", &"dune_titan", &"savage_rex", &"storm_fang", &"inferno_blade", &"shadow_razor"]


## Riporta i due in piedi, senza residui, alla distanza data.
func _reset_duel(gap: float, side := 1, center := 240.0) -> void:
	for projectile in _battle.projectiles:
		projectile.queue_free()
	_battle.projectiles.clear()
	_battle.freeze = 0
	_battle.cut_tick = -1
	for i in 2:
		f(i).spawn(_battle._spawn_point(i), 1)
	_place_duel(gap, side, center)


func _keys_of(input: Dictionary, side: int) -> Array:
	var keys: Array = []
	if input.get("normal", false): keys.append(A)
	if input.get("special", false): keys.append(B)
	if input.get("y", 0) != 0: keys.append(UP if input.y < 0 else DOWN)
	var x := int(input.get("x", 0)) * side
	if x != 0: keys.append(RIGHT if x > 0 else LEFT)
	return keys


## Sospende il primo giocatore a "height" pixel dal suolo, gia' libero di agire in aria.
func _lift(height: float) -> void:
	f().position.y = 203.0 - height
	f().velocity = Vector2.UP
	f().move_and_slide() # Aggiorna il contatto con il pavimento.
	f().position.y = 203.0 - height
	f().velocity = Vector2.ZERO
	f()._set_state(Fighter.State.AIR)


## Tick per tick contro la simulazione di Beast_Clash_Beta.html (concept/beta/tracce.json).
func _match_beta(attacker: StringName, rival: StringName, file := "res://concept/beta/tracce.json", least := 32) -> void:
	var count := 0
	await _classic_duel(attacker, rival, 58.0)
	for case: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(file)):
		if case.a != attacker or case.b != rival:
			continue
		var side := int(case.side)
		var center: float = 240.0 + case.get("mid", 0.0) * side
		_reset_duel(case.gap, side, center)
		var raging: bool = case.get("rage", false)
		f().percent = case.lost[0]
		f(1).percent = case.lost[1]
		GameSession.rage_enabled = raging
		f().set_charges(int(case.get("volt", 0)))
		if attacker == &"storm_fang":
			f().ability.power = int(case.get("power", 0))
		if case.h > 0:
			_lift(case.h)
		var tag := "%s-%s %s lato %d" % [attacker, rival, case.name, side]
		var worst := [0.0, 0.0, 0.0, 0.0]
		var wrong := ""
		# Ogni colpo a segno aggiunge al massimo un paio di pixel di differenza sulla spinta.
		var hits := 0
		for i in int(case.steps):
			if i > 0 and case.trace[i][5] > case.trace[i - 1][5]:
				hits += 1
			var keys := _keys_of(case.inputs.get(str(i), {}), side)
			if i > 0 and i <= int(case.inputs.get("hold", 0)):
				keys.append(A)
			if i > 0 and i <= int(case.inputs.get("special_hold", 0)):
				keys.append(B)
			_p1.hold(keys)
			_p2.hold(_keys_of(case.rival.get(str(i), {}), side))
			var frozen := _battle.freeze > 0 or _battle.in_cut()
			step()
			var row: Array = case.trace[i]
			var now := [(f().position.x - center) * side, (f(1).position.x - center) * side, 203.0 - f().position.y, 203.0 - f(1).position.y]
			for k in 4:
				worst[k] = maxf(worst[k], absf(now[k] - row[k]))
			var busy := int(f().state in [Fighter.State.ATTACK, Fighter.State.CHARGE])
			# La simulazione chiude la mossa a fine tick, il gioco all'inizio del successivo.
			var there := int(row[6])
			if i > 0 and row[4] == case.trace[i - 1][4]:
				there = maxi(there, int(case.trace[i - 1][6]))
			if frozen or _battle.freeze > 0 or _battle.in_cut():
				there = busy
			var storm := attacker == &"storm_fang"
			var volts := f().charges if storm else 0
			var seen := [f().percent, f(1).percent, busy, _battle.projectiles.size(), int(f().is_burrowed()), f(1).poison_left, volts, f().ability.power if storm else 0]
			var expected := [row[4], row[5], there, int(row[7]), int(row[8]), int(row[9]), int(row[-2]), int(row[-1])]
			if raging:
				seen.append_array([f().rage_left, f(1).rage_left, _battle.cut_tick])
				expected.append_array([int(row[10]), int(row[11]), int(row[12])])
			if wrong == "":
				for k in seen.size():
					if not is_equal_approx(seen[k], expected[k]):
						wrong = "passo %d: %s invece di %s" % [i, seen, expected]
						break
		_p1.hold([]); _p2.hold([])
		count += 1
		check(wrong == "", "%s %s" % [tag, wrong])
		check(worst.max() < 2.5 + maxi(hits - 1, 0) + (2.0 if case.get("power", 0) > 0 else 0.0), "%s: scarto %s px" % [tag, worst])
	check(count >= least, "tracce: %d" % count)


func test_classic_beta_reference_ember_vs_ember() -> void:
	await _match_beta(&"ember_wing", &"ember_wing")


func test_classic_beta_reference_ember_vs_dune() -> void:
	await _match_beta(&"ember_wing", &"dune_titan")


func test_classic_beta_reference_ember_vs_rex() -> void:
	await _match_beta(&"ember_wing", &"savage_rex")


func test_classic_beta_reference_dune_vs_ember() -> void:
	await _match_beta(&"dune_titan", &"ember_wing")


func test_classic_beta_reference_dune_vs_dune() -> void:
	await _match_beta(&"dune_titan", &"dune_titan")


func test_classic_beta_reference_dune_vs_rex() -> void:
	await _match_beta(&"dune_titan", &"savage_rex")


func test_classic_beta_reference_rex_vs_ember() -> void:
	await _match_beta(&"savage_rex", &"ember_wing")


func test_classic_beta_reference_rex_vs_dune() -> void:
	await _match_beta(&"savage_rex", &"dune_titan")


func test_classic_beta_reference_rex_vs_rex() -> void:
	await _match_beta(&"savage_rex", &"savage_rex")


func test_classic_beta_reference_ember_vs_storm() -> void:
	await _match_beta(&"ember_wing", &"storm_fang")


func test_classic_beta_reference_dune_vs_storm() -> void:
	await _match_beta(&"dune_titan", &"storm_fang")


func test_classic_beta_reference_rex_vs_storm() -> void:
	await _match_beta(&"savage_rex", &"storm_fang")


func test_classic_beta_reference_storm_vs_ember() -> void:
	await _match_beta(&"storm_fang", &"ember_wing")


func test_classic_beta_reference_storm_vs_dune() -> void:
	await _match_beta(&"storm_fang", &"dune_titan")


func test_classic_beta_reference_storm_vs_rex() -> void:
	await _match_beta(&"storm_fang", &"savage_rex")


func test_classic_beta_reference_storm_vs_storm() -> void:
	await _match_beta(&"storm_fang", &"storm_fang")


func _set_folder(id: StringName) -> String:
	return "res://creatures/%s/art/" % id


func test_classic_beta_clips() -> void:
	for id in COMPLETE:
		var data := _creature(id)
		var clips: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_set_folder(id) + "clips.json"))
		check(data.sprite_frames.get_animation_names().size() == clips.size() and clips.size() == {&"ember_wing": 25, &"inferno_blade": 25, &"shadow_razor": 26}.get(id, 24), "%s: clip" % id)
		for anim: String in clips:
			for i in clips[anim].frames.size():
				var texture := data.sprite_frames.get_frame_texture(anim, i) as AtlasTexture
				var cell := int(clips[anim].frames[i][0]) - int(clips[anim].get("first_id", 0))
				var columns := texture.atlas.get_width() / 192
				check(texture.region == Rect2(cell % columns * 192, cell / columns * 128, 192, 128)
					and data.sprite_frames.get_frame_duration(anim, i) == clips[anim].frames[i][1], "%s %s posa %d" % [id, anim, i])
		await _classic_duel(id, &"storm_fang")
		# Ogni mossa mostra a ogni tick il disegno indicato, poi tiene l'ultimo.
		for slot: String in ["normal_neutral", "normal_up", "normal_down", "normal_forward", "normal_back", "chain_2", "chain_3", "air_down",
				"special_neutral", "special_up", "special_down", "special_forward", "special_back"]:
			for side: int in [1, -1]:
				_reset_duel(300.0, side)
				f()._begin_attack(data.get(slot), Vector2.ZERO)
				f().runner.extra_recovery = 6
				var clip: Dictionary = clips[f().runner.attack.slot]
				while f().state == Fighter.State.ATTACK:
					f().visual.refresh()
					var left := f().ability.shown_tick(f().runner.frame)
					var pose := 0
					while pose < clip.frames.size() - 1 and left >= int(clip.frames[pose][1]):
						left -= int(clip.frames[pose][1])
						pose += 1
					if f().visual.animation != StringName(f().runner.attack.slot) or f().visual.frame != pose or not f().visual.visible:
						check(false, "%s %s tick %d: %s %d invece di %d" % [id, slot, f().runner.frame, f().visual.animation, f().visual.frame, pose])
					step()
				check(f().visual.flip_h == (side < 0) and f().visual.offset == Vector2(-96, -105), "%s %s: piedi e verso" % [id, slot])


func test_classic_beta_walk_run_land() -> void:
	for id in COMPLETE:
		var steps := _creature(id).sprite_frames.get_frame_count(&"walk")
		var land: int = JSON.parse_string(FileAccess.get_file_as_string(_set_folder(id) + "clips.json")).land.ticks
		for side: int in [1, -1]:
			await _classic_duel(id, &"storm_fang", 400.0, side)
			var ahead := RIGHT if side > 0 else LEFT
			for row: Array in [[ahead, 1], [LEFT if side > 0 else RIGHT, steps - 1]]:
				step(40)
				_p1.hold([row[0]]); step(12)
				var seen: Array[int] = []
				for i in 24:
					step()
					if seen.is_empty() or seen[-1] != f().visual.frame:
						seen.append(f().visual.frame)
				check(f().visual.animation == &"walk" and posmod(seen[1] - seen[0], steps) == row[1], "%s camminata: %s" % [id, seen])
				_p1.hold([])
			step(40)
			_p1.hold([ahead]); step(2); _p1.hold([]); step(2); _p1.hold([ahead]); step(14)
			check(f().state == Fighter.State.RUN and f().visual.animation == &"run", "%s corsa" % id)
			_p1.hold([]); step(60)
			var clips := {}
			_tap([JUMP])
			for i in 100:
				step()
				clips[f().visual.animation] = clips.get(f().visual.animation, 0) + 1
			check(clips.has(&"jump") and clips.has(&"fall") and absi(clips.get(&"land", 0) - land) <= 1 and f().visual.animation == &"idle", "%s salto: %s" % [id, clips])
		_tap([DODGE])
		check(f().visual.animation == &"dodge", "schivata")
		step(80)
		_p1.hold([LEFT, A]); step(30)
		check(f().state == Fighter.State.CHARGE and f().visual.animation == &"charge" and f().visual.frame > 1, "%s carica" % id)
		_p1.hold([])


func test_classic_beta_venom() -> void:
	# Entrambi gli attacchi applicano il veleno per 180 tick.
	for row: Array in [[DOWN, 67.0, 7.0, 180], [LEFT, 67.0, 9.0, 180]]:
		await _classic_duel(&"ember_wing", &"dune_titan", row[1])
		_tap([row[0], A])
		for i in 45:
			if f(1).percent > 0.0:
				break
			step()
		check(f(1).percent == row[2] and f(1).poison_left == row[3], "colpo e veleno: %s %s" % [f(1).percent, f(1).poison_left])
		_battle.freeze = 0
		step(59)
		check(f(1).percent == row[2], "primo PV al tick 60")
		step()
		check(f(1).percent == row[2] + 1.0, "un PV al secondo")
		step(row[3] - 61)
		check(f(1).percent == row[2] + row[3] / 60.0 - 1.0 and f(1).poison_left == 1, "penultimo tick")
		step()
		check(f(1).percent == row[2] + row[3] / 60.0 and f(1).poison_left == 0, "ultimo tick")
		step(90)
		check(f(1).percent == row[2] + row[3] / 60.0, "poi basta")
	# Durata maggiore, nessuna somma, e il ritmo non riparte.
	f(1).poison(300); step(30)
	f(1).poison(180)
	check(f(1).poison_left == 270, "resta la durata maggiore")
	var before := f(1).percent
	step(30)
	check(f(1).percent == before + 1.0, "il conteggio prosegue")
	# Non interrompe e puo' chiudere il round; il nuovo round riparte pulito.
	f(1)._begin_attack(f(1).data.normal_up, Vector2.ZERO)
	f(1).percent = f(1).stats.max_hp - 1.0
	f(1)._poison_clock = 58
	step()
	check(f(1).state == Fighter.State.ATTACK, "non interrompe")
	step()
	check(_battle.phase == Battle.Phase.ROUND_OVER and _battle.rounds_won == [1, 0], "il veleno chiude il round")
	step(Battle.ROUND_RESULT)
	check(f(1).poison_left == 0 and f(1).percent == 0.0, "nessun residuo")
	# Le altre mosse non avvelenano.
	for slot: String in ["normal_neutral", "normal_up", "normal_forward", "special_forward", "chain_3", "special_back", "special_up"]:
		await _classic_duel(&"ember_wing", &"savage_rex", 58.0)
		f()._begin_attack(f().data.get(slot), Vector2.ZERO)
		step(20)
		check(f(1).percent > 0.0 and f(1).poison_left == 0, "%s: a segno senza veleno" % slot)


func test_classic_beta_glide() -> void:
	await _classic_duel(&"ember_wing", &"dune_titan", 300.0)
	_b2_double_jump()
	check(_b2_hover_count(230) == 180, "volo di 180 tick")
	step(60)
	_b2_double_jump()
	step(33)
	var pos := f().position
	_p1.hold([RIGHT])
	step(24)
	var ahead := f().position.x
	_p1.hold([LEFT])
	step(48)
	check(ahead > pos.x and f().position.x < ahead and is_equal_approx(f().position.y, pos.y), "avanti e indietro a quota fissa")
	_tap([B])
	step(20)
	check(f().gliding and is_equal_approx(f().position.y, pos.y), "palla di fuoco in volo")
	step(28)
	_tap([DOWN, A])
	step(10)
	check(not f().gliding and f().velocity.y > 0 and f().runner.attack == f().data.air_down, "la picchiata termina il volo")
	step(60)
	check(f().is_on_floor(), "picchiata fino al suolo")


func test_classic_b2_bonus() -> void:
	for slot: String in ["special_neutral", "special_up", "special_down", "special_back", "special_forward", "normal_neutral"]:
		await _classic_duel(&"ember_wing", &"dune_titan", 300.0)
		var attack: AttackData = f().data.get(slot)
		f().rage_left = 120
		f()._begin_attack(attack, Vector2.ZERO)
		step(attack.startup)
		var bonus := 0.0 if slot in ["special_forward", "normal_neutral"] else 2.0
		check(f().runner.bonus_damage == bonus, slot + " bonus di fuoco")
		if attack.projectile:
			check(_battle.projectiles.size() == 1 and _battle.projectiles[0].bonus_damage == bonus, "bonus al lancio")


func test_classic_beta_burrow() -> void:
	for side: int in [1, -1]:
		var ahead := RIGHT if side > 0 else LEFT
		# Passa sotto la palla di fuoco e sbuca oltre il rivale, girata verso di lui.
		await _classic_duel(&"dune_titan", &"ember_wing", 110.0, side)
		_tap([ahead, B]); step(4)
		check(f().is_burrowed() and f().visual.visible, "affonda")
		_battle._on_projectile_requested(f(1).data.special_neutral, f(1))
		var ball := _battle.projectiles[0]
		ball.position.x = f().position.x + 36.0 * side
		var passed := false
		while f().is_burrowed():
			step()
			passed = passed or absf(ball.position.x - f().position.x) < 28.0
		check(passed and f().percent == 0.0, "la palla di fuoco passa sopra")
		check((f().position.x - f(1).position.x) * side > 50.0 and f().facing == -side and f(1).facing == side, "sbuca oltre il rivale")
		# Colpo basso contro immersione: si interrompe tutto. Colpo medio: passa sopra.
		for low in [true, false]:
			await _classic_duel(&"dune_titan", &"ember_wing", 58.0, side)
			_p1.hold([DOWN, B]); step(); _p1.hold([])
			step(3 if low else 5)
			_tap([DOWN, A] if low else [A], _p2)
			step(12 if low else 7)
			check(f().percent == (7.0 if low else 0.0), "%s: %s" % ["basso" if low else "medio", f().percent])
			if low:
				check(not f().is_burrowed() and f().hurtbox().size.y == 40.0 and f().visual.offset.y == -105.0, "corpo ripristinato")
			step(60)
			check(f(1).percent == (0.0 if low else 13.0), "riemersione: %s" % f(1).percent)
	# Contro i due muri, in tutte le lunghezze.
	for width: int in [374, 640, 800]:
		for side: int in [1, -1]:
			_stage_width = width
			await start(&"dune_titan", &"ember_wing")
			var ground := _battle.arena.ground
			f().position.x = ground.end.x - 40 if side > 0 else ground.position.x + 40
			f(1).position.x = ground.get_center().x
			step(2)
			f().facing = side
			f()._begin_attack(f().data.special_forward, Vector2.ZERO)
			for i in 90:
				step()
				check(f().position.x >= ground.position.x + 27.9 and f().position.x <= ground.end.x - 27.9, "dentro i muri")
	# Rage: 18 e 15.
	GameSession.rage_enabled = true
	for row: Array in [["special_forward", 110.0, 18.0], ["special_down", 58.0, 15.0]]:
		await _classic_duel(&"dune_titan", &"savage_rex", row[1])
		f().percent = 99.0
		step(55)
		f()._begin_attack(f().data.get(row[0]), Vector2.ZERO)
		step(60)
		check(f(1).percent == row[2], "%s in Rage: %s" % [row[0], f(1).percent])
	GameSession.rage_enabled = false


func test_classic_beta_roar() -> void:
	for rival in BETA:
		for side: int in [1, -1]:
			await _classic_duel(&"dune_titan", rival, _touching(&"dune_titan", rival), side)
			_tap([B])
			while f(1).state != Fighter.State.STUNNED and f().runner.is_running():
				step()
			var at := f(1).position
			check(f(1).percent == 0.0 and f(1).stun_immunity == 120, "0 danni, immune 120 tick")
			_battle.freeze = 0
			_p2.hold([A])
			step(23)
			check(f(1).state == Fighter.State.STUNNED and f(1).position == at, "fermo per 24 tick")
			step(3)
			_p2.hold([])
			check(f(1).state != Fighter.State.STUNNED, "poi libero")
			step(40)
			f().runner.reset()
			_place_duel(58.0, side)
			_tap([B]); step(70)
			check(f(1).state != Fighter.State.STUNNED, "protetto dal secondo ruggito")
			_tap([A]); step(12)
			check(f(1).percent == 6.0, "la protezione vale solo per il ruggito")


func test_classic_beta_projectiles() -> void:
	for side: int in [1, -1]:
		# Due palle di fuoco si incrociano: ognuno ne subisce una.
		await _classic_duel(&"ember_wing", &"ember_wing", 180.0, side)
		_p1.hold([B]); _p2.hold([B]); step(); _p1.hold([]); _p2.hold([])
		step(80)
		check(f().percent == 10.0 and f(1).percent == 10.0, "scambio: %s %s" % [f().percent, f(1).percent])
		# Schivata al passaggio.
		await _classic_duel(&"ember_wing", &"savage_rex", 200.0, side)
		_tap([B])
		while _battle.projectiles.is_empty() or absf(_battle.projectiles[0].position.x - f(1).position.x) > 62.0:
			step()
		_p2.hold([DODGE, RIGHT if side < 0 else LEFT]); step(); _p2.hold([])
		# Protegge finche' e' in corso; la palla e' lenta e colpisce subito dopo, come nella simulazione.
		var overlapped := false
		while f(1).state_frame < 8:
			step()
			overlapped = overlapped or f(1).hurtboxes().any(_battle.projectiles[0].touches)
			check(f(1).percent == 0.0, "intoccabile durante la schivata")
		check(overlapped, "la palla lo attraversa")
		step(60)
		check(f(1).percent == 10.0 and _battle.projectiles.is_empty(), "poi colpisce una volta: %s" % f(1).percent)


func test_classic_beta_sounds_and_rounds() -> void:
	var expected := {&"ember_wing": {"special_neutral": "flame", "special_up": "flame", "special_down": "flame", "special_back": "flame"},
		&"dune_titan": {"special_neutral": "rumble", "special_forward": "sand", "special_down": "sand", "normal_down": "sand", "special_back": "sand"},
		&"savage_rex": {"special_neutral": "roar"}, &"storm_fang": {"special_neutral": "spark"}, &"inferno_blade": {}, &"shadow_razor": {"special_down": "rumble"}}
	for id in COMPLETE:
		var data := _creature(id)
		for slot: String in ["normal_neutral", "normal_up", "normal_down", "normal_forward", "normal_back", "chain_2", "chain_3",
				"air_down", "special_neutral", "special_up", "special_down", "special_forward", "special_back"]:
			var attack: AttackData = data.get(slot)
			var file := attack.sound.resource_path.get_file().get_basename() if attack.sound else ""
			check(file == expected[id].get(slot, ""), "%s %s: suono %s" % [id, slot, file])
			check((attack.hit_sound != null) == (attack.damage > 0.0), "%s %s: impatto" % [id, slot])
	# Doppio KO senza punto, poi due round e rivincita pulita per ogni coppia.
	for a in COMPLETE:
		for b in COMPLETE:
			await _classic_duel(a, b, 58.0)
			f().percent = f().stats.max_hp - 1.0
			f(1).percent = f(1).stats.max_hp - 1.0
			f()._begin_attack(f().data.normal_neutral, Vector2.ZERO)
			f(1)._begin_attack(f(1).data.normal_neutral, Vector2.ZERO)
			f().runner.frame = f().runner.attack.startup - 1
			f(1).runner.frame = f(1).runner.attack.startup - 1
			step()
			check(_battle.round_winner == -1 and _battle.rounds_won == [0, 0], "%s-%s doppio KO" % [a, b])
			for won in 2:
				step(Battle.ROUND_RESULT + Battle.ROUND_INTRO + 2)
				check(f().percent == 0.0 and f(1).percent == 0.0 and _battle.projectiles.is_empty(), "%s-%s ripartenza" % [a, b])
				_place_duel(58.0)
				f(1).percent = f(1).stats.max_hp - 1.0
				_tap([A]); step(12)
				check(_battle.rounds_won == [won + 1, 0], "%s-%s round %d" % [a, b, won + 1])
			check(_battle.phase == Battle.Phase.FINISHED and _battle.winner == 0, "%s-%s partita vinta" % [a, b])


# --- Selezione -----------------------------------------------------------

func _select_screen(first: StringName, second: StringName) -> Control:
	GameSession.creatures[0] = _creature(first)
	GameSession.creatures[1] = _creature(second)
	var screen: Control = load(GameSession.CHARACTER_SELECT).instantiate()
	add_child(screen)
	return screen


## Preme il comando vero del giocatore: il primo evento da tastiera o da controller nella InputMap.
func _select_press(screen: Control, player: int, action: StringName, pad := false) -> void:
	for event in InputMap.action_get_events(InputConfig.action_name(player, action)):
		if event is InputEventKey != pad:
			var press := event.duplicate()
			if press is InputEventJoypadMotion:
				continue
			press.pressed = true
			screen._unhandled_input(press)
			return
	check(false, "comando assente: %s %s" % [action, pad])


func test_select_grid_and_icons() -> void:
	var catalog: Array = JSON.parse_string(FileAccess.get_file_as_string("res://concept/tuono/catalog.json"))
	var roster := _roster()
	var screen := _select_screen(&"ember_wing", &"dune_titan")
	check(screen._creatures == CreatureRegistry.selectable() and screen._creatures.size() >= 13, "una tessera per creatura")
	for i in 13:
		var id: String = screen._creatures[i].id
		var creature: CreatureData = screen._creatures[i]
		# I set completi hanno i testi nella propria scheda.
		var entry: Dictionary = catalog[i] if catalog[i].has("real") and StringName(id) not in COMPLETE else roster[id]
		check(id == catalog[i].id and creature != null and creature.id == StringName(id), "%s: ordine del catalogo" % id)
		check(creature.title() == String(entry.real).to_upper(), "%s: nome %s" % [id, creature.title()])
		check(creature.icon != null and creature.get_icon() == creature.icon and creature.icon.get_size() == Vector2(28, 28), "%s: icona" % id)
		var tile: Rect2 = screen._tile(i)
		check(tile.position == tile.position.round() and tile.position.x >= 8 and tile.end.x <= 472, "%s: tessera" % id)
		# La scheda mostra i valori con cui si combatte.
		var values: Array = screen.stat_values(creature)
		check(values[0] == creature.stats.max_hp and values[1] == creature.stats.run_speed and creature.stats.max_hp > 130, "%s: valori" % id)
		var stats: Dictionary = entry.stats
		check(creature.stats.max_hp == stats.hp and creature.stats.weight == stats.weight and creature.stats.run_speed == stats.run_speed
			and creature.passive_text == entry.passive.replace("\u2019", "'") and creature.rage_text == entry.rage.replace("\u2019", "'") and creature.role == entry.role, "%s: scheda" % id)
		for text: String in [creature.role, creature.passive_name, creature.passive_text, creature.rage_text]:
			check(text != "" and _drawable(text), "%s: testo mancante o con caratteri assenti: %s" % [id, text])
		# I testi restano dentro il pannello.
		var lines: int = screen._wrap(creature.passive_text, 212.0).size() + screen._wrap(creature.rage_text, 212.0).size()
		check(lines <= 7 and screen._wrap(creature.role, 106.0).size() <= 2, "%s: %d righe" % [id, lines])
		for slot: String in screen.MOVES:
			check(_drawable(creature.get(slot).display_name), "%s %s: carattere assente" % [id, slot])
			check(screen._width(creature.get(slot).display_name, 10) <= 150.0, "%s %s: nome troppo lungo" % [id, slot])
	screen.free()
	# Una scelta precedente fuori dalla fila torna a una valida.
	for player in 2:
		var picks: Array[StringName] = [&"savage_rex", &"savage_rex"]
		picks[player] = &"pyrax"
		screen = _select_screen(picks[0], picks[1])
		check(screen._cursor[player] == player and screen._cursor[1 - player] == 2, "ripiego: %s" % [screen._cursor])
		screen.free()


## Il carattere del gioco sa disegnare tutte le lettere.
func _drawable(text: String) -> bool:
	var font: Font = (load("res://assets/theme.tres") as Theme).default_font
	for i in text.length():
		if not font.has_char(text.unicode_at(i)):
			return false
	return true


func test_select_navigation() -> void:
	var last := CreatureRegistry.selectable().size() - 1
	for pad in [false, true]:
		for player in 2:
			var screen := _select_screen(&"savage_rex", &"savage_rex")
			for row: Array in [[&"right", 3], [&"left", 2], [&"left", 1], [&"left", 0], [&"left", last], [&"right", 0]]:
				_select_press(screen, player, row[0], pad)
				check(screen._cursor[player] == row[1], "g%d %s: %d" % [player, row[0], screen._cursor[player]])
				check(screen._sprites[player].sprite_frames == screen._creatures[screen._cursor[player]].shown_frames(), "anteprima")
				check(screen._cursor[1 - player] == 2, "l'altro cursore resta fermo")
			for row: Array in [[&"down", 1], [&"down", 2], [&"down", 0], [&"up", 2]]:
				_select_press(screen, player, row[0], pad)
				check(screen._page[player] == row[1] and screen._page[1 - player] == 0 and screen._cursor[player] == 0, "pagina %d" % row[1])
			# Dopo la conferma si legge ancora, ma non si cambia creatura.
			_select_press(screen, player, &"normal", pad)
			_select_press(screen, player, &"right", pad)
			_select_press(screen, player, &"up", pad)
			check(screen._cursor[player] == 0 and screen._page[player] == 1, "bloccato sulla scelta")
			screen.free()


func test_select_confirm_and_cancel() -> void:
	for pad in [false, true]:
		var screen := _select_screen(&"spike_tyrant", &"spike_tyrant")
		_select_press(screen, 1, &"right", pad)
		_select_press(screen, 0, &"normal", pad)
		_select_press(screen, 0, &"right", pad)
		check(screen._locked == [true, false] and screen._cursor == [11, 12], "la conferma blocca il cursore")
		_select_press(screen, 0, &"special", pad)
		check(screen._locked == [false, false], "annulla")
		_select_press(screen, 0, &"normal", pad)
		_select_press(screen, 1, &"normal", pad)
		check(screen._starting and GameSession.creatures[0].id == &"spike_tyrant" and GameSession.creatures[1].id == &"plague_eclipse", "Nergigante contro Gore")
		screen.free()
		# Rientro: i cursori ritrovano le scelte.
		screen = load(GameSession.CHARACTER_SELECT).instantiate()
		add_child(screen)
		check(screen._cursor == [11, 12] and screen._locked == [false, false], "rientro")
		screen.free()


# --- Rage automatica --------------------------------------------------------

func test_classic_rage_reference_ember() -> void:
	for rival in BETA:
		await _match_beta(&"ember_wing", rival, "res://concept/rage/tracce.json", 12)


func test_classic_rage_reference_dune() -> void:
	for rival in BETA:
		await _match_beta(&"dune_titan", rival, "res://concept/rage/tracce.json", 12)


func test_classic_rage_reference_rex() -> void:
	for rival in BETA:
		await _match_beta(&"savage_rex", rival, "res://concept/rage/tracce.json", 12)


func test_classic_rage_reference_storm() -> void:
	for rival in BETA:
		await _match_beta(&"storm_fang", rival, "res://concept/rage/tracce.json", 14)


func _snapshot() -> Array:
	var world := [_battle.phase, _battle.phase_frame, _battle.freeze]
	for i in 2:
		var who := f(i)
		world.append([who.position, who.velocity, who.facing, who.state, who.state_frame, who.percent, who.runner.attack, who.runner.frame,
			who.runner.cooldowns().duplicate(), who.stun_immunity, who.invulnerable, who.dodge_cooldown, who.rage_left, who.poison_left,
			who.charges, who.glide_left, who.input._press_age.duplicate(), who.visual.animation, who.visual.frame])
	for projectile in _battle.projectiles:
		world.append([projectile.position, projectile.velocity])
	for zone in _battle.zones:
		world.append([zone.position, zone.left])
	return world


func test_classic_rage_threshold_and_scene() -> void:
	var fresh: Node = GameSession.get_script().new()
	check(fresh.rage_enabled, "attiva per impostazione predefinita")
	fresh.free()
	GameSession.rage_enabled = true
	for id in FOURTEEN:
		for player in 2:
			await _classic_duel(id, id, 200.0)
			var who := f(player)
			who.percent = who.stats.max_hp * 0.5
			step(3)
			check(not _battle.in_cut() and who.rage_left == 0, "%s: meta' esatta non basta" % id)
			who.poison(60); step(60)
			check(who.percent == who.stats.max_hp * 0.5 + 1.0 and _battle.cut_tick == 0 and _battle.cut_sides == [player] and who.rage_left == 360, "%s: sotto la meta'" % id)
			# Stato pieno di cose in corso: niente deve muoversi per 54 tick.
			f(1 - player)._begin_attack(f(1 - player).data.normal_forward, Vector2.ZERO)
			who.velocity = Vector2(30, -40)
			_battle.freeze = 3
			var before := _snapshot()
			var cut: RageCut = _battle.get_node("Hud/RageCut")
			cut.refresh()
			check(cut.visible and cut._sprites[player].visible and not cut._sprites[1 - player].visible
				and cut._sprites[player].texture != null, "%s: primo piano mostrato" % id)
			for voice in Sfx._voices:
				voice.stop(); voice.stream = null
			for i in 53:
				step()
				var played := Sfx._voices.filter(func(voice: AudioStreamPlayer) -> bool: return voice.stream == Battle.RAGE_ROAR)
				check(played.size() == int(i >= 12), "%s: urlo al tick 13" % id)
				if i == 12:
					check(is_equal_approx(played[0].pitch_scale, who.data.roar_pitch), "%s: intonazione" % id)
				check(_battle.in_cut() and _snapshot() == before, "%s: fermo al tick %d" % [id, i])
			check(not who.visible and f(1 - player).visible, "%s: disegno in primo piano" % id)
			step()
			check(not _battle.in_cut() and _snapshot() == before and who.visible and _battle._effects_layer.visible, "%s: ripresa identica" % id)
			cut.refresh()
			check(not cut.visible, "%s: primo piano chiuso" % id)
			f(1 - player).runner.reset(); f(1 - player)._set_state(Fighter.State.IDLE)
			step(3)
			check(who.rage_left == 360, "%s: il fermo immagine non consuma" % id)
			step(359)
			check(who.rage_left == 1, "%s: penultimo tick" % id)
			step()
			check(who.rage_left == 0 and who.glide_reserve == 0, "%s: finita dopo 360" % id)
			who.percent = 0.0; step(); who.percent = 120.0; step(3)
			check(not _battle.in_cut() and who.rage_left == 0, "%s: una volta per round" % id)


func test_classic_rage_poses() -> void:
	for id in FOURTEEN:
		check(_creature(id).rage_mouth != Vector2.ZERO, "%s: punto del ruggito assegnato" % id)
		var poses := RageCut.poses_for(_creature(id))
		var whole := _creature(id).rage_clip
		check(poses.size() == (_creature(id).sprite_frames.get_frame_count(whole) if whole else 9), "%s: pose" % id)
		for pose: Array in poses:
			var image: Image = (pose[0] as Texture2D).get_image()
			check(not image.is_invisible() and image.get_size() == Vector2i(192, 128) if id != &"storm_fang" else not image.is_invisible(), "%s: posa" % id)
	# Una creatura senza pose assegnate usa la propria attesa.
	var plain := CreatureData.new()
	plain.sprite_frames = _creature(&"solar_ram").sprite_frames
	check(RageCut.poses_for(plain).size() == 9 and plain.roar_pitch == 1.0, "ripiego")


func test_classic_rage_input_and_pause() -> void:
	GameSession.rage_enabled = true
	await _classic_duel(&"storm_fang", &"savage_rex", 200.0)
	# Direzione tenuta e rilasciata nella scena; attacco premuto e tenuto nella scena.
	_p1.hold([RIGHT]); step(10)
	f().percent = 80.0; step()
	check(_battle.in_cut(), "scena")
	step(20)
	_p1.hold([A, B, JUMP]); step(34)
	check(not _battle.in_cut(), "fine scena")
	step(3)
	check(f().state == Fighter.State.IDLE, "nessun attacco dalla scena, direzione riletta: %s" % f().state)
	_p1.hold([]); step(); _tap([A]); step()
	check(f().state == Fighter.State.ATTACK, "poi attacca")
	# Una pressione gia' in coda resta valida dopo la scena.
	await _classic_duel(&"storm_fang", &"savage_rex", 200.0)
	f()._set_state(Fighter.State.LAND); f()._lag_frames = 5
	f().percent = 80.0
	_tap([A])
	check(_battle.in_cut() and f().state == Fighter.State.LAND, "in coda")
	step(54 + 6)
	check(f().state == Fighter.State.ATTACK, "la coda sopravvive: %s" % f().state)
	# La pausa sospende anche il primo piano.
	await _classic_duel(&"storm_fang", &"savage_rex", 200.0)
	f().percent = 80.0; step(5)
	_battle.auto_step = true
	get_tree().paused = true
	var at := _battle.cut_tick
	for i in 10:
		await get_tree().process_frame
	check(_battle.cut_tick == at and at > 0, "in pausa: %d" % _battle.cut_tick)
	get_tree().paused = false
	_battle.auto_step = false


func test_classic_rage_rounds() -> void:
	GameSession.rage_enabled = true
	await _classic_duel(&"dune_titan", &"savage_rex", 200.0)
	# Il colpo che chiude il round non apre la scena.
	f(1).percent = f(1).stats.max_hp - 1.0
	f(1)._rage_used = true
	f(1).poison(60); step(60)
	check(_battle.phase == Battle.Phase.ROUND_OVER and not _battle.in_cut(), "KO senza scena")
	step(Battle.ROUND_RESULT + Battle.ROUND_INTRO + 2)
	# Attivazione doppia, poi doppio KO: al round ripetuto si puo' usare di nuovo.
	for round in 2:
		f().percent = 90.0; f(1).percent = 90.0; step()
		check(_battle.cut_sides == [0, 1] and _battle.cut_tick == 0, "una sola scena per due")
		step(60)
		check(f().rage_left == 354 and f(1).rage_left == 354 and not _battle.in_cut(), "entrambi in Rage")
		f().percent = f().stats.max_hp - 1.0; f(1).percent = f(1).stats.max_hp - 1.0
		f().poison(60); f(1).poison(60); step(60)
		check(_battle.round_winner == -1 and _battle.phase == Battle.Phase.ROUND_OVER, "doppio KO")
		step(Battle.ROUND_RESULT + Battle.ROUND_INTRO + 2)
		check(f().rage_left == 0 and not f()._rage_used and not f(1)._rage_used, "azzerata")
	# Spenta dalle opzioni.
	GameSession.rage_enabled = false
	f().percent = 100.0; step(3)
	check(not _battle.in_cut() and f().rage_left == 0, "spenta")


func test_classic_rage_glide_reserve() -> void:
	await _classic_duel(&"ember_wing", &"dune_titan", 300.0)
	f().rage_left = 360
	f().ability.on_rage()
	_b2_double_jump()
	check(_b2_hover_count(410) == 360, "180 tick base e 180 extra")
	step(60)
	_b2_double_jump()
	check(_b2_hover_count(230) == 180, "il bonus è già stato usato")
	await _classic_duel(&"ember_wing", &"dune_titan", 300.0)
	_b2_double_jump()
	var elapsed := 0
	for i in 55:
		step()
		elapsed += int(f().gliding)
	f().rage_left = 360
	f().ability.on_rage()
	check(elapsed > 0 and elapsed + _b2_hover_count(380) == 360, "Rage attivata durante il volo")
	await _classic_duel(&"ember_wing", &"dune_titan", 300.0)
	f().rage_left = 5
	f().ability.on_rage()
	step(10)
	_b2_double_jump()
	check(_b2_hover_count(230) == 180, "Rage scaduta prima del volo")


func test_classic_rage_random_matches() -> void:
	GameSession.rage_enabled = true
	seed(11)
	var scenes := 0
	for i in 7:
		await _classic_duel(FOURTEEN[i], FOURTEEN[13 - i], 100.0)
		f().percent = 50.0
		f(1).percent = 50.0
		var had := false
		for t in 2400:
			for pad: ScriptedInput in [_p1, _p2]:
				if t % 5 == 0:
					var ahead := RIGHT if f(pad.player).facing > 0 else LEFT
					pad.hold([[ahead, ahead, UP, DOWN].pick_random(), [A, B, JUMP, A].pick_random()] if t % 10 == 0 else [ahead])
			step()
			scenes += int(_battle.in_cut() and not had)
			had = _battle.in_cut()
			for who in _battle.fighters:
				check(who.position.is_finite() and who.position.x >= _battle.arena.ground.position.x - 0.1 and who.position.x <= _battle.arena.ground.end.x + 0.1, "dentro il campo")
				check(who.visible == not (had and who.player in _battle.cut_sides), "visibilita'")
			if _battle.phase == Battle.Phase.FINISHED:
				break
	check(scenes >= 5, "scene viste: %d" % scenes)


const SCENERIES: Array[String] = ["moga", "forest", "crystal", "plains"]


func test_classic_scenery_module() -> void:
	var listed := StageRegistry.selectable().map(func(stage: StageData) -> String: return stage.id)
	check(listed.slice(0, 4) == Array(SCENERIES), "le quattro arene in ordine: %s" % [listed])
	for id in SCENERIES:
		var track := StageRegistry.find(id).track()
		check(track.frames.size() == 180 and track.step == 4, "%s: 180 fotogrammi a 15 Hz" % id)


# --- Cartelle dei contenuti --------------------------------------------------

## Vale per ogni arena, anche aggiunta dopo: disegni delle misure giuste ed effetti leggibili.
func test_content_stages() -> void:
	check(StageRegistry.all().size() == DirAccess.get_directories_at(StageRegistry.ROOT).size(), "ogni cartella ha una scheda valida")
	for id: String in SCENERIES:
		check(StageRegistry.find(id) != null, "%s e' nel gioco" % id)
	for stage in StageRegistry.all():
		check(stage.display_name != "" and _drawable(stage.display_name.to_upper()), "%s: nome" % stage.id)
		check(stage.backdrop != null and stage.backdrop.get_size() == Vector2(608, 160), "%s: misure del fondale" % stage.id)
		check(stage.floor_texture != null and stage.floor_texture.get_size() == Vector2(1024, 56), "%s: misure del piano" % stage.id)
		var track := stage.track()
		if track.is_empty():
			continue
		check(track.step > 0 and track.frames.size() > 0, "%s: effetti" % stage.id)
		for frame: PackedByteArray in track.frames:
			var fine := frame.size() % 6 == 0
			for k in range(5, frame.size(), 6):
				fine = fine and frame[k] < track.colors.size()
			if not fine:
				check(false, "%s: traccia non valida" % stage.id)


## Vale per ogni creatura, anche aggiunta dopo: tutto cio' che usa sta nella sua cartella.
func test_content_creatures() -> void:
	check(CreatureRegistry.all().size() == DirAccess.get_directories_at(CreatureRegistry.ROOT).size(), "ogni cartella ha una scheda valida")
	var screen := _select_screen(&"ember_wing", &"dune_titan")
	for creature in CreatureRegistry.all():
		var folder := "res://creatures/%s/" % creature.id
		var lines: int = screen._wrap(creature.passive_text, 212.0).size() + screen._wrap(creature.rage_text, 212.0).size()
		check(lines <= 7 and screen._wrap(creature.role, 106.0).size() <= 2, "%s: testi troppo lunghi per la scheda, %d righe" % [creature.id, lines])
		for slot: String in screen.MOVES:
			check(screen._width(creature.get(slot).display_name, 10) <= 150.0, "%s %s: nome troppo lungo" % [creature.id, slot])
		check(creature.ability != null and creature.ability.resource_path == folder + "ability.gd", "%s: abilita'" % creature.id)
		check(creature.get_icon().get_size() == Vector2(28, 28), "%s: icona 28x28" % creature.id)
		check(StageRegistry.find(creature.home_stage) != null, "%s: arena di casa" % creature.id)
		for slot: String in ["normal_neutral", "normal_up", "normal_down", "normal_forward", "normal_back", "chain_2", "chain_3", "air_down",
				"special_neutral", "special_up", "special_down", "special_forward", "special_back"]:
			var attack: AttackData = creature.get(slot)
			check(attack != null and attack.resource_path == folder + "attacks/%s.tres" % attack.slot, "%s %s: file della mossa" % [creature.id, slot])
		for path in ResourceLoader.get_dependencies(folder + "creature.tres"):
			path = path.get_slice("::", path.get_slice_count("::") - 1)
			check(path.begins_with(folder) or path.begins_with("res://src/") or path.begins_with("res://assets/"), "%s usa %s" % [creature.id, path])
		var large := folder + "large/idle.tres"
		if ResourceLoader.exists(large):
			var idle: SpriteFrames = load(large)
			check(idle.get_frame_count(&"idle") == 16 and idle.get_animation_loop(&"idle")
				and idle.get_frame_texture(&"idle", 15).get_size() == Vector2(192, 128), "%s: attesa grande" % creature.id)
	screen.free()


## Fermi, in cammino uno contro l'altro o in guardia i musi restano separati; a contatto il morso base arriva.
func test_classic_front_room() -> void:
	for id in FOURTEEN:
		for rival: StringName in [&"dune_titan", &"savage_rex", &"shadow_razor", id]:
			var wanted := _touching(id, rival)
			await _classic_duel(id, rival, 58.0)
			step(14)
			check(absf(f().position.x - f(1).position.x) >= wanted - 0.01, "%s-%s: si allontanano da fermi" % [id, rival])
			_p1.hold([RIGHT]); _p2.hold([LEFT]); step(40)
			check(absf(f().position.x - f(1).position.x) >= wanted - 0.01, "%s-%s: camminando" % [id, rival])
			_p1.hold([RIGHT]); _p2.hold([GUARD]); step(40)
			check(absf(f().position.x - f(1).position.x) >= wanted - 0.01, "%s-%s: contro la guardia" % [id, rival])
			_p1.hold([]); _p2.hold([]); step(4)
			_tap([A])
			var closest := 999.0
			while f().state == Fighter.State.ATTACK:
				step()
				closest = minf(closest, absf(f().position.x - f(1).position.x))
			check(f(1).percent > 0.0, "%s-%s: il morso arriva" % [id, rival])
			check(closest >= f().half_width() + f(1).half_width() - 0.01, "%s-%s: affondo oltre il corpo" % [id, rival])
			step(20)
			check(absf(f().position.x - f(1).position.x) >= wanted - 0.01, "%s-%s: dopo il colpo" % [id, rival])
	# Da lontano nessun affondo.
	await _classic_duel(&"ember_wing", &"dune_titan", 120.0)
	var from := f().position.x
	_tap([A]); step(8)
	check(f().position.x == from, "da lontano resta fermo")


## Il terzo colpo separa; al muro arretra chi ha colpito.
func test_classic_chain_finish_parts() -> void:
	for id in FOURTEEN:
		for corner in [false, true]:
			await _classic_duel(id, &"dune_titan")
			_place_duel(_touching(id, &"dune_titan"))
			if corner:
				f(1).position.x = _battle.arena.ground.end.x - f(1).half_width()
				f().position.x = f(1).position.x - _touching(id, &"dune_titan")
				step(2)
			_tap([A])
			for i in 90:
				_p1.hold([A] if i % 4 < 2 and f().chain_stage in [1, 2] and f()._contact_frame >= 0 else [])
				step()
			_p1.hold([])
			var apart := absf(f().position.x - f(1).position.x) - _touching(id, &"dune_titan")
			check(f(1).percent > 10.0 and apart > 15.0, "%s%s: %d px" % [id, " al muro" if corner else "", apart])


## Il secondo sta in guardia da "age" tick quando arriva il colpo del primo.
func _hit_guard(attack: AttackData, age: int, fresh := true) -> void:
	_p2.hold([GUARD])
	step()
	while f(1).state_frame < age - 1:
		step()
	f(1)._fresh_guard = fresh
	var probe := attack.duplicate() as AttackData
	probe.hitbox_size = Vector2(900, 80)
	probe.startup = 1
	probe.impulse = Vector2.ZERO
	f()._begin_attack(probe, Vector2.ZERO)
	step()


func test_classic_guard() -> void:
	var rules := GameSession.rules()
	# Protegge dal tick 2 in poi; prima il colpo entra intero.
	for age: int in [1, 2, 30]:
		await _classic_duel(&"ember_wing", &"dune_titan", 60.0)
		_hit_guard(f().data.normal_neutral, age, false)
		var dealt := f().data.normal_neutral.damage
		var guarded := age >= rules.guard_startup
		check(is_equal_approx(f(1).percent, dealt * rules.guard_chip if guarded else dealt), "tick %d: %s danni" % [age, f(1).percent])
		check(f(1).state == (Fighter.State.GUARD if guarded else Fighter.State.HITSTUN), "tick %d: stato" % age)
		if not guarded:
			continue
		check(is_equal_approx(f(1).guard_left, rules.guard_stamina - dealt), "tenuta: %s" % f(1).guard_left)
		# Bloccata dal colpo: rilasciare o attaccare non serve finche' dura.
		var stuck := f(1).guard_stun
		var from := f(1).position.x
		_p2.hold([])
		step(_battle.freeze + stuck - 2)
		_p2.hold([A])
		step(2)
		check(f(1).state == Fighter.State.GUARD and f(1).position.x > from, "ancora in guardia, spinta indietro")
		step(2)
		check(f(1).state == Fighter.State.ATTACK, "poi risponde con il tasto premuto poco prima")
	# Si lascia per attaccare, saltare e schivare; in aria non si para.
	for exit: Array in [[A, Fighter.State.ATTACK], [UP, Fighter.State.JUMP_SQUAT], [DODGE, Fighter.State.DODGE]]:
		await _classic_duel(&"ember_wing", &"dune_titan", 200.0)
		_p1.hold([GUARD]); step(12)
		check(f().state == Fighter.State.GUARD and f().velocity.x == 0.0, "in guardia, ferma")
		_p1.hold([GUARD, exit[0]]); step(2)
		check(f().state == exit[1], "esce con %s" % exit[0])
	await _classic_duel(&"ember_wing", &"dune_titan", 200.0)
	_tap([JUMP]); step(12)
	_p1.hold([GUARD]); step(3)
	check(f().state == Fighter.State.AIR, "non in aria")
	step(90)
	check(f().state == Fighter.State.GUARD, "vale all'atterraggio")
	_p1.hold([]); step(2)
	check(f().state == Fighter.State.IDLE, "rilasciata")


## Il danno che passa non mette KO; senza tenuta la guardia si rompe; prese e ruggiti non si parano.
func test_classic_guard_limits() -> void:
	var rules := GameSession.rules()
	await _classic_duel(&"ember_wing", &"dune_titan", 60.0)
	f(1).percent = f(1).stats.max_hp - 1.0
	_hit_guard(f().data.normal_forward, 20, false)
	check(f(1).hit_points() == 1.0 and _battle.phase == Battle.Phase.FIGHTING, "resta un punto vita")
	await _classic_duel(&"ember_wing", &"dune_titan", 60.0)
	f(1).guard_left = 3.0
	_hit_guard(f().data.normal_neutral, 20, false)
	check(f(1).state == Fighter.State.STUNNED and f(1).guard_left == rules.guard_stamina, "guardia rotta")
	step(_battle.freeze + rules.guard_break_stun - 2)
	check(f(1).state == Fighter.State.STUNNED, "stordito")
	step(4)
	check(f(1).state != Fighter.State.STUNNED, "si riprende")
	# La tenuta torna dopo una pausa, non mentre si para.
	await _classic_duel(&"ember_wing", &"dune_titan", 200.0)
	f(1).guard_left = 10.0
	f(1)._since_block = 0
	step(rules.guard_rest - 2)
	check(f(1).guard_left == 10.0, "pausa")
	step(52)
	check(f(1).guard_left > 19.0 and f(1).guard_left < 21.0, "ricarica: %s" % f(1).guard_left)
	_p2.hold([GUARD]); step(2)
	var left := f(1).guard_left
	step(60)
	check(f(1).guard_left == left, "in guardia non si ricarica")
	# Presa.
	await _classic_duel(&"thunder_ape", &"ember_wing", 50.0)
	_p2.hold([GUARD]); step(10)
	f(1).position.x = f().position.x + 46.0
	f()._begin_attack(f().data.special_down, Vector2.ZERO)
	f().runner.frame = f().data.special_down.startup - 1
	step()
	check(f(1).state == Fighter.State.GRABBED, "la presa rompe la guardia")
	# Ruggito.
	await _classic_duel(&"dune_titan", &"ember_wing", 60.0)
	_p2.hold([GUARD]); step(10)
	f()._begin_attack(f().data.special_neutral, Vector2.ZERO)
	step(40)
	check(f(1).stun_immunity > 0 and f(1).guard_left == rules.guard_stamina, "il ruggito stordisce")


func test_classic_perfect_guard() -> void:
	var rules := GameSession.rules()
	var last := rules.guard_startup + rules.guard_perfect_ticks - 1
	for age: int in [rules.guard_startup, last, last + 1]:
		await _classic_duel(&"ember_wing", &"dune_titan", 60.0)
		_hit_guard(f().data.normal_neutral, age)
		var perfect := age <= last
		check((f(1).percent == 0.0 and f(1).guard_left == rules.guard_stamina) == perfect, "tick %d: %s danni" % [age, f(1).percent])
		check(f().runner.extra_recovery == (rules.guard_perfect_recoil if perfect else 0), "tick %d: chi colpisce" % age)
		if perfect:
			# Niente seguito, e chi ha parato agisce molto prima.
			step(_battle.freeze)
			_p1.hold([A]); _p2.hold([A]); step(3)
			check(f(1).state == Fighter.State.ATTACK and f().chain_stage == 0, "risposta immediata")
	# Premere a ripetizione non basta: serve una pausa tra due guardie.
	await _classic_duel(&"ember_wing", &"dune_titan", 200.0)
	_p2.hold([GUARD]); step(4); _p2.hold([]); step(5); _p2.hold([GUARD]); step(3)
	check(f(1).state == Fighter.State.GUARD and not f(1).is_perfect_guard(), "ripetuta")
	_p2.hold([]); step(rules.guard_perfect_rearm + 2); _p2.hold([GUARD]); step(3)
	check(f(1).is_perfect_guard(), "dopo una pausa")


## Tutte le mosse di tutti contro la guardia: ognuna passa per intero, viene parata o e' una presa.
func test_classic_guard_against_everyone() -> void:
	var guarded := 0
	for creature in CreatureRegistry.all():
		for slot: String in ["normal_neutral", "normal_forward", "normal_up", "normal_down", "normal_back",
				"special_neutral", "special_forward", "special_up", "special_down", "special_back"]:
			var attack: AttackData = creature.get(slot)
			if attack.damage <= 0.0 or attack.counter:
				continue
			await start(creature.id, &"savage_rex")
			_place_duel(60.0)
			f().set_charges(f().stats.max_charges)
			_p2.hold([GUARD]); step(12)
			f()._begin_attack(attack, Vector2.ZERO)
			for i in attack.total_frames() + 40:
				step()
			var taken := f(1).percent
			if attack.grab or not attack.usable_on_ground:
				continue
			guarded += int(taken > 0.0)
			check(taken < attack.damage * 0.75 and f(1).poison_left == 0, "%s %s: %s danni in guardia su %s" % [creature.id, slot, taken, attack.damage])
	check(guarded > 90, "mosse parate: %d" % guarded)


## Il fermo immagine cresce con i danni veri, carica compresa.
func test_classic_hitstop_grows() -> void:
	var rules := GameSession.rules()
	var before := 0
	for damage in 30:
		var ticks := rules.hitstop_for(damage)
		check(ticks >= before and ticks >= rules.hitstop and ticks <= rules.hitstop_max, "danno %d: %d tick" % [damage, ticks])
		before = ticks
	check(rules.hitstop_for(4.0) == 3 and rules.hitstop_for(16.0) > 2 * rules.hitstop_for(4.0), "un colpo forte si sente")
	for row: Array in [[&"ember_wing", "normal_neutral", 0.0], [&"dune_titan", "normal_forward", 0.0], [&"dune_titan", "normal_forward", 5.0]]:
		await _classic_duel(row[0], &"savage_rex", 50.0)
		var attack: AttackData = f().data.get(row[1])
		f()._begin_attack(attack, Vector2.ZERO)
		f().runner.bonus_damage = row[2]
		for i in 40:
			step()
			if _battle.freeze > 0:
				break
		check(_battle.freeze == rules.hitstop_for(attack.damage + row[2]) and f(1).percent == attack.damage + row[2],
			"%s %s +%s: %d tick" % [row[0], row[1], row[2], _battle.freeze])
		var still := f(1).position
		var ticks := _battle.freeze
		step(ticks)
		check(f(1).position == still and _battle.freeze == 0, "fermi per tutto il tempo")
		step(2)
		check(f(1).position != still, "poi parte la spinta")


## Un tasto premuto all'inizio di un fermo lungo vale ancora alla ripresa.
func test_classic_hitstop_keeps_input() -> void:
	await _classic_duel(&"ember_wing", &"savage_rex", 200.0)
	_battle.freeze = GameSession.rules().hitstop_max
	_tap([DODGE])
	step(GameSession.rules().hitstop_max - 1)
	check(_battle.freeze == 0 and f().state == Fighter.State.IDLE, "ancora fermo")
	step(2)
	check(f().state == Fighter.State.DODGE, "la schivata parte alla ripresa")
	# Una pressione gia' scaduta non torna.
	await _classic_duel(&"ember_wing", &"savage_rex", 200.0)
	f().controls_enabled = false
	_tap([DODGE])
	step(FighterInput.BUFFER_FRAMES + 1)
	_battle.freeze = 5
	step(5)
	f().controls_enabled = true
	step(2)
	check(f().state == Fighter.State.IDLE, "pressione vecchia")


## Il rallentatore del KO non allunga il risultato e lascia finire le animazioni.
func test_classic_ko_slow_motion() -> void:
	check(Battle.result_age(Battle.KO_HOLD) == 0 and Battle.result_age(Battle.KO_HOLD + Battle.KO_SLOW) == Battle.KO_SLOW / Battle.KO_SLOW_RATE, "fermo, poi lento")
	for tick in Battle.ROUND_RESULT:
		check(Battle.result_age(tick + 1) - Battle.result_age(tick) in [0, 1], "mai salti")
	for id in FOURTEEN:
		await _classic_duel(id, id, 60.0)
		f(1).percent = f(1).stats.max_hp - 1.0
		f()._begin_attack(f().data.normal_neutral, Vector2.ZERO)
		for i in 40:
			if _battle.phase == Battle.Phase.ROUND_OVER:
				break
			step()
		check(_battle.phase == Battle.Phase.ROUND_OVER and f(1).state == Fighter.State.KO, "%s: KO" % id)
		var age := f(1).state_frame
		step(Battle.KO_HOLD)
		check(f(1).state_frame == age and f(1).hitstop == 0, "%s: fermo immagine" % id)
		step(Battle.KO_SLOW)
		check(f(1).state_frame == age + Battle.KO_SLOW / Battle.KO_SLOW_RATE, "%s: rallentatore %d" % [id, f(1).state_frame])
		var clip := f(1).data.clip(&"ko")
		if f(1).data.timed_frames and f(1).visual.sprite_frames.has_animation(clip):
			var length := f(1).visual._ticks(clip, 0, f(1).visual.sprite_frames.get_frame_count(clip))
			check(Battle.result_age(Battle.ROUND_RESULT) >= length, "%s: KO di %d tick" % [id, length])
		step(Battle.ROUND_RESULT - Battle.KO_HOLD - Battle.KO_SLOW)
		check(_battle.phase == Battle.Phase.COUNTDOWN, "%s: durata invariata" % id)


## Ogni peso ed elemento ha il suo suono, e le varianti non si ripetono di fila.
func test_classic_battle_sounds() -> void:
	for pair: Array in [[4.0, &"light"], [7.0, &"medium"], [9.0, &"heavy"], [16.0, &"crush"]]:
		check(Sfx.weight_of(pair[0]) == pair[1], "peso di %s" % pair[0])
	for key: StringName in Sfx._files:
		check(Sfx._files[key] is AudioStreamWAV and Sfx._files[key].get_length() > 0.02, "%s: suono" % key)
	for creature in CreatureRegistry.all():
		for slot: String in ["normal_neutral", "normal_forward", "special_neutral", "special_forward", "special_down"]:
			var attack: AttackData = creature.get(slot)
			check(attack.effect == AttackData.Effect.NONE or Sfx.ELEMENTS.has(attack.effect), "%s %s: elemento" % [creature.id, slot])
	var last: AudioStream
	for i in 30:
		Sfx._play_variant("hit_heavy", 0.0, 1.0)
		var now: AudioStream = Sfx._voices[posmod(Sfx._next - 1, Sfx.VOICES)].stream
		check(now != last, "varianti alternate")
		last = now


## Ogni mossa con danno, di ogni creatura, deve toccare un rivale fermo davanti: i lottatori si guardano sempre.
func test_classic_every_move_connects() -> void:
	for creature in CreatureRegistry.all():
		for slot: String in ["normal_neutral", "normal_forward", "normal_up", "normal_down", "normal_back",
				"special_neutral", "special_forward", "special_up", "special_down", "special_back"]:
			var attack: AttackData = creature.get(slot)
			if attack.damage <= 0.0 or attack.counter:
				continue
			await start(creature.id, &"savage_rex")
			_place_duel(60.0)
			f().set_charges(f().stats.max_charges)
			step(2)
			if not attack.usable_on_ground:
				f().position.y -= 38.0
			f()._begin_attack(attack, Vector2.ZERO)
			for i in attack.total_frames() + 40:
				if f(1).percent > 0.0:
					break
				step()
			check(f(1).percent > 0.0, "%s %s: non tocca il rivale davanti" % [creature.id, slot])


## Le file di tessere e miniature restano nello schermo anche con molti contenuti in piu'.
func test_select_rows_fit() -> void:
	var fighters := _select_screen(&"ember_wing", &"dune_titan")
	var stages: Control = load("res://scenes/stage_select.tscn").instantiate()
	for count in [13, 14, 15, 20, 26]:
		fighters._creatures.resize(count)
		stages._stages.resize(count - 9)
		for i in count - 1:
			check(fighters._tile(i).end.x <= fighters._tile(i + 1).position.x and fighters._tile(i + 1).end.x <= 476, "%d creature: tessera %d" % [count, i])
		for i in count - 10:
			check(stages._thumb(i).end.x <= stages._thumb(i + 1).position.x and stages._thumb(0).position.x >= 4 and stages._thumb(i + 1).end.x <= 476, "%d arene: miniatura %d" % [count - 9, i])
	fighters.free()
	stages.free()


## Stessi comandi sulle quattro arene: la partita e' identica.
func test_classic_scenery_same_fight() -> void:
	for width: int in GameSession.STAGE_WIDTHS:
		var expected: Array = []
		for id: String in SCENERIES:
			_stage = id
			_stage_width = width
			await _classic_duel(&"savage_rex", &"dune_titan", 90.0)
			GameSession.rage_enabled = true
			seed(31)
			var found: Array = []
			for i in 60:
				_p1.hold([[RIGHT, RIGHT, UP, DOWN].pick_random(), [A, B, JUMP, A].pick_random()])
				_p2.hold([[LEFT, LEFT, UP, DOWN].pick_random(), [A, B, JUMP, A].pick_random()])
				# Il cambio a round iniziato tocca solo il disegno.
				if id == "plains" and i == 30:
					_battle.arena.backdrop.stage = StageRegistry.find("moga")
				step(8)
				_p1.hold([])
				_p2.hold([])
				step(4)
				found.append(str(_snapshot(), f().position, f(1).position, _battle.rounds_won))
			check(_battle.arena.backdrop.stage == StageRegistry.find("moga" if id == "plains" else id), "%s: fondale" % id)
			if id == SCENERIES[0]:
				expected = found
			else:
				check(found == expected, "%s %d: partita identica" % [id, width])


func test_classic_scenery_camera() -> void:
	for id in SCENERIES:
		for width: int in GameSession.STAGE_WIDTHS:
			_stage = id
			_stage_width = width
			await _classic_duel(&"savage_rex", &"dune_titan", 90.0)
			var arena := _battle.arena
			var cam: Camera2D = arena.stage.cam
			var left := 240.0 - width * 0.5
			check(arena.ground.position == Vector2(left, 203) and arena.ground.end.x == left + width, "%s %d: piano" % [id, width])
			for spots: Array in [[Vector2(left, 203), Vector2(left + 60, 203)], [Vector2(left + width - 60, 203), Vector2(left + width, 203)],
					[Vector2(left, 203), Vector2(left + width, 203)], [Vector2(230, 60), Vector2(290, 203)]]:
				for i in 90:
					arena._follow_level(spots[0], spots[1])
					var line := 135.0 + (203.0 - cam.position.y) * cam.zoom.x
					if absf(line - Backdrop.FEET_Y) > 0.01:
						check(false, "%s: piedi alla riga %s" % [id, line])
				for spot: Vector2 in spots:
					var at := (spot - cam.position) * cam.zoom.x + Vector2(240, 135)
					check(at.x > 30 and at.x < 450 and at.y - 70 * cam.zoom.x > Backdrop.COVERED, "%s %d: %s inquadrato %s" % [id, width, spot, at])


func test_classic_scenery_clock_and_rounds() -> void:
	_stage = "forest"
	await _classic_duel(&"savage_rex", &"dune_titan", 90.0)
	GameSession.rage_enabled = true
	var before := _battle.stage_tick
	step(10)
	check(_battle.stage_tick == before + 10, "gli effetti seguono i tick")
	f().percent = 99.0
	step()
	before = _battle.stage_tick
	step(30)
	check(_battle.in_cut() and _battle.stage_tick == before, "fermi nel primo piano")
	step(30)
	var backdrop := _battle.arena.backdrop
	f(1).percent = f(1).stats.max_hp - 1.0
	f(1)._rage_used = true
	f(1).poison(120)
	step(Battle.ROUND_RESULT + 140)
	check(_battle.round_number == 2 and _battle.arena.backdrop == backdrop and GameSession.stage_id == "forest", "stessa arena nel nuovo round: %d" % _battle.round_number)
	await start(&"savage_rex", &"dune_titan")
	check(GameSession.stage_id == "forest" and _battle.arena.backdrop != null, "stessa arena nella rivincita")


func test_select_scenery_screen() -> void:
	GameSession.set_stage("plains", 640)
	var screen: Control = load("res://scenes/stage_select.tscn").instantiate()
	add_child(screen)
	check(screen._choice == 3, "parte dalla scelta attuale")
	screen._choice = StageRegistry.selectable().size() - 1
	for player in InputConfig.PLAYERS:
		for step_to: Array in [[&"right", 0], [&"right", 1], [&"left", 0], [&"left", screen._stages.size() - 1]]:
			var event := InputEventAction.new()
			event.action = InputConfig.action_name(player, step_to[0])
			event.pressed = true
			screen._unhandled_input(event)
			check(screen._choice == step_to[1], "P%d %s: %d" % [player + 1, step_to[0], screen._choice])
	screen._resize(1)
	check(screen._width == 800, "lunghezza")
	screen.free()


# --- Folgore: Storm Fang ----------------------------------------------------

## Zinogre gia' elettrificato, con "left" tick di energia.
func _electrify(left := 720) -> void:
	f().set_charges(3)
	f().ability.power = left


func _bolts() -> Array:
	return _battle.projectiles.filter(func(item: Projectile) -> bool: return item is Bolt)


func test_classic_volt_gather() -> void:
	for side: int in [1, -1]:
		await _classic_duel(&"storm_fang", &"dune_titan", 200.0, side)
		_p1.hold([B])
		for i in 166:
			step()
			check(f().charges == (0 if i < 25 else 1 if i < 95 else 2 if i < 165 else 3), "tacche al tick %d: %d" % [i, f().charges])
		check(f().ability.power == 720 and f(1).percent == 0.0, "elettrificato, nessun colpo")
		step(65)
		check(f().state != Fighter.State.ATTACK and _bolts().is_empty(), "tenere premuto non lancia lo sciame")
		_p1.hold([]); step()
		check(is_equal_approx(f().ability.run_factor(), 1.1), "corsa +10%")
	# Una pressione sola: una tacca. Una direzione ferma la ripetizione.
	await _classic_duel(&"storm_fang", &"dune_titan", 200.0)
	_tap([B]); step(100)
	check(f().charges == 1, "una pressione, una tacca")
	_p1.hold([B]); step(30); _p1.hold([B, RIGHT]); step(2); _p1.hold([B]); step(90)
	check(f().charges == 2, "la direzione ferma la carica")
	# Solo a terra.
	await _classic_duel(&"storm_fang", &"dune_titan", 200.0)
	_tap([JUMP]); step(8); _tap([B]); step(3)
	check(f().state == Fighter.State.AIR, "non si carica in volo")


func test_classic_volt_timer() -> void:
	await _classic_duel(&"storm_fang", &"dune_titan", 200.0)
	_electrify(3)
	step(2)
	check(f().charges == 3 and f().ability.power == 1, "ultimo tick")
	step()
	check(f().charges == 0 and f().ability.power == 0, "alla fine si riparte da zero")
	# Colpito: le tacche restano, la carica in corso si perde e non riparte.
	f().set_charges(2)
	_place_duel(58.0)
	_p1.hold([B]); _p2.hold([A]); step(); _p2.hold([]); step(89); _p1.hold([])
	check(f().charges == 2 and f().ability.power == 0 and f().percent > 0.0, "interrotta: %d" % f().charges)
	# In Rage il tempo e' fermo e Accumulo e' piu' breve.
	GameSession.rage_enabled = true
	await _classic_duel(&"storm_fang", &"dune_titan", 200.0)
	_electrify(300)
	f().percent = 80.0
	step(1 + 54 + 360)
	check(f().ability.power == 299 and f().rage_left == 0, "fermo in Rage: %d" % f().ability.power)
	step()
	check(f().ability.power == 298, "poi riprende")
	await _classic_duel(&"storm_fang", &"dune_titan", 200.0)
	f().percent = 80.0
	step(56)
	check(f().rage_left > 0 and f().charges == 0, "la Rage non regala tacche")
	_tap([B])
	var poses: Array[int] = []
	for i in 19:
		if poses.is_empty() or poses[-1] != f().visual.frame:
			poses.append(f().visual.frame)
		step()
	check(f().charges == 0 and poses == [0, 1, 2, 3, 4], "avvio corto con tutte le pose: %s" % [poses])
	step()
	check(f().charges == 1, "accredito dopo 20 tick")


func test_classic_volt_specials() -> void:
	for side: int in [1, -1]:
		var ahead := RIGHT if side > 0 else LEFT
		var behind := LEFT if side > 0 else RIGHT
		for row: Array in [[[B], "special_neutral", 3], [[ahead, B], "special_forward", 1], [[UP, B], "special_up", 1], [[DOWN, B], "special_down", 2], [[behind, B], "special_back", 0]]:
			await _classic_duel(&"storm_fang", &"dune_titan", 260.0, side)
			_electrify()
			_p1.hold(row[0]); step(); _p1.hold([])
			step(f().data.get(row[1]).startup)
			check(_bolts().size() == row[2] and f().charges == 3, "%s lato %d: %d scariche" % [row[1], side, _bolts().size()])
			check(f().ability.mark.is_empty() == (row[1] != "special_back"), "%s: scia" % row[1])
			step(110)
			check(_bolts().is_empty(), "%s: finite" % row[1])
		# Sciame: tre sfere, un colpo solo da 10.
		await _classic_duel(&"storm_fang", &"dune_titan", 200.0, side)
		_electrify()
		_tap([B]); step(100)
		check(f(1).percent == 10.0, "sciame: %s" % f(1).percent)
		# Zampe: 6 + 6 + 10; una sola pressione, una sola zampata.
		for presses: Array in [[[0], 6.0], [[0, 19, 42], 22.0]]:
			await _classic_duel(&"storm_fang", &"dune_titan", 108.0, side)
			for i in 115:
				_p1.hold([] if i not in presses[0] else [ahead, B] if i == 0 else [B]); step()
			check(f(1).percent == presses[1], "zampate %s: %s" % [presses[0], f(1).percent])
		# Scia: il secondo comando riporta al punto, anche in ricarica; poi non c'e' piu'.
		await _classic_duel(&"storm_fang", &"dune_titan", 200.0, side)
		_electrify()
		_tap([behind, B]); step(f().data.special_back.startup)
		var spot: float = f().ability.mark.at.x
		step(28)
		check(absf(f().position.x - spot) > 15.0, "passo indietro")
		_tap([behind, B]); step(f().data.special_back.startup)
		check(absf(f().position.x - spot) < 0.1 and f().ability.mark.is_empty() and _bolts().size() == 1, "tornato alla scia")
	# Un impulso in ritardo si schiva e avvisa prima di colpire.
	await _classic_duel(&"storm_fang", &"dune_titan", 58.0)
	f().ability._pulse(Vector2(58, -13), 23.0, 3.0, 6)
	step(6)
	check(f(1).percent == 0.0, "preavviso innocuo")
	step()
	check(f(1).percent == 3.0, "poi colpisce")


func test_classic_volt_mirror_and_rounds() -> void:
	await _classic_duel(&"storm_fang", &"storm_fang", 200.0)
	_electrify()
	check(f(1).charges == 0 and f(1).ability.power == 0, "riserve separate")
	_tap([LEFT, B]); step(12)
	_battle.add_bolt(Bolt.make(f(), Bolt.Look.WAVE, Vector2(100, 190), Vector2.ZERO, 200, 9.0, 5.0, _battle.next_volley()))
	f(1).percent = f(1).stats.max_hp
	step()
	check(_battle.phase == Battle.Phase.ROUND_OVER and f().charges == 0 and f().ability.power == 0 and f().ability.mark.is_empty()
		and _bolts().is_empty(), "azzerato al KO")
	step(Battle.ROUND_RESULT + Battle.ROUND_INTRO + 2)
	check(f().charges == 0 and f(1).charges == 0 and f().can_be_hit(), "nuovo round pulito")


# --- Glavenus --------------------------------------------------------------

const GLAVENUS := "res://creatures/inferno_blade/art/"


## Le zone vulnerabili sono quelle consegnate per la cella mostrata, a ogni tick e nei due versi.
func test_classic_glavenus_boxes() -> void:
	var clips: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GLAVENUS + "clips.json"))
	var anchors: Array = JSON.parse_string(FileAccess.get_file_as_string(GLAVENUS + "anchors.json"))
	for side: int in [1, -1]:
		await _classic_duel(&"inferno_blade", &"storm_fang")
		for slot: String in ["", "normal_neutral", "normal_forward", "normal_back", "special_neutral", "special_back", "air_down"]:
			_reset_duel(300.0, side)
			if slot:
				f()._begin_attack(f().data.get(slot), Vector2.ZERO)
			var heads := {}
			for i in 40:
				step()
				var cell := int(clips[String(f().visual.animation)].frames[f().visual.frame][0])
				var boxes := f().hurtboxes()
				for k in 3:
					var box: Array = anchors[cell].body_boxes[k]
					var left: float = box[0] if side > 0 else -box[1]
					check(boxes[k] == Rect2(f().position + Vector2(left, -box[3]), Vector2(box[1] - box[0], box[3] - box[2])), "%s cella %d zona %d" % [slot, cell, k])
				heads[boxes[2].get_center().x > f().position.x] = true
			check(heads.size() == (2 if slot in ["normal_forward", "normal_back", "special_back", "air_down"] else 1), "%s: il muso segue il giro: %s" % [slot, heads])


## Colore della lama e della scia: sempre quelli del livello, anche mentre il colpo lo spende.
func test_classic_glavenus_heat() -> void:
	await _classic_duel(&"inferno_blade", &"dune_titan", 200.0)
	var levels: Array[SpriteFrames] = []
	for path in f().data.level_frames:
		levels.append(load(path))
	check(levels.size() == 3 and f().visual.sprite_frames == levels[0], "parte fredda")
	var trail := func(level: int) -> bool:
		var frames: SpriteFrames = load(f().data.level_effects[level])
		return f().visual.sprite_frames == levels[level] and f().visual._trail.texture == frames.get_frame_texture(f().visual.animation, f().visual.frame)
	for level in 2:
		_tap([B])
		while f().runner.frame < 28:
			check(f().charges == level and trail.call(level), "affilatura %d: prima" % level)
			step()
		check(f().charges == level + 1 and trail.call(level + 1), "affilatura %d: al primo tick attivo" % level)
		step(100)
	# Due fendenti: 16 e poi 14, uno per volta anche a contatto prolungato.
	for row: Array in [[2, 16.0], [1, 14.0]]:
		_place_duel(58.0)
		f(1).percent = 0.0
		_tap([RIGHT, B])
		while f().runner.is_running():
			var at := f().runner.frame
			var shown: int = row[0] if at < 25 else 1
			check(trail.call(shown), "livello %d tick %d" % [row[0], at])
			step()
		check(f(1).percent == row[1] and f().charges == 1, "danno %s, resta %d" % [f(1).percent, f().charges])
		step(120)
	# Interrotta prima del tick attivo non da' nulla.
	f().set_charges(0)
	_place_duel(200.0)
	_tap([B]); step(15)
	f().receive_hit(_dummy(3.0), -1); step(60)
	check(f().charges == 0 and trail.call(0), "interruzione")


## Bonus di ogni speciale, consumo a vuoto, normali senza consumo, raffreddamento e Rage.
func test_classic_glavenus_temper() -> void:
	for row: Array in [["special_forward", 13.0], ["special_up", 10.0], ["special_down", 15.0], ["special_back", 11.0]]:
		for level in 3:
			await _classic_duel(&"inferno_blade", &"dune_titan", 58.0)
			f().set_charges(level)
			f()._begin_attack(f().data.get(row[0]), Vector2.ZERO); step(60)
			check(f(1).percent == row[1] + [0.0, 1.0, 3.0][level], "%s livello %d: %s" % [row[0], level, f(1).percent])
			check(f().charges == mini(level, 1), "%s livello %d: resta %d" % [row[0], level, f().charges])
			_battle.free()
			_battle = null
	await _classic_duel(&"inferno_blade", &"dune_titan", 300.0)
	f().set_charges(2)
	f()._begin_attack(f().data.special_up, Vector2.ZERO); step(90)
	check(f(1).percent == 0.0 and f().charges == 1, "si spende anche a vuoto")
	f().set_charges(2)
	f().ability.reset()
	f()._begin_attack(f().data.normal_forward, Vector2.ZERO); step(60)
	check(f().charges == 2, "i normali non spendono")
	step(239)
	check(f().charges == 2, "299 tick")
	step()
	check(f().charges == 1, "300 tick")
	step(299)
	check(f().charges == 1, "il conto riparte")
	f().rage_left = 100
	step(90)
	check(f().charges == 1, "in Rage non si raffredda")
	f().rage_left = 0
	step()
	check(f().charges == 0 and f(1).charges == 0, "poi riprende")


## Catena da 19, mosse indietro su entrambi i lati, lama in aria e schianto a terra.
func test_classic_glavenus_moves() -> void:
	for side: int in [1, -1]:
		for rival in COMPLETE:
			await _classic_duel(&"inferno_blade", rival, 52.0, side)
			_tap([A])
			for i in 80:
				_p1.hold([A] if i % 4 < 2 and f().chain_stage in [1, 2] and f()._contact_frame >= 0 else [])
				step()
			_p1.hold([])
			check(f(1).percent == 19.0, "catena su %s: %s" % [rival, f(1).percent])
			for slot: String in ["normal_back", "special_back"]:
				for behind in [false, true]:
					_reset_duel(68.0, side)
					f(1).percent = 0.0
					if behind:
						f().facing = -f().facing
					f()._begin_attack(f().data.get(slot), Vector2.ZERO); step(50)
					check(f(1).percent == f().data.get(slot).damage, "%s %s dietro=%s: %s" % [slot, rival, behind, f(1).percent])
			_battle.free()
			_battle = null
	await _classic_duel(&"inferno_blade", &"dune_titan", 58.0)
	_tap([DOWN, A]); step(40)
	check(f(1).percent == 8.0, "falce bassa: %s" % f(1).percent)
	step(60)
	_reset_duel(40.0, 1)
	f(1).percent = 0.0
	f().position = f(1).position - Vector2(40, 40)
	f()._set_state(Fighter.State.AIR)
	f()._begin_attack(f().data.air_down, Vector2.ZERO); step(40)
	check(f(1).percent == 10.0, "lama a piombo: %s" % f(1).percent)


# --- Nargacuga --------------------------------------------------------------

## Danni della scheda, portata sul rivale e catena da 15, nei due versi.
func test_classic_narga_moves() -> void:
	for side: int in [1, -1]:
		await _classic_duel(&"shadow_razor", &"dune_titan", 52.0, side)
		_tap([A])
		for i in 80:
			_p1.hold([A] if i % 4 < 2 and f().chain_stage in [1, 2] and f()._contact_frame >= 0 else [])
			step()
		_p1.hold([])
		check(f(1).percent == 15.0, "catena: %s" % f(1).percent)
		for row: Array in [["normal_forward", 8.0, 60.0], ["normal_down", 6.0, 60.0], ["normal_back", 8.0, 60.0],
				["special_neutral", 6.0, 110.0], ["special_forward", 10.0, 120.0], ["special_down", 14.0, 60.0]]:
			_reset_duel(row[2], side)
			f(1).percent = 0.0
			f()._begin_attack(f().data.get(row[0]), Vector2.ZERO); step(80)
			check(f(1).percent == row[1], "%s lato %d: %s" % [row[0], side, f(1).percent])


## Scarta di 14 px, avanza di 70 dal punto raggiunto; la codata arretra di 16.
func test_classic_narga_steps() -> void:
	for side: int in [1, -1]:
		await _classic_duel(&"shadow_razor", &"dune_titan", 300.0, side)
		var from := f().position.x
		f()._begin_attack(f().data.special_forward, Vector2.ZERO)
		var lowest := 0.0
		while f().state == Fighter.State.ATTACK:
			step()
			lowest = minf(lowest, (f().position.x - from) * side)
		check(absf(lowest + 14.0) < 1.0 and absf((f().position.x - from) * side - 56.0) < 1.5, "zigzag: %s %s" % [lowest, (f().position.x - from) * side])
		from = f().position.x
		f()._begin_attack(f().data.normal_back, Vector2.ZERO); step(40)
		check(absf((f().position.x - from) * side + 16.0) < 1.0, "codata: %s" % ((f().position.x - from) * side))


## A vuoto la coda resta incastrata 16 tick in piu'; a segno o in Rage no.
func test_classic_narga_stuck_tail() -> void:
	for row: Array in [[300.0, 0, 50], [60.0, 0, 34], [300.0, 200, 34]]:
		await _classic_duel(&"shadow_razor", &"dune_titan", row[0])
		f().rage_left = row[1]
		var slam := f().data.special_down
		f()._begin_attack(slam, Vector2.ZERO)
		var recovery := 0
		for i in 120:
			var frozen := _battle.freeze > 0
			step()
			if f().state != Fighter.State.ATTACK:
				break
			recovery += int(not frozen and f().runner.frame >= slam.startup + slam.active)
		check(recovery == row[2], "distanza %s rage %s: recupero %d" % [row[0], row[1], recovery])


## L'Ombra: da schivata precisa o contrattacco riuscito, 90 tick, +3 al primo colpo soltanto.
func test_classic_narga_shadow() -> void:
	# Schivata sul colpo, e schivata senza nessun colpo.
	for close in [true, false]:
		await _classic_duel(&"shadow_razor", &"dune_titan", 52.0 if close else 300.0)
		var blow := f(1).data.normal_neutral
		f(1)._begin_attack(blow, Vector2.ZERO)
		step(blow.startup - 4)
		_tap([DODGE])
		step(8)
		check((f().ability.shadow > 0) == close and f().percent == 0.0, "vicino %s: Ombra %s" % [close, f().ability.shadow])
	# Contrattacco riuscito: 11, poi +3 una volta sola.
	await _classic_duel(&"shadow_razor", &"dune_titan", 52.0)
	var bite := f(1).data.normal_neutral
	f(1)._begin_attack(bite, Vector2.ZERO)
	step(bite.startup - 6)
	f()._begin_attack(f().data.special_back, Vector2.ZERO)
	step(12)
	check(f().percent == 0.0 and f(1).percent == 11.0 and f().ability.shadow > 0, "risposta: %s, Ombra %s" % [f(1).percent, f().ability.shadow])
	for expected: float in [11.0, 8.0]:
		_place_duel(56.0)
		f(1).percent = 0.0
		f()._begin_attack(f().data.normal_forward, Vector2.ZERO); step(50)
		check(f(1).percent == expected and f().ability.shadow == 0, "lama d'ala: %s invece di %s" % [f(1).percent, expected])
	# Scade dopo 90 tick, ma non durante la Rage; il ventaglio di aculei vale un colpo solo.
	_reset_duel(300.0)
	f().ability.shadow = 90
	step(89)
	check(f().ability.shadow == 1, "89 tick: %s" % f().ability.shadow)
	step()
	check(f().ability.shadow == 0, "90 tick")
	f().ability.shadow = 1
	f().rage_left = 100
	step(60)
	check(f().ability.shadow == 1, "in Rage non scade")
	_place_duel(100.0)
	f(1).percent = 0.0
	f()._begin_attack(f().data.special_neutral, Vector2.ZERO); step(60)
	check(f(1).percent == 9.0 and f().ability.shadow == 0, "aculei in Ombra: %s" % f(1).percent)


# --- Mosse indietro e taglia dei set completi ---------------------------------

## Una mossa indietro raggiunge sempre il rivale che si ha davanti e lo allontana, nei due versi.
func test_classic_back_moves_reach() -> void:
	for side: int in [1, -1]:
		for id in COMPLETE:
			await _classic_duel(id, &"dune_titan", 58.0, side)
			for slot: String in ["normal_back", "special_back"]:
				if f().data.get(slot).counter:
					continue # Un contrattacco non colpisce da solo.
				_reset_duel(58.0, side)
				f().set_charges(0)
				f(1).percent = 0.0
				var from := f(1).position.x
				f()._begin_attack(f().data.get(slot), Vector2.ZERO); step(60)
				check(f(1).percent > 0.0 and (f(1).position.x - from) * side > 0.0, "%s %s: %s danni, spostato di %s" % [id, slot, f(1).percent, f(1).position.x - from])
			_battle.free()
			_battle = null


## Zinogre si gira di spalle solo per la frustata: disegno e zone del corpo insieme, verso logico fermo.
func test_classic_turned_back() -> void:
	for side: int in [1, -1]:
		await _classic_duel(&"storm_fang", &"dune_titan", 200.0, side)
		var attack := f().data.normal_back
		check(attack.turned == Vector2i(5, 20), "tick della girata")
		f()._begin_attack(attack, Vector2.ZERO)
		while f().runner.is_running():
			var turned := f().runner.frame >= 5 and f().runner.frame < 20
			f().visual.refresh()
			check(f().facing == side and f().visual.flip_h == ((side < 0) != turned), "disegno al tick %d" % f().runner.frame)
			var head: Rect2 = f().hurtboxes()[2]
			check((head.get_center().x > f().position.x) == ((side > 0) != turned), "testa al tick %d" % f().runner.frame)
			step()
		check(f().shown_side() == side, "torna di fronte")


## Attesa e mosse hanno la stessa taglia, i piedi sulla stessa riga e il bordo scuro.
func test_classic_models_match() -> void:
	var rims: Array[float] = []
	for id in COMPLETE:
		var frames := _creature(id).sprite_frames
		var sheet := (frames.get_frame_texture(&"idle", 0) as AtlasTexture).atlas.get_image()
		sheet.convert(Image.FORMAT_RGBA8)
		var areas := {}
		for anim: StringName in [&"idle", &"normal_neutral", &"normal_forward", &"walk"]:
			var sizes: Array[int] = []
			for i in frames.get_frame_count(anim):
				var tile := sheet.get_region(Rect2i((frames.get_frame_texture(anim, i) as AtlasTexture).region))
				var solid := 0
				var rim := 0.0
				var edge := 0
				var bytes := tile.get_data()
				for at in range(3, bytes.size(), 4):
					solid += int(bytes[at] > 127)
				sizes.append(solid)
				if anim == &"idle":
					check(tile.get_used_rect().end.y == 105, "%s attesa %d: piedi a %d" % [id, i, tile.get_used_rect().end.y])
					if i == 0:
						for y in range(1, 127):
							for x in range(1, 191):
								if tile.get_pixel(x, y).a > 0.5 and (tile.get_pixel(x - 1, y).a < 0.5 or tile.get_pixel(x + 1, y).a < 0.5 or tile.get_pixel(x, y - 1).a < 0.5 or tile.get_pixel(x, y + 1).a < 0.5):
									rim += tile.get_pixel(x, y).get_luminance()
									edge += 1
						rims.append(rim / edge)
			sizes.sort()
			@warning_ignore("integer_division")
			areas[anim] = sizes[sizes.size() / 2]
		for anim: StringName in areas:
			var ratio := sqrt(float(areas[&"idle"]) / areas[anim])
			check(ratio > 0.88 and ratio < 1.12, "%s: attesa contro %s %.2f" % [id, anim, ratio])
	check(rims.all(func(value: float) -> bool: return value < 0.3), "bordi scuri: %s" % [rims])


# --- Tuono: corpi, scavo, vita e comandi --------------------------------------

func test_classic_tuono_bodies() -> void:
	var roster := _roster()
	for id in COMPLETE:
		var data := _creature(id)
		check(data.body_boxes.size() == 3 and data.stats.max_hp == roster[id].stats.hp, "%s: zone e PV" % id)
		for i in 3:
			var box: Array = roster[id].body_boxes[i]
			check(data.body_boxes[i] == Rect2(box[0], -box[3], box[1] - box[0], box[3] - box[2]), "%s: zona %d" % [id, i])
		for move: Dictionary in roster[id].moves + roster[id].tech:
			var attack: AttackData = data.get(_slot(move))
			var shape: Variant = move.hit_shape
			if shape == null:
				check(not attack.has_hitbox(), "%s %s: nessuna area" % [id, move.id])
			elif shape.size() == 3:
				check(attack.circular and attack.hitbox_size.x == shape[2] * 2.0 and attack.hitbox_offset == Vector2(shape[0], -shape[1]), "%s %s: cerchio" % [id, move.id])
			else:
				check(attack.hitbox_at(Vector2.ZERO, 1) == Rect2(shape[0], -shape[3], shape[1] - shape[0], shape[3] - shape[2]), "%s %s: area" % [id, move.id])
		# Specchiate: il muso sporge dalla parte in cui si guarda.
		await _classic_duel(id, &"dune_titan", 200.0)
		var head := f().hurtboxes()[2]
		f().facing = -1
		var turned := f().hurtboxes()[2]
		check(is_equal_approx(head.end.x - f().position.x, f().position.x - turned.position.x) and head.size == turned.size, "%s: specchiate" % id)
	# Chi e' in volo sopra la testa non viene toccato dai colpi bassi.
	await _classic_duel(&"storm_fang", &"dune_titan", 58.0)
	f(1).position.y -= 60
	_tap([DOWN, A]); step(8)
	check(f(1).percent == 0.0, "colpo basso sotto chi salta")


func test_classic_tuono_dig() -> void:
	for player in 2:
		for side: int in [1, -1]:
			for rival in BETA:
				for gap: float in [58.0, 135.0, 270.0]:
					for corner in [false, true]:
						await _classic_duel(&"dune_titan" if player == 0 else rival, rival if player == 0 else &"dune_titan")
						_dig(f(player), f(1 - player), player, side, gap, corner)
						_battle.free()
						_battle = null
	# In volo sopra la testa si passa e non si viene spostati.
	await _classic_duel(&"dune_titan", &"ember_wing", 110.0)
	_tap([RIGHT, B]); step(38)
	f(1).position = f().position - Vector2(0, 90)
	f(1).velocity = Vector2.ZERO
	step(3)
	check(not f().is_burrowed() and f(1).position.y < 203.0 - 60.0, "rivale in aria")


func _dig(digger: Fighter, rival: Fighter, player: int, side: int, gap: float, corner: bool) -> void:
	var ground := _battle.arena.ground
	var half := rival.stats.hurtbox_size.x * 0.5
	rival.position.x = 240.0 if not corner else ground.end.x - half if side > 0 else ground.position.x + half
	digger.position.x = rival.position.x - side * gap
	_battle._order = signf(f(1).position.x - f().position.x)
	step(2)
	var tag := "g%d %s a %d lato %d%s" % [player, rival.data.id, gap, side, " angolo" if corner else ""]
	var still := rival.position.x
	var pad := _p1 if player == 0 else _p2
	_tap([RIGHT if side > 0 else LEFT, B], pad)
	for i in 39:
		step()
		if rival.position.x != still or i > 3 and not digger.is_burrowed():
			check(false, "%s: tick %d" % [tag, i])
	step()
	var away := (digger.position.x - rival.position.x) * side
	var body := digger.half_width() + rival.half_width()
	check(not digger.is_burrowed() and rival.position.x == still and absf(away) >= body - 0.01, "%s: corpi separati (%s)" % [tag, away])
	check((away > 0.0) == (gap < 200.0 and not corner), "%s: lato di uscita" % tag)
	check(digger.facing == (-side if away > 0.0 else side) and rival.facing == -digger.facing, "%s: di fronte" % tag)
	step(45)
	check(rival.percent == (16.0 if gap < 200.0 else 0.0), "%s: danno %s" % [tag, rival.percent])


func test_classic_tuono_up_and_jump() -> void:
	# Su + attacco nello stesso tick: mossa alta da terra, senza salto dopo.
	for row: Array in [[A, "normal_up"], [B, "special_up"]]:
		await _classic_duel(&"dune_titan", &"ember_wing", 250.0)
		_p1.hold([UP, row[0]]); step()
		check(f().runner.attack == f().data.get(row[1]) and f().is_on_floor(), "%s da terra" % row[1])
	await _classic_duel(&"dune_titan", &"ember_wing", 250.0)
	_p1.hold([UP, A]); step(60)
	check(f().is_on_floor(), "la mira non diventa un salto")
	# Salto e su valgono uguale; tenerli premuti non spende il secondo, premerli di nuovo si'.
	for key: StringName in [UP, JUMP]:
		await _classic_duel(&"dune_titan", &"ember_wing", 250.0)
		_p1.hold([key]); step(20)
		check(f().state == Fighter.State.AIR and f().jumps_left == 1, "%s: un salto" % key)
		_p1.hold([]); step(); _p1.hold([key]); step()
		check(f().jumps_left == 0 and f().velocity.y < -150.0, "%s: secondo salto" % key)
	# Tenere Su non attiva il volo senza secondo salto.
	await _classic_duel(&"ember_wing", &"dune_titan", 250.0)
	_p1.hold([UP])
	var glided := 0
	for i in 200:
		step()
		glided += int(f().gliding)
	check(glided == 0, "nessun volo con un salto: %d" % glided)
	# Il finale alto della catena non lascia un salto in sospeso.
	await _classic_duel(&"ember_wing", &"dune_titan", 58.0)
	for i in 70:
		_p1.hold([A, UP] if i == 14 else [A] if i in [0, 6] else []); step()
	check(f(1).percent == 18.0 and f().is_on_floor() and f().state == Fighter.State.IDLE, "finale alto")


## Le dita non premono mai nello stesso tick: "su" puo' arrivare un po' prima dell'attacco.
func test_classic_up_normal_never_jumps() -> void:
	await _check_up_attack(A, &"normal_up")


func test_classic_up_special_never_jumps() -> void:
	await _check_up_attack(B, &"special_up")


func _check_up_attack(button: StringName, slot: StringName) -> void:
	for id in FOURTEEN:
		await _classic_duel(id, &"ember_wing", 250.0)
		var attack: AttackData = f().data.get(slot)
		var from := f().position
		var hops := [0]
		f().jumped.connect(func() -> void: hops[0] += 1)
		for early in range(0, Fighter.UP_ATTACK_WINDOW + 1):
			var tag := "%s %s, su %d tick prima" % [id, slot, early]
			if early > 0:
				_p1.hold([UP]); step(early)
			_p1.hold([UP, button]); step()
			check(f().state == Fighter.State.ATTACK and f().runner.attack == attack, "%s: mossa alta" % tag)
			check(f().is_on_floor() and absf(f().position.y - from.y) < 0.1, "%s: da terra (%s)" % [tag, from.y - f().position.y])
			check(f().jumps_left == f().stats.max_jumps - 1, "%s: nessun salto speso" % tag)
			# Fino allo slancio previsto dalla mossa stessa si resta a terra, e dopo non parte un salto.
			hops[0] = 0
			var lift_tick := 2 if id == &"ember_wing" and slot == &"normal_up" else (attack.impulse_frame if attack.impulse.y != 0.0 else 999)
			while f().state == Fighter.State.ATTACK and f().runner.frame < lift_tick:
				check(f().is_on_floor(), "%s: resta a terra" % tag)
				step()
			step(10)
			_p1.hold([]); step(80)
			check(hops[0] == 0 and f().is_on_floor() and f().state == Fighter.State.IDLE, "%s: nessun salto dopo" % tag)
			f().runner.reset()
			f().position.x = from.x


func test_classic_up_attack_and_real_jumps() -> void:
	# Passato il margine e' un salto vero: la mossa alta esce in aria.
	await _classic_duel(&"dune_titan", &"ember_wing", 250.0)
	_p1.hold([UP]); step(Fighter.UP_ATTACK_WINDOW + 2); _p1.hold([UP, A]); step()
	check(f().runner.attack == f().data.normal_up and not f().is_on_floor(), "mossa alta in salto")
	# Chi lascia "su" prima dell'attacco vuole saltare.
	await _classic_duel(&"dune_titan", &"ember_wing", 250.0)
	_p1.hold([UP]); step(2); _p1.hold([A]); step(4)
	check(f().state == Fighter.State.ATTACK and f().runner.attack == f().data.normal_neutral and not f().is_on_floor(), "colpo in salto")
	# Annullando il salto i piedi sono subito a terra, ma il disegno scende senza scatti.
	for id: StringName in [&"dune_titan", &"gale_crown"]:
		await _classic_duel(id, &"ember_wing", 250.0)
		var floor_y := f().position.y
		_p1.hold([UP]); step(Fighter.UP_ATTACK_WINDOW)
		var shown := f().position.y + f().visual.position.y
		check(floor_y - shown > 8.0, "%s: era gia' in volo" % id)
		_p1.hold([UP, A])
		var trace := []
		# Chi ha una sola posa scatta poi verso l'alto con il colpo: si guarda solo l'avvio.
		for i in 6:
			step()
			var now := f().position.y + f().visual.position.y
			trace.append(snappedf(floor_y - now, 0.1))
			check(absf(now - shown) <= 6.0, "%s: disegno senza scatti %s" % [id, trace])
			shown = now
		check(absf(shown - floor_y) <= 3.0, "%s: disegno a terra %s" % [id, trace])
	# In aria la mossa alta non spende il secondo salto.
	await _classic_duel(&"dune_titan", &"ember_wing", 250.0)
	_p1.hold([UP]); step(14); _p1.hold([]); step(2)
	var speed := f().velocity.y
	_p1.hold([UP]); step(3)
	check(f().jumps_left == 0 and f().velocity.y < speed, "secondo salto partito")
	_p1.hold([UP, A]); step()
	check(f().jumps_left == 1 and f().velocity.y > speed and f().runner.attack == f().data.normal_up, "secondo salto restituito")
	# Con la mossa in ricarica non succede nulla, e soprattutto non si salta.
	await _classic_duel(&"dune_titan", &"ember_wing", 250.0)
	f().runner._cooldowns[f().data.special_up] = 200
	for early in [0, 2]:
		_p1.hold([UP] if early else []); step(maxi(early, 1)); _p1.hold([UP, B]); step(); _p1.hold([UP]); step(25)
		check(f().is_on_floor() and f().state == Fighter.State.IDLE, "in ricarica non salta (%d)" % early)
		_p1.hold([]); step(20)
	# Catena gia' prenotata: ripetere su + attacco non lascia un salto in sospeso.
	await _classic_duel(&"ember_wing", &"dune_titan", 58.0)
	var hops := [0]
	f().jumped.connect(func() -> void: hops[0] += 1)
	for i in 80:
		_p1.hold([A] if i in [0, 6, 14] else [A, UP] if i in [16, 18, 20, 22] else []); step()
	check(hops[0] == 0, "ripetere la mira non salta")


func test_classic_tuono_panels() -> void:
	# I pannelli si disegnano in ogni stato, anche con due creature uguali.
	GameSession.rage_enabled = true
	for id in FOURTEEN:
		_stage = "plains"
		await _classic_duel(id, id, 120.0)
		var hud: BattleHud = _battle.get_node("Hud")
		check(hud._icon(0) != null and hud._icon(0) == hud._icon(0), "%s: icona" % id)
		check(f().ability.icons().y <= 3, "%s: risorse nel pannello" % id)
	check(_creature(&"storm_fang").title() == "ZINOGRE" and _creature(&"thunder_ape").title() == "THUNDER APE", "nomi mostrati")


func test_classic_burrow_lengths() -> void:
	for side: int in [1, -1]:
		for row: Array in [["special_forward", 36, 162.0], ["special_down", 48, 0.0]]:
			await _classic_duel(&"dune_titan", &"ember_wing", 300.0, side)
			var from := f().position.x
			f()._begin_attack(f().data.get(row[0]), Vector2.ZERO)
			var under := 0
			for i in 100:
				step()
				under += int(f().is_burrowed())
			check(under == row[1] and absf((f().position.x - from) * side - row[2]) < 0.6, "%s: %d tick, %s px" % [row[0], under, f().position.x - from])
	# Il nuovo riposo di Diablos: chiuso, nell'atlante e nella posa ferma.
	var frames := _creature(&"dune_titan").shown_frames()
	check(frames.get_frame_count(&"idle") == 16, "16 pose")


# --- Allenamento contro il bot ----------------------------------------------

## Partita con il bot vero al posto del secondo giocatore; "both" ne mette uno anche al primo.
func _bot_duel(p1: StringName, p2: StringName, mode: BotInput.Mode, level: BotInput.Level, seed_value: int, both := false) -> void:
	GameSession.bot_mode = mode
	GameSession.bot_level = level
	await start(p1, p2)
	for i in ([0, 1] if both else [1]):
		var bot := BotInput.new(i)
		bot.random.seed = seed_value * 10 + i
		bot.fighter = f(i)
		bot.cancel_opposites = true
		f(i).input = bot


func _bot_variety(ids: Array) -> void:
	for id: StringName in ids:
		var used := {}
		var hits := 0
		for seed_value in 4:
			await _bot_duel(id, FOURTEEN[(FOURTEEN.find(id) + seed_value * 3 + 1) % 14], BotInput.Mode.FIGHT, BotInput.Level.HARD, seed_value, true)
			GameSession.rage_enabled = true
			var last: AttackData = null
			for i in 2400:
				step()
				var now := f().runner.attack
				if now != last and now:
					used[now.slot] = true
				last = now
				hits += int(f().runner.has_hit() and f().runner.frame == now.startup) if now else 0
				if not is_finite(f().position.x) or f().position.x < f().ground_limits.x or f().position.x > f().ground_limits.y:
					check(false, "%s: fuori dall'arena" % id)
					return
				if _battle.phase == Battle.Phase.FINISHED:
					break
		check(used.size() >= 7, "%s: solo %d mosse diverse %s" % [id, used.size(), used.keys()])
		check(hits > 5, "%s: %d colpi a segno" % [id, hits])


func test_classic_bot_variety_a() -> void:
	await _bot_variety(FOURTEEN.slice(0, 5))


func test_classic_bot_variety_b() -> void:
	await _bot_variety(FOURTEEN.slice(5, 10))


func test_classic_bot_variety_c() -> void:
	await _bot_variety(FOURTEEN.slice(10))


## Un livello piu' alto vince di piu' contro uno piu' basso, con la stessa creatura.
func _bot_levels(better: BotInput.Level, worse: BotInput.Level) -> void:
	var won := [0, 0]
	for id: StringName in [&"ember_wing", &"dune_titan", &"savage_rex", &"storm_fang", &"shadow_razor", &"solar_ram"]:
		for seed_value in 2:
			await _bot_duel(id, id, BotInput.Mode.FIGHT, better, seed_value, true)
			for i in 9000:
				# I due bot leggono il livello quando pensano: si alterna attorno al tick di ognuno.
				(f(0).input as BotInput).level_override = better if seed_value == 0 else worse
				(f(1).input as BotInput).level_override = worse if seed_value == 0 else better
				step()
				if _battle.phase == Battle.Phase.FINISHED:
					break
			if _battle.phase == Battle.Phase.FINISHED:
				won[_battle.winner if seed_value == 0 else 1 - _battle.winner] += 1
	print("   livelli %d-%d: %s" % [better, worse, won])
	check(won[0] >= 8 and won[0] + won[1] == 12, "vittorie %s" % [won])


func test_classic_bot_levels_hard() -> void:
	await _bot_levels(BotInput.Level.HARD, BotInput.Level.MEDIUM)


func test_classic_bot_levels_easy() -> void:
	await _bot_levels(BotInput.Level.MEDIUM, BotInput.Level.EASY)


func test_classic_bot_modes() -> void:
	# Fermo: non si muove e non attacca.
	await _bot_duel(&"ember_wing", &"dune_titan", BotInput.Mode.STAND, BotInput.Level.HARD, 1)
	var at := f(1).position
	step(600)
	check(f(1).position == at and f().percent == 0.0, "fermo")
	# Attacca chi non si difende, e lo raggiunge da lontano.
	await _bot_duel(&"ember_wing", &"dune_titan", BotInput.Mode.ATTACK, BotInput.Level.MEDIUM, 1)
	f().position.x = f().ground_limits.x + 40
	step(900)
	check(f().percent > 20.0 or _battle.rounds_won[1] > 0, "attacca: %s" % f().percent)
	# Schiva: non attacca mai e prende meno colpi di chi sta fermo.
	var taken := {}
	var detail := {}
	for mode: BotInput.Mode in [BotInput.Mode.STAND, BotInput.Mode.DODGE]:
		taken[mode] = 0
		await _bot_duel(&"dune_titan", &"ember_wing", mode, BotInput.Level.EASY, 3)
		var slots := ["normal_neutral", "normal_forward", "normal_down", "special_neutral", "special_back"]
		for i in 40:
			f(1).percent = 0.0
			_place_duel(66.0)
			f().runner.reset(); f()._set_state(Fighter.State.IDLE); f(1)._set_state(Fighter.State.IDLE); f(1).dodge_cooldown = 0
			step(34)
			f()._begin_attack(f().data.get(slots[i % 5]), Vector2.ZERO)
			for k in 60:
				step()
				if f(1).state == Fighter.State.ATTACK:
					check(false, "chi schiva non attacca")
			var hurt := int(f(1).percent > 0.0 or f(1).stun_immunity > 0)
			taken[mode] += hurt
			detail[[mode, slots[i % 5]]] = detail.get([mode, slots[i % 5]], 0) + hurt
			f(1).stun_immunity = 0
	print("   colpi presi %s %s" % [taken, detail])
	check(taken[BotInput.Mode.DODGE] < taken[BotInput.Mode.STAND] * 0.6, "schiva: %s" % [taken])


## "Para" tiene la guardia; chi combatte la usa quando serve e mai contro le prese.
func test_classic_bot_guards() -> void:
	await _bot_duel(&"ember_wing", &"dune_titan", BotInput.Mode.GUARD, BotInput.Level.EASY, 1)
	step(10)
	check(f(1).state == Fighter.State.GUARD, "para")
	_place_duel(50.0)
	f()._begin_attack(f().data.normal_neutral, Vector2.ZERO); step(20)
	check(f(1).percent < 2.0 and f(1).percent > 0.0, "colpo parato: %s" % f(1).percent)
	var guards := 0
	for i in 60:
		await _bot_duel(&"dune_titan", &"ember_wing", BotInput.Mode.FIGHT, BotInput.Level.HARD, i)
		_place_duel(60.0)
		var bot := f(1).input as BotInput
		bot._forget(); bot._memory.clear(); bot._wait = 9999
		step(5)
		f()._begin_attack(f().data.normal_forward, Vector2.ZERO)
		for k in 40:
			step()
			if f(1).state == Fighter.State.GUARD:
				guards += 1
				break
	check(guards > 10 and guards < 50, "il bot para a volte: %d su 60" % guards)
	var bot := f(1).input as BotInput
	check(not bot._can_guard(_creature(&"thunder_ape").special_down) and not bot._can_guard(_creature(&"dune_titan").special_neutral), "prese e ruggiti no")
	GameSession.bot_mode = BotInput.Mode.FIGHT


## Il bot non reagisce a cio' che non puo' ancora aver visto, e nei pannelli i suoi tasti sono normali.
func test_classic_bot_is_fair() -> void:
	for level: BotInput.Level in [BotInput.Level.EASY, BotInput.Level.MEDIUM, BotInput.Level.HARD]:
		var delay: int = BotInput.SKILL[level].delay
		check(delay >= 10, "ritardo umano: %d" % delay)
		for seed_value in 6:
			await _bot_duel(&"dune_titan", &"ember_wing", BotInput.Mode.FIGHT, level, seed_value)
			_place_duel(60.0)
			var bot := f(1).input as BotInput
			bot._forget(); bot._memory.clear(); bot._wait = 9999
			step(5)
			f()._begin_attack(f().data.special_neutral, Vector2.ZERO)
			for i in delay - 1:
				step()
				if f(1).state in [Fighter.State.DODGE, Fighter.State.JUMP_SQUAT, Fighter.State.GUARD]:
					check(false, "reazione al tick %d con ritardo %d" % [i, delay])
	# Colpito o stordito non preme nulla.
	await _bot_duel(&"dune_titan", &"ember_wing", BotInput.Mode.FIGHT, BotInput.Level.HARD, 1)
	f(1)._set_state(Fighter.State.STUNNED)
	f(1)._stun = 40
	step(20)
	check(f(1).state == Fighter.State.STUNNED and (f(1).input as BotInput)._keys.is_empty(), "stordito")


func test_classic_bot_endless_life() -> void:
	await _bot_duel(&"ember_wing", &"dune_titan", BotInput.Mode.STAND, BotInput.Level.EASY, 1)
	GameSession.training = true
	GameSession.endless_life = true
	f(1).percent = f(1).stats.max_hp + 30.0
	step()
	check(_battle.phase == Battle.Phase.FIGHTING and f(1).hit_points() == 1.0, "nessun KO")
	step(Battle.REFILL_DELAY - 5)
	check(f(1).hit_points() == 1.0, "si aspetta la fine dei colpi")
	step(10)
	check(f(1).percent == 0.0, "vita piena")
	# Fuori dall'allenamento l'opzione non conta.
	GameSession.training = false
	f(1).percent = f(1).stats.max_hp
	step()
	check(_battle.phase == Battle.Phase.ROUND_OVER, "KO normale in due")


func test_classic_bot_only_in_training() -> void:
	for training in [true, false]:
		GameSession.training = training
		await _classic_duel(&"ember_wing", &"dune_titan")
		_battle.free()
		GameSession.creatures = [_creature(&"ember_wing"), _creature(&"dune_titan")] as Array[CreatureData]
		_battle = BATTLE.instantiate()
		_battle.auto_step = false
		add_child(_battle)
		check(f(1).input is BotInput == training and not f(0).input is BotInput, "bot solo in allenamento")
		check(GameSession.player_tag(1) == ("BOT" if training else "P2"), "nome")
		var hud: BattleHud = _battle.get_node("Hud")
		hud._open_menu("PAUSA", true)
		var texts: Array = hud._menu.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
		check(texts.any(func(t: String) -> bool: return t.begins_with("BOT: ")) == training, "opzioni in pausa: %s" % [texts])
		check(hud._menu.position.y >= 0 and hud._menu.position.y + hud._menu.size.y <= 270, "menu dentro lo schermo: %s" % hud._menu.size)
	GameSession.bot_mode = BotInput.Mode.FIGHT
	GameSession.bot_level = BotInput.Level.MEDIUM


func test_select_training() -> void:
	GameSession.training = true
	for pad in [false, true]:
		var screen := _select_screen(&"ember_wing", &"dune_titan")
		_select_press(screen, 1, &"right", pad)
		check(screen._cursor == [0, 1], "il secondo giocatore non sceglie")
		_select_press(screen, 0, &"right", pad)
		_select_press(screen, 0, &"normal", pad)
		check(screen._locked == [true, false] and screen._cursor == [1, 1], "propria creatura")
		_select_press(screen, 0, &"right", pad)
		check(screen._cursor == [1, 2], "poi quella del bot")
		_select_press(screen, 0, &"special", pad)
		check(screen._locked == [false, false], "si torna alla propria")
		_select_press(screen, 0, &"normal", pad)
		_select_press(screen, 0, &"normal", pad)
		check(screen._starting and GameSession.creatures[0].id == &"dune_titan" and GameSession.creatures[1].id == &"savage_rex", "avvio")
		screen.free()


func test_classic_diablos_a2() -> void:
	for rage in [false, true]:
		for row: Array in [[[B],12,14], [[RIGHT,B],16,18], [[LEFT,B],7,7], [[UP,B],12,14], [[A],6,8], [[DOWN,A],9,11], [[LEFT,A],8,8], [[UP,A],8,10]]:
			await _classic_duel(&"dune_titan", &"ember_wing", 58.0)
			f().rage_left = 400 if rage else 0
			_tap(row[0])
			step(100)
			check(f(1).percent == row[2 if rage else 1], "%s rage %s danno %s" % [row[0],rage,f(1).percent])
		await _classic_duel(&"dune_titan", &"ember_wing", 240.0)
		f().rage_left = 400 if rage else 0
		_tap([DOWN,B])
		step(6)
		var total := 0
		while f().is_burrowed() and total < 165:
			total += 1
			step()
		check(total == (150 if rage else 90), "durata %d" % total)
	for dir in [-1,0,1]:
		await _classic_duel(&"dune_titan", &"ember_wing", 160.0)
		_tap([DOWN,B])
		step(14)
		var start_x := f().position.x
		_p1.hold([RIGHT])
		step(10)
		check(f().position.x > start_x+10, "avanti")
		_p1.hold([LEFT])
		step(10)
		check(absf(f().position.x-start_x)<2, "indietro")
		_tap([B] if dir==0 else [B,LEFT if dir<0 else RIGHT])
		check(f().runner.is_active() and not f().is_burrowed(), "uscita")
		step(6)
		check(absf(f().position.x-start_x)<2 if dir==0 else (f().position.x-start_x)*dir>26, "uscita %d" % dir)


func test_classic_diablos_a2_chains() -> void:
	await _all_chains([&"dune_titan"])


func test_classic_diablos_a2_exit() -> void:
	for dir in [-1,0,1]:
		for rage in [false,true]:
			await _classic_duel(&"dune_titan", &"ember_wing", 58.0, -1 if dir < 0 else 1)
			f().rage_left = 400 if rage else 0
			_tap([DOWN,B])
			step(18)
			_tap([B] if dir==0 else [B,LEFT if dir<0 else RIGHT])
			step(12)
			check(f(1).percent == (15 if rage else 13), "danno Scavo %s" % f(1).percent)
			check(f(1).position.y < f().position.y if dir == 0 else f(1).velocity.x * dir > 0, "lancio %d" % dir)
