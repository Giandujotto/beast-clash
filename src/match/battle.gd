class_name Battle
extends Node2D
## Regole della partita: ordine di aggiornamento, vite, eliminazioni, fine del gioco.

signal phase_changed(phase: Phase)
signal life_lost(player: int, lives_left: int)
signal finished(winner: int) ## -1 = pareggio

enum Phase { COUNTDOWN, FIGHTING, FINISHED, ROUND_OVER }

const FIGHTER_SCENE := preload("res://scenes/fighter.tscn")
const COUNTDOWN_FRAMES := 180
## Annuncio del round e pausa sul risultato, in Classic.
const ROUND_INTRO := 90
const ROUND_RESULT := 130
## Dopo il KO, dentro ROUND_RESULT: fermo immagine, poi un tick mostrato ogni KO_SLOW_RATE.
const KO_HOLD := 12
const KO_SLOW := 48
const KO_SLOW_RATE := 3
const RESPAWN_FRAMES := 90
const PUSH_SPEED := 0.6
const REFILL_DELAY := 120
## Fermo immagine di una parata perfetta e di una guardia rotta.
const PERFECT_FREEZE := 9
const RAGE_ROAR := preload("res://assets/sounds/roar.wav")

## Disattivato dai test, che chiamano step() direttamente.
@export var auto_step := true

var phase := Phase.COUNTDOWN
var phase_frame := 0
var winner := -1
## Regole Classic, oppure null nella modalita' precedente.
var rules: ClassicRules
var round_number := 1
var rounds_won: Array[int] = [0, 0]
## Vincitore dell'ultimo round: -1 per un doppio KO.
var round_winner := -1
## Tick di fermo immagine rimasti.
var freeze := 0
## Tempo dei fondali: fermo in pausa e nel primo piano della Rage.
var stage_tick := 0
## Primo piano della Rage: tick trascorsi, -1 quando non c'e', e giocatori inquadrati.
var cut_tick := -1
var cut_sides: Array[int] = []
var fighters: Array[Fighter] = []
var projectiles: Array[Projectile] = []
var zones: Array[FieldZone] = []
## Se impostato prima di entrare nell'albero sostituisce i comandi dei giocatori (test, CPU).
var input_overrides: Array[FighterInput] = []

var _resolver := CombatResolver.new()
var _shake := 0.0
## Vero nei tick del risultato in cui l'immagine resta ferma.
var _slowed := false
var _volleys := 0
## Vita infinita: tick senza danni e danni all'ultimo controllo.
var _unhurt: Array[int] = [0, 0]
var _last_percent: Array[float] = [0.0, 0.0]
## Chi era sottoterra alla fine dell'ultimo movimento.
var _buried: Array[bool] = [false, false]
## Segno di (posizione del secondo - posizione del primo): i corpi non si attraversano.
var _order := 1.0
## Distanza tra i due alla fine del tick precedente.
var _last_distance := 0.0
var _debug: DebugOverlay
var _models_notice: CanvasLayer

@onready var arena: Arena = $World/Arena
@onready var particles: ParticleLayer = $World/Particles
@onready var _fighter_layer: Node2D = $World/Fighters
@onready var _projectile_layer: Node2D = $World/Projectiles
@onready var _effects_layer: Node2D = $World/Effects


func _ready() -> void:
	rules = GameSession.rules()
	for player in InputConfig.PLAYERS:
		_add_fighter(player)
	fighters[1].visual.set_alternate_palette(fighters[0].data == fighters[1].data)
	_resolver.hit_landed.connect(_on_hit_landed)
	_resolver.hit_guarded.connect(_on_hit_guarded)
	_resolver.intercepted.connect(func(at: Vector2, by: Fighter) -> void:
		particles.burst(at, 22, 190.0, by.data.theme_color)
		Sfx.play(&"special"))
	_resolver.projectiles_clashed.connect(func(at: Vector2) -> void:
		particles.burst(at, 18, 160.0, Color.WHITE)
		Sfx.play(&"hit"))
	if GameSession.test_models:
		set_test_models(true) # Resta attiva nella rivincita.


func _exit_tree() -> void:
	get_viewport().canvas_transform = Transform2D.IDENTITY


func _physics_process(_delta: float) -> void:
	if auto_step:
		step()


func _unhandled_input(event: InputEvent) -> void:
	if not (OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo):
		return
	var key := (event as InputEventKey).keycode
	if key == KEY_F2:
		set_test_models(not GameSession.test_models)
	elif key == KEY_F1:
		for effect: AttackFx in _effects_layer.get_children():
			effect.show_boxes = not effect.show_boxes
		if _debug:
			_debug.queue_free()
			_debug = null
		else:
			_debug = DebugOverlay.new()
			_debug.battle = self
			add_child(_debug)


## Mostra o toglie le pose statiche (art/base.png); fisica, mosse e pannelli non cambiano.
func set_test_models(enabled: bool) -> void:
	GameSession.test_models = enabled
	for fighter in fighters:
		fighter.visual.refresh()
	if _models_notice:
		_models_notice.queue_free()
		_models_notice = null
	if not enabled:
		return
	var missing: Array[String] = []
	for fighter in fighters:
		if not fighter.visual.has_model() and fighter.data.title() not in missing:
			missing.append(fighter.data.title())
	var text := "MODELLI DI PROVA (F2)"
	if not missing.is_empty():
		text += " - SENZA MODELLO: " + ", ".join(missing)
	_models_notice = CanvasLayer.new()
	var label := UiKit.label(text, 10, Color("ffd24a"))
	label.position = Vector2(4, 210)
	_models_notice.add_child(label)
	add_child(_models_notice)


## Avanza la partita di un frame.
func step() -> void:
	if rules:
		_step_classic()
		return
	stage_tick += 1
	phase_frame += 1
	if phase == Phase.COUNTDOWN:
		_step_countdown()
	_apply_ground_effects()
	for fighter in fighters:
		fighter.tick()
	_aim_burrows()
	_separate_fighters()
	_raise_dust()
	for projectile in projectiles:
		projectile.tick()
	# Anche micce e piste si fermano durante l'hitstop.
	if not fighters.any(func(fighter: Fighter) -> bool: return fighter.hitstop > 0):
		for zone in zones:
			zone.tick()
	if phase == Phase.FIGHTING:
		_resolver.resolve(fighters, projectiles, zones)
	_remove_expired_zones()
	_remove_expired_projectiles()
	_check_limits()
	particles.tick()
	_update_camera()


func _update_camera() -> void:
	_shake = maxf(_shake * 0.86 - 0.05, 0.0)
	# Trema solo l'inquadratura: spostare il nodo World muoverebbe anche i corpi fisici.
	var tremor := Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake)).round()
	if phase != Phase.ROUND_OVER:
		arena.follow(fighters)
	arena.shake(tremor)


func _add_fighter(player: int) -> void:
	var fighter := FIGHTER_SCENE.instantiate() as Fighter
	_fighter_layer.add_child(fighter)
	fighter.battle = self
	var fighter_input: FighterInput
	if player < input_overrides.size():
		fighter_input = input_overrides[player]
	elif GameSession.training and player == 1:
		fighter_input = BotInput.new(player)
	else:
		fighter_input = FighterInput.new(player)
	if fighter_input is BotInput:
		fighter_input.fighter = fighter
	fighter.setup(GameSession.creature_for(player), player, fighter_input)
	fighter.lives = GameSession.starting_lives
	fighter.controls_enabled = false
	fighter.ground_limits = Vector2(arena.ground.position.x, arena.ground.end.x)
	fighter.spawn(_spawn_point(player), 1 if player == 0 else -1)
	fighter.grab_thrown.connect(func(attack: AttackData, target: Fighter) -> void:
		_on_hit_landed(target.center(), attack, target))
	fighter.attack_started.connect(_on_attack_started.bind(fighter))
	fighter.projectile_requested.connect(_on_projectile_requested.bind(fighter))
	fighter.charges_changed.connect(func() -> void:
		if fighter.charges > 0 and fighter.runner.is_running() and fighter.runner.attack.grants_charge:
			particles.burst(fighter.center(), 24, 150.0, fighter.data.theme_color)
			Sfx.play(&"special"))
	fighter.jumped.connect(func() -> void:
		particles.burst(fighter.position, 6, 60.0, Color("c9b8d8"))
		Sfx.play(&"jump"))
	fighter.landed.connect(func() -> void:
		particles.burst(fighter.position, 5, 50.0, Color("c9b8d8"), 0.0, Vector2.UP, 1.4)
		Sfx.play(&"land"))
	fighters.append(fighter)
	var effect := AttackFx.new()
	effect.fighter = fighter
	_effects_layer.add_child(effect)


## Aggiunge un elemento sul terreno; oltre "limit" sparisce il piu' vecchio dello stesso proprietario.
func add_zone(kind: FieldZone.Kind, source: Fighter, x: float, width: float, duration: int, limit: int) -> FieldZone:
	var owned := zones_of(source, kind)
	if owned.size() >= limit:
		owned[0].expired = true
		owned[0].exploding = false
		_remove_expired_zones()
	var zone := FieldZone.new()
	zone.kind = kind
	zone.source = source
	zone.width = width
	zone.duration = duration
	zone.left = duration
	zone.position = Vector2(x, arena.ground.position.y)
	_projectile_layer.add_child(zone)
	zones.append(zone)
	return zone


func zones_of(source: Fighter, kind: FieldZone.Kind) -> Array[FieldZone]:
	return zones.filter(func(zone: FieldZone) -> bool:
		return zone.source == source and zone.kind == kind and not zone.expired)


func _remove_expired_zones() -> void:
	for zone: FieldZone in zones.duplicate():
		if zone.expired:
			if zone.exploding:
				particles.burst(zone.position, 26, 200.0, zone.attack.effect_color)
				_shake = maxf(_shake, 2.5)
				Sfx.play(&"heavy")
			zones.erase(zone)
			zone.queue_free()


func _apply_ground_effects() -> void:
	for fighter in fighters:
		fighter.accel_factor = 1.0
		fighter.decel_factor = 1.0
		fighter.run_factor = 1.0
		for zone in zones:
			if zone.kind != FieldZone.Kind.FOAM or not fighter.is_on_floor() or not zone.covers(fighter.position.x):
				continue
			if zone.source == fighter:
				fighter.run_factor = 1.12
			else:
				fighter.accel_factor = 0.75
				fighter.decel_factor = 0.45


func _step_countdown() -> void:
	if phase_frame < COUNTDOWN_FRAMES and (phase_frame == 1 if rules else phase_frame % 60 == 1):
		Sfx.play(&"count", 0.0)
	if phase_frame >= (ROUND_INTRO if rules else COUNTDOWN_FRAMES):
		Sfx.play(&"fight", 0.0)
		for fighter in fighters:
			fighter.controls_enabled = true
			fighter.input.clear_buffer()
		_set_phase(Phase.FIGHTING)


## Impedisce alle creature a terra di restare perfettamente sovrapposte.
func _separate_fighters() -> void:
	var a := fighters[0]
	var b := fighters[1]
	if a.is_burrowed() or b.is_burrowed() or a.grab_target or b.grab_target:
		return
	if not a.is_alive() or not b.is_alive() or not a.is_on_floor() or not b.is_on_floor():
		return
	var distance := b.position.x - a.position.x
	var minimum := (a.stats.hurtbox_size.x + b.stats.hurtbox_size.x) * 0.4
	if absf(distance) >= minimum:
		return
	var direction := signf(distance) if distance != 0.0 else 1.0
	a.position.x -= direction * PUSH_SPEED
	b.position.x += direction * PUSH_SPEED


func _on_attack_started(attack: AttackData, fighter: Fighter) -> void:
	if not attack.sound:
		Sfx.play_attack(attack, fighter.data.roar_pitch)


## Scia di chi scava e polvere sollevata dai colpi a terra.
func _raise_dust() -> void:
	for fighter in fighters:
		if fighter.state != Fighter.State.ATTACK or fighter.hitstop > 0 or not fighter.is_on_floor():
			continue
		var runner := fighter.runner
		var attack := runner.attack
		if runner.is_burrowed():
			particles.burst(fighter.position, 5, 110.0, attack.effect_color, 260.0, Vector2.UP, 0.9)
		var surfaced := attack.burrow_end > attack.burrow_start and runner.frame == attack.burrow_end
		if attack.dust > 0 and (runner.frame == attack.startup or surfaced):
			var at := fighter.position
			if not surfaced:
				at.x += attack.hitbox_offset.x * fighter.facing
			particles.burst(at, attack.dust, 170.0, attack.effect_color, 300.0, Vector2.UP, 1.2)
			_shake = maxf(_shake, attack.dust * 0.12)


func _on_projectile_requested(attack: AttackData, fighter: Fighter) -> void:
	var group := next_volley() if attack.projectile.single_hit else 0
	for i in attack.projectile.amount():
		var projectile := Projectile.new()
		_projectile_layer.add_child(projectile)
		projectile.launch(fighter, attack, i)
		projectile.volley = group
		projectiles.append(projectile)


## Numero comune a tutto cio' che conta come un colpo solo.
func next_volley() -> int:
	_volleys += 1
	return _volleys


func add_bolt(bolt: Bolt) -> void:
	_projectile_layer.add_child(bolt)
	projectiles.append(bolt)


## Toglie le scariche di un lottatore, a fine round.
func clear_bolts(source: Fighter) -> void:
	for projectile: Projectile in projectiles.duplicate():
		if projectile is Bolt and projectile.shooter == source:
			projectiles.erase(projectile)
			projectile.queue_free()


func _remove_expired_projectiles() -> void:
	for projectile in projectiles.duplicate():
		if projectile.expired or projectile.is_spent() or arena.is_out(projectile.position) \
				or arena.ground.has_point(projectile.position):
			projectile.shooter.ability.on_projectile_end(projectile)
			particles.burst(projectile.position, 8, 90.0, projectile.attack.effect_color)
			projectiles.erase(projectile)
			projectile.queue_free()


func _on_hit_landed(at: Vector2, attack: AttackData, target: Fighter, bonus := 0.0) -> void:
	if attack.stun_frames > 0 and target.state != Fighter.State.STUNNED:
		return # Immune: il ruggito non ha avuto effetto.
	var damage := attack.damage + bonus
	if rules and (damage > 0.0 or attack.stun_frames > 0):
		freeze = maxi(freeze, rules.hitstop_for(damage))
	if attack.impact_strip:
		var impact := ImpactFx.new()
		impact.strip = attack.impact_strip
		impact.columns = attack.impact_columns
		impact.position = at.round()
		_effects_layer.add_child(impact)
	particles.burst(at, 8 + int(damage * 1.5), 110.0 + damage * 9.0, attack.effect_color)
	_shake = maxf(_shake, damage * 0.28)
	if attack.hit_sound:
		Sfx.play_stream(attack.hit_sound, -10.0)
	# I colpi di una catena salgono di tono.
	Sfx.play_hit(damage, attack.effect, 1.0 + 0.06 * maxi(fighters[1 - target.player].chain_stage - 1, 0))


func _on_hit_guarded(at: Vector2, attack: AttackData, target: Fighter, bonus: float, perfect: bool, broken: bool) -> void:
	var damage := attack.damage + bonus
	freeze = maxi(freeze, PERFECT_FREEZE if perfect or broken else rules.hitstop_for(damage * 0.5))
	_shake = maxf(_shake, 4.0 if broken else damage * 0.12)
	if broken:
		particles.burst(target.center(), 34, 220.0, AttackFx.GUARD_LOW)
		Sfx.play_guard(&"guard_break")
	elif perfect:
		particles.burst(at, 26, 230.0, Color.WHITE)
		Sfx.play_guard(&"guard_perfect")
	else:
		particles.burst(at, 6 + int(damage * 0.5), 120.0, AttackFx.GUARD)
		Sfx.play_guard(&"guard")


func _check_limits() -> void:
	for fighter in fighters:
		if fighter.is_alive():
			if arena.is_out(fighter.center()):
				_eliminate(fighter)
		elif phase == Phase.FIGHTING and fighter.lives > 0 and fighter.state_frame >= RESPAWN_FRAMES:
			fighter.spawn(arena.respawn_points[fighter.player], 1 if fighter.player == 0 else -1, true)
	if phase == Phase.FIGHTING:
		_check_victory()


func _eliminate(fighter: Fighter) -> void:
	var inward := arena.inward_from(fighter.center())
	fighter.knock_out()
	# Spariscono le sue entita' e gli effetti che portava addosso.
	for zone in zones:
		if zone.source == fighter or zone.bearer == fighter:
			zone.expired = true
			zone.exploding = false
	for projectile in projectiles.duplicate():
		if projectile.shooter == fighter:
			projectiles.erase(projectile)
			projectile.queue_free()
	for other in fighters:
		if other != fighter:
			other.ability.on_opponent_ko()
	# L'animazione di eliminazione si vede sul bordo dello schermo, non oltre.
	var view := get_viewport().canvas_transform.affine_inverse()
	fighter.position = fighter.position.clamp(view * Vector2(24, 50), view * Vector2(456, 262))
	particles.blast(fighter.center() - inward * 24.0, inward, GameSession.PLAYER_COLORS[fighter.player])
	_shake = 7.0
	Sfx.play(&"ko")
	# A partita finita chi cade non perde altre vite: il risultato e' gia' deciso.
	if phase == Phase.FIGHTING:
		fighter.lives -= 1
		life_lost.emit(fighter.player, fighter.lives)


func _check_victory() -> void:
	var standing := fighters.filter(func(f: Fighter) -> bool: return f.lives > 0)
	if standing.size() > 1:
		return
	winner = -1 if standing.is_empty() else (standing[0] as Fighter).player
	for fighter in fighters:
		fighter.controls_enabled = false
		fighter.celebrating = fighter.player == winner
	_set_phase(Phase.FINISHED)
	finished.emit(winner)


func _set_phase(new_phase: Phase) -> void:
	phase = new_phase
	phase_frame = 0
	phase_changed.emit(phase)


# --- Classic -------------------------------------------------------------

## Un tick di Classic: fermo immagine, movimento, muri, corpi, contatti, fine del round.
func _step_classic() -> void:
	if in_cut():
		_step_cut()
		return
	stage_tick += 1
	phase_frame += 1
	if phase == Phase.COUNTDOWN:
		_step_countdown()
	elif phase == Phase.ROUND_OVER and phase_frame >= ROUND_RESULT:
		_start_round()
	if phase == Phase.ROUND_OVER or phase == Phase.FINISHED:
		_step_result()
	elif freeze > 0:
		freeze -= 1
		for fighter in fighters:
			fighter.tick_frozen(freeze)
	else:
		_simulate_classic()
	if not (_slowed and phase in [Phase.ROUND_OVER, Phase.FINISHED]):
		particles.tick()
	_update_camera()


## Il rallentatore riguarda solo cio' che si vede: la durata del risultato non cambia.
func _step_result() -> void:
	var age := result_age(phase_frame)
	_slowed = age == result_age(phase_frame - 1)
	for fighter in fighters:
		if phase_frame <= KO_HOLD:
			fighter.tick_ko_hold(KO_HOLD - phase_frame)
		elif not _slowed:
			fighter.tick_result(age)


## Tick di animazione mostrati dopo "tick" tick dal KO.
static func result_age(tick: int) -> int:
	if tick <= KO_HOLD:
		return 0
	@warning_ignore("integer_division")
	return mini(tick - KO_HOLD, KO_SLOW) / KO_SLOW_RATE + maxi(tick - KO_HOLD - KO_SLOW, 0)


func _simulate_classic() -> void:
	_apply_ground_effects()
	for fighter in fighters:
		fighter.tick()
		fighter.keep_inside()
	_aim_burrows()
	_surface_all()
	# Misurati insieme e poi applicati: nessuno dei due parte avvantaggiato.
	var steps := [fighters[0].lunge_step(fighters[1]), fighters[1].lunge_step(fighters[0])]
	for i in 2:
		fighters[i].position.x += steps[i]
	_separate_bodies()
	for fighter in fighters:
		_buried[fighter.player] = fighter.is_burrowed()
	_raise_dust()
	for projectile in projectiles:
		projectile.tick()
		if projectile.stops_at_arena() and _touches_arena(projectile.position):
			projectile.expired = true
	for zone in zones:
		zone.tick()
	if phase == Phase.FIGHTING:
		_resolver.resolve(fighters, projectiles, zones)
	_surface_all() # Chi viene colpito mentre scava torna subito in superficie.
	_remove_expired_zones()
	_stop_projectiles_at_walls()
	_remove_expired_projectiles()
	if phase == Phase.FIGHTING:
		if GameSession.training and GameSession.endless_life:
			_refill()
		_check_round()
	if phase == Phase.FIGHTING:
		_update_rage()


## Vita infinita dell'allenamento: l'ultimo PV non si perde, e dopo REFILL_DELAY senza danni torna piena.
func _refill() -> void:
	for fighter in fighters:
		var i := fighter.player
		fighter.percent = minf(fighter.percent, fighter.stats.max_hp - 1.0)
		_unhurt[i] = _unhurt[i] + 1 if fighter.percent <= _last_percent[i] else 0
		if _unhurt[i] >= REFILL_DELAY and fighter.poison_left <= 0:
			fighter.percent = 0.0
		_last_percent[i] = fighter.percent


func in_cut() -> bool:
	return cut_tick >= 0


## Chi entra in Rage nello stesso tick condivide la scena.
func _update_rage() -> void:
	cut_sides.clear()
	for fighter in fighters:
		if fighter.update_rage():
			cut_sides.append(fighter.player)
	if not cut_sides.is_empty():
		cut_tick = 0
		_show_cut(true)


## Tutta la simulazione e' ferma; dei comandi si seguono solo i tasti tenuti.
func _step_cut() -> void:
	cut_tick += 1
	for fighter in fighters:
		fighter.input.resync()
	if cut_tick == rules.roar_tick:
		Sfx.play_stream(RAGE_ROAR, -2.0, fighters[cut_sides[0]].data.roar_pitch)
	if cut_tick >= rules.cut_ticks:
		cut_tick = -1
		_show_cut(false)


## Nasconde chi e' in primo piano e ferma gli effetti dei colpi.
func _show_cut(active: bool) -> void:
	for player in cut_sides:
		fighters[player].visible = not active
	_effects_layer.visible = not active
	_effects_layer.process_mode = PROCESS_MODE_DISABLED if active else PROCESS_MODE_INHERIT


## Suolo o muri: una pietra che li tocca non colpisce piu'.
func _touches_arena(at: Vector2) -> bool:
	return at.y >= arena.ground.position.y or at.x < arena.ground.position.x or at.x > arena.ground.end.x


func _spawn_point(player: int) -> Vector2:
	if rules == null:
		return arena.spawn_points[player]
	var side := -0.5 if player == 0 else 0.5
	return Vector2(arena.ground.get_center().x + side * rules.starting_gap, arena.spawn_points[player].y)


## I corpi non si compenetrano e mantengono l'ordine; chi e' al muro resta fermo e si sposta l'altro.
## Si cambia lato saltando sopra la testa o passando sottoterra.
func _separate_bodies() -> void:
	var a := fighters[0]
	var b := fighters[1]
	if a.is_burrowed() or b.is_burrowed():
		_last_distance = absf(b.position.x - a.position.x)
		return
	var over := a.position.y - a.stats.hurtbox_size.y >= b.position.y \
		or b.position.y - b.stats.hurtbox_size.y >= a.position.y
	if not over:
		var left := a if _order > 0.0 else b
		var right := b if _order > 0.0 else a
		var left_half := left.stats.hurtbox_size.x * 0.5
		var right_half := right.stats.hurtbox_size.x * 0.5
		var gap := left_half + right_half
		# Oltre ai corpi si tengono lontani i musi. Dopo un affondo la distanza torna un po' per volta,
		# contando dal tick prima: camminare o correre addosso al rivale non la consuma.
		if a.is_on_floor() and b.is_on_floor() and a.is_alive() and b.is_alive() and not a.grab_target and not b.grab_target \
				and not a.is_striking() and not b.is_striking():
			gap = maxf(gap, minf(left.front_room() + right.front_room(), _last_distance + rules.front_ease))
		if right.position.x - left.position.x < gap:
			left.position.x = clampf((left.position.x + right.position.x - gap) * 0.5,
				arena.ground.position.x + left_half, arena.ground.end.x - right_half - gap)
			right.position.x = left.position.x + gap
	_last_distance = absf(b.position.x - a.position.x)
	if a.position.x != b.position.x:
		_order = signf(b.position.x - a.position.x)


func _aim_burrows() -> void:
	for fighter in fighters:
		fighter.aim_burrow(fighters[1 - fighter.player])
		fighter.ability.settle(fighters[1 - fighter.player])


func _surface_all() -> void:
	for fighter in fighters:
		if _buried[fighter.player] and not fighter.is_burrowed():
			_buried[fighter.player] = false
			_surface(fighter, fighters[1 - fighter.player])


## Riemersione: rivolti al rivale e, se i corpi si toccano, sul lato di uscita o su quello libero.
## Il rivale non si sposta.
func _surface(fighter: Fighter, rival: Fighter) -> void:
	var gap := fighter.front_room() + rival.front_room()
	var half := fighter.stats.hurtbox_size.x * 0.5
	var side := signf(fighter.position.x - rival.position.x)
	if side == 0.0:
		side = float(fighter.facing)
	var height := arena.ground.position.y - rival.position.y
	if not rival.is_burrowed() and height < fighter.stats.hurtbox_size.y \
			and absf(fighter.position.x - rival.position.x) < gap:
		var exit := rival.position.x + side * gap
		if exit < arena.ground.position.x + half or exit > arena.ground.end.x - half:
			side = -side
		fighter.position.x = rival.position.x + side * gap
		fighter.keep_inside()
	fighter.facing = fighter.runner.exit_direction if fighter.runner.exit_direction != 0 else -int(side)
	if rival.is_free():
		rival.facing = int(side)
	if fighters[0].position.x != fighters[1].position.x:
		_order = signf(fighters[1].position.x - fighters[0].position.x)


## Un lancio alle spalle porta il bersaglio dall'altra parte di chi lo tiene.
func swap_sides(holder: Fighter, target: Fighter) -> void:
	var gap := holder.front_room() + target.front_room()
	target.position.x = holder.position.x - holder.facing * gap
	target.keep_inside()
	_order = float(-holder.facing) if holder.player == 0 else float(holder.facing)


func _stop_projectiles_at_walls() -> void:
	for projectile in projectiles:
		var x := projectile.position.x
		if x < arena.ground.position.x or x > arena.ground.end.x:
			projectile.position.x = clampf(x, arena.ground.position.x, arena.ground.end.x)
			projectile.expired = true


## A fine tick, dopo tutti i danni: chi e' a zero perde il round, il doppio KO lo ripete.
func _check_round() -> void:
	var fallen := fighters.filter(func(fighter: Fighter) -> bool: return fighter.hit_points() <= 0.0)
	if fallen.is_empty():
		return
	round_winner = -1 if fallen.size() == 2 else 1 - (fallen[0] as Fighter).player
	if round_winner >= 0:
		rounds_won[round_winner] += 1
	for fighter in fighters:
		fighter.controls_enabled = false
		fighter.ability.on_round_over()
		if fighter in fallen:
			fighter.knock_out()
			fighter.visual.flash()
			particles.burst(fighter.center(), 40, 240.0, GameSession.PLAYER_COLORS[fighter.player])
		else:
			fighter.celebrating = true
	_shake = 7.0
	Sfx.play_ko()
	freeze = 0
	if round_winner >= 0 and rounds_won[round_winner] >= rules.wins:
		winner = round_winner
		_set_phase(Phase.FINISHED)
		finished.emit(winner)
	else:
		_set_phase(Phase.ROUND_OVER)


## Nuovo round: vita, risorse, ricariche e campo tornano come all'inizio.
func _start_round() -> void:
	if round_winner >= 0:
		round_number += 1
	for zone in zones:
		zone.queue_free()
	zones.clear()
	for projectile in projectiles:
		projectile.queue_free()
	projectiles.clear()
	freeze = 0
	_order = 1.0
	_buried = [false, false]
	for fighter in fighters:
		fighter.controls_enabled = false
		fighter.spawn(_spawn_point(fighter.player), 1 if fighter.player == 0 else -1)
	_set_phase(Phase.COUNTDOWN)
