extends DetailedAbility
## Accumulo: due tacche, gestite da grants_charge e uses_charge. Qui preparazione in Rage, suono e archi elettrici.

const SPARK := preload("res://bc_beta/spark.wav")
## Tick di preparazione in meno durante la Rage.
const RAGE_HEAD_START := 5
const HALO := Color("00afffa0")
const CORE := Color("e1ffff")
const GLOW := Color("16e5ff55")
const MOTE := Color("acffff")
const RING := Color("86fdff")
const RING_TICKS := 12

var _clock := 0


func reset() -> void:
	_clock = 0


func tick() -> void:
	_clock += 1


func on_start(attack: AttackData) -> void:
	if fighter.rage_left > 0 and attack.grants_charge:
		fighter.runner.frame = RAGE_HEAD_START


func on_active(attack: AttackData) -> void:
	if _powered(attack):
		Sfx.play_stream(SPARK)


func on_round_over() -> void:
	fighter.set_charges(0)


## L'avvio accorciato mostra comunque tutte le pose della preparazione.
func shown_tick(tick_now: int) -> int:
	var attack := fighter.runner.attack
	if fighter.rage_left <= 0 or not attack.grants_charge or tick_now >= attack.startup:
		return tick_now
	@warning_ignore("integer_division")
	return maxi(tick_now - RAGE_HEAD_START, 0) * attack.startup / (attack.startup - RAGE_HEAD_START)


func roars(_attack: AttackData) -> bool:
	return false


func _powered(attack: AttackData) -> bool:
	return attack.uses_charge and fighter.runner.bonus_damage > 0.0


func draw(canvas: CanvasItem) -> void:
	super(canvas)
	if not fighter.is_alive() or fighter.celebrating:
		return
	var attack := fighter.runner.attack if fighter.state == Fighter.State.ATTACK else null
	var at := fighter.runner.frame - attack.startup if attack else 0
	var powered := attack != null and _powered(attack)
	canvas.draw_set_transform(fighter.position.round(), 0.0, Vector2(fighter.facing, 1))
	if attack and attack.grants_charge:
		_draw_gathering(canvas, at)
	if fighter.charges > 0 or powered:
		_draw_mane(canvas, 2 if powered else fighter.charges)
	if powered and at >= 0 and at < attack.active:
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


## Una tacca crepita a tratti; con due gli archi sono continui e scendono sulla zampa.
func _draw_mane(canvas: CanvasItem, amount: int) -> void:
	for i in 4 + amount * 5:
		_mote(canvas, Vector2(6 + 38 * cos(i * 2.32 + _clock * 0.035), -36 + 17 * sin(i + _clock * 0.12)), GLOW, MOTE)
	@warning_ignore("integer_division")
	if amount == 2 or _clock / 3 % 5 < 2:
		_bolt(canvas, Vector2(-26, -39), Vector2(26, -43), 3)
	if amount == 2:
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
