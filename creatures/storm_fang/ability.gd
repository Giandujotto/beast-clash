extends DetailedAbility
## Fulgore. Speciale da fermo: una tacca al tick attivo; tenendo premuto riparte da solo. Alla terza
## resta elettrificato: corre di piu' e le speciali cambiano. Le zampate si concatenano, il passo
## all'indietro lascia una scia a cui si puo' tornare.

const SPARK := preload("res://assets/sounds/spark.wav")
## Tick di preparazione in meno durante la Rage.
const RAGE_HEAD_START := 5
const HALO := Color("00afffa0")
const CORE := Color("e1ffff")
const GLOW := Color("16e5ff55")
const MOTE := Color("acffff")
const RING := Color("86fdff")
const RING_TICKS := 12
const PAWS := 3
## La terza zampata fa 10 invece di 6.
const LAST_PAW_BONUS := 4.0

## Tick di elettrificazione rimasti; fermi durante la Rage.
var power := 0
## Lo speciale tenuto premuto continua a caricare.
var charging := false
## Scia: { "at": Vector2, "left": tick, "powered": bool }, vuota se non c'e'.
var mark := {}
## Zampata in corso, da 1 a 3; 0 fuori dalla serie.
var paw := 0

var _clock := 0
## La mossa in corso e' partita da elettrificato.
var _powered := false
var _recall := {}
var _paw_queued := false
var _orbs_due := false


func reset() -> void:
	_clock = 0
	_discharge()


func on_round_over() -> void:
	_discharge()
	fighter.set_charges(0)
	if fighter.battle:
		fighter.battle.clear_bolts(fighter)


func _discharge() -> void:
	power = 0
	charging = false
	mark = {}
	paw = 0
	_powered = false
	_recall = {}
	_paw_queued = false
	_orbs_due = false


func tick() -> void:
	_clock += 1
	if fighter.state != Fighter.State.ATTACK:
		paw = 0
		_paw_queued = false
	if power > 0 and fighter.rage_left <= 0:
		power -= 1
		if power == 0:
			fighter.set_charges(0)
	if not mark.is_empty():
		mark.left -= 1
		if mark.left <= 0:
			_release(mark)
			mark = {}
	if not fighter.input.is_held(&"special") or fighter.input.aim() != Vector2.ZERO:
		charging = false


func on_hurt() -> void:
	charging = false


func repeats_special() -> bool:
	return charging and power <= 0


func run_factor() -> float:
	return GameSession.CLASSIC_RULES.electric_speed if power > 0 else 1.0


func on_start(attack: AttackData) -> void:
	_powered = power > 0
	charging = attack.slot == &"special_neutral" and not _powered
	paw = (paw + 1 if _paw_queued else 1) if attack.slot == &"special_forward" else 0
	_paw_queued = false
	_recall = {}
	if attack.slot == &"special_backward" and not mark.is_empty():
		_recall = mark
		mark = {}
	if charging and fighter.rage_left > 0:
		fighter.runner.frame = RAGE_HEAD_START
	if paw == PAWS:
		fighter.runner.bonus_damage = LAST_PAW_BONUS


## Tornare alla scia non aspetta la ricarica.
func forces(attack: AttackData) -> bool:
	return attack != null and attack.slot == &"special_backward" and not mark.is_empty()


## Premendo di nuovo durante il colpo o il recupero parte la zampata successiva, a fine colpo.
func follow_up() -> AttackData:
	var attack := fighter.runner.attack
	if attack.slot != &"special_forward" or paw == 0 or paw >= PAWS:
		return null
	var now := fighter.runner.frame + 1
	if now >= attack.startup and fighter.input.just_pressed(&"special"):
		var aim := fighter.input.aim_at_press(&"special")
		if aim.y == 0.0 and (aim.x == 0.0 or int(aim.x) == fighter.facing):
			_paw_queued = true
			fighter.input.consume(&"special")
	return attack if _paw_queued and now >= attack.startup + attack.active else null


func follow_up_keys() -> Array:
	var ready := fighter.runner.attack.slot == &"special_forward" and paw > 0 and paw < PAWS and not _paw_queued
	return [&"special"] if ready else []


func follow_up_ready(_next: AttackData) -> bool:
	return true


func follow_up_step() -> float:
	return 0.0


func on_active(attack: AttackData) -> void:
	var rules := GameSession.CLASSIC_RULES
	var side := fighter.facing
	match attack.slot:
		&"special_neutral":
			if _powered:
				_orbs_due = true
			else:
				_gather(rules)
			return
		&"special_backward":
			if _recall.is_empty():
				mark = {"at": fighter.position - Vector2(0, 13), "left": rules.electric_mark, "powered": _powered}
			else:
				fighter.position.x = _recall.at.x
				fighter.runner.impulse_scale = 0.0
				_release(_recall)
		&"special_forward":
			if _powered:
				_pulse(Vector2((82 if paw == 1 else 54) * side, -13), 23.0, 3.0, rules.electric_echo)
		&"special_down":
			if _powered:
				var ground := fighter.battle.arena.ground.position.y
				for way: int in [-1, 1]:
					fighter.battle.add_bolt(Bolt.make(fighter, Bolt.Look.WAVE, Vector2(fighter.position.x + way * 37, ground - 9.0),
						Vector2(way * 3, 0), 40, 9.0, 5.0, fighter.battle.next_volley()))
		&"special_up":
			if _powered:
				fighter.battle.add_bolt(Bolt.make(fighter, Bolt.Look.BLADE, fighter.position + Vector2(26 * side, -22),
					Vector2(3 * side, -2), 33, 12.0, 5.0, fighter.battle.next_volley()))
	if _powered and fighter.chain_stage == 3:
		_pulse(Vector2(44 * side, -19), 21.0, 3.0, 7)
	if _powered and not is_normal(attack):
		Sfx.play_stream(SPARK)


func _gather(rules: ClassicRules) -> void:
	var amount := mini(fighter.charges + 1, rules.electric_charges)
	if amount == rules.electric_charges:
		power = rules.electric_ticks
		charging = false
	fighter.set_charges(amount)
	fighter.battle.particles.burst(fighter.center(), 24, 150.0, fighter.data.theme_color)


## Le sfere mirano al rivale dopo che si e' mosso in questo tick, poi non lo inseguono.
func settle(rival: Fighter) -> void:
	if not _orbs_due:
		return
	_orbs_due = false
	if not fighter.runner.is_running():
		return
	var from := fighter.position + Vector2(26 * fighter.facing, -26)
	var to := rival.position - Vector2(0, 19)
	var ticks := clampi(roundi(absf(to.x - from.x) / 4.0), 16, 60)
	var group := fighter.battle.next_volley()
	for i: int in [-1, 0, 1]:
		var orb := Bolt.make(fighter, Bolt.Look.ORB, from, (to - from) / ticks, ticks, 9.0, 10.0, group)
		orb.curve = i * 20.0
		fighter.battle.add_bolt(orb)


func _pulse(offset: Vector2, radius: float, damage: float, delay: int) -> void:
	var pulse := Bolt.make(fighter, Bolt.Look.PULSE, fighter.position + offset, Vector2.ZERO, 5, radius, damage, fighter.battle.next_volley())
	pulse.delay = delay
	fighter.battle.add_bolt(pulse)


## La scia lasciata da elettrificato esplode quando scade o quando ci si torna.
func _release(trail: Dictionary) -> void:
	if trail.powered:
		fighter.battle.add_bolt(Bolt.make(fighter, Bolt.Look.PULSE, trail.at, Vector2.ZERO, 5, 28.0, 5.0, fighter.battle.next_volley()))


func icons() -> Vector2i:
	return Vector2i(fighter.charges, GameSession.CLASSIC_RULES.electric_charges)


func icon_progress() -> float:
	var attack := fighter.runner.attack if fighter.state == Fighter.State.ATTACK else null
	if attack == null or attack.slot != &"special_neutral" or _powered or fighter.runner.frame >= attack.startup:
		return 0.0
	return float(shown_tick(fighter.runner.frame)) / attack.startup


func timer_ratio() -> float:
	return float(power) / GameSession.CLASSIC_RULES.electric_ticks


func summary() -> String:
	if power > 0:
		return "ELETTRIFICATO %.1f s" % (power / 60.0)
	return "CARICA %d/%d" % [fighter.charges, GameSession.CLASSIC_RULES.electric_charges]


## L'avvio accorciato mostra comunque tutte le pose della preparazione.
func shown_tick(tick_now: int) -> int:
	var attack := fighter.runner.attack
	if fighter.rage_left <= 0 or _powered or attack.slot != &"special_neutral" or tick_now >= attack.startup:
		return tick_now
	@warning_ignore("integer_division")
	return maxi(tick_now - RAGE_HEAD_START, 0) * attack.startup / (attack.startup - RAGE_HEAD_START)


func roars(_attack: AttackData) -> bool:
	return false


func draw(canvas: CanvasItem) -> void:
	super(canvas)
	if not mark.is_empty():
		_arc(canvas, mark.at.round(), 12, 0.0, TAU, Color("7cffff") if mark.powered else Color("ffd994"), 2, 0.65)
	if not fighter.is_alive() or fighter.celebrating:
		return
	var attack := fighter.runner.attack if fighter.state == Fighter.State.ATTACK else null
	var at := fighter.runner.frame - attack.startup if attack else 0
	var electric := power > 0 or attack != null and _powered
	canvas.draw_set_transform(fighter.position.round(), 0.0, Vector2(fighter.shown_side(), 1))
	if attack and attack.slot == &"special_neutral" and not _powered:
		_draw_gathering(canvas, at)
	if fighter.charges > 0 or electric:
		_draw_mane(canvas, 3 if electric else fighter.charges)
	if attack and _powered and not is_normal(attack) and at >= 0 and at < attack.active:
		_draw_discharge(canvas, attack.slot)
	canvas.draw_set_transform(Vector2.ZERO)


## Scintille che convergono sulla criniera, poi l'anello dell'accredito.
func _draw_gathering(canvas: CanvasItem, at: int) -> void:
	if at < 0:
		var radius := -at * 1.7 + 8.0
		for i in 13:
			var angle := _clock * 0.16 + i * 2.4
			_mote(canvas, Vector2(9 + radius * cos(angle), -37 + radius * 0.65 * sin(angle)), Color("28dcffa0"), Color("eeffff"))
		if at > -15:
			_bolt(canvas, Vector2(-23, -38), Vector2(30, -40), 1)
	elif at < RING_TICKS:
		_arc(canvas, Vector2(7, -32), 7 + at * 3, 0.0, TAU, RING, 2)


## Le prime tacche crepitano a tratti; da elettrificato gli archi sono continui e scendono sulla zampa.
func _draw_mane(canvas: CanvasItem, amount: int) -> void:
	for i in 4 + amount * 5:
		_mote(canvas, Vector2(6 + 38 * cos(i * 2.32 + _clock * 0.035), -36 + 17 * sin(i + _clock * 0.12)), GLOW, MOTE)
	@warning_ignore("integer_division")
	if amount == 3 or _clock / 3 % 5 < 2:
		_bolt(canvas, Vector2(-26, -39), Vector2(26, -43), 3)
	if amount == 3:
		_bolt(canvas, Vector2(25, -34), Vector2(33, -7), 4)


func _draw_discharge(canvas: CanvasItem, slot: StringName) -> void:
	match slot:
		&"special_down":
			for side: int in [-1, 1]:
				_bolt(canvas, Vector2(0, -3), Vector2(side * 41, -23), side)
				_bolt(canvas, Vector2(4 * side, -4), Vector2(side * 42, -5), 4 + side)
		&"special_backward":
			_bolt(canvas, Vector2(-56, -10), Vector2(49, -18), 8)
		_:
			_bolt(canvas, Vector2(4, -41), Vector2(51, -63 if slot == &"special_up" else -7), 9)


func _mote(canvas: CanvasItem, at: Vector2, glow: Color, core: Color) -> void:
	at = at.round()
	canvas.draw_rect(Rect2(at - Vector2.ONE, Vector2(4, 4)), glow)
	canvas.draw_rect(Rect2(at, Vector2(2, 2)), core)


## Fulmine spezzato che cambia forma ogni tre tick.
func _bolt(canvas: CanvasItem, from: Vector2, to: Vector2, variant: int) -> void:
	@warning_ignore("integer_division")
	var phase := _clock / 3
	var last := from
	for i in range(1, 7):
		var point := from.lerp(to, i / 6.0)
		if i < 6:
			point += Vector2(4 * sin(variant + phase + i * 6.92), 6 * cos(variant * 5 + phase * 9 + i * 2))
		canvas.draw_line(last, point, HALO, 3.0)
		canvas.draw_line(last, point, CORE, 1.0)
		last = point
