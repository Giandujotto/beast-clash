extends DetailedAbility
## Passo ombra. Schivando un colpo all'ultimo istante, o mettendo a segno il contrattacco, entra in Ombra:
## il primo colpo che arriva fa piu' danni. Lo Schianto di coda a vuoto resta incastrato nel terreno.
## La finestra del contrattacco e la risposta sono in AttackData.counter.

const SHADOW_TICKS := 90
const SHADOW_BONUS := 3.0
## Recupero in piu' con la coda incastrata, e tick di recupero dopo cui il disegno si ferma ad aspettarlo.
const STUCK_TICKS := 16
const STUCK_FROM := 12
const TRAIL_TICKS := 9
const STEEL := Color("f2ecff")
const VIOLET := Color("bd90ff")
const EYES := Color("ff3b30")
const SHADOW_TINT := Color(0.9, 0.78, 1.12)

## Tick di Ombra rimasti; fermi durante la Rage.
var shadow := 0

## La schivata in corso ha gia' dato l'Ombra.
var _rewarded := false
var _stuck := false
## Posizioni recenti degli occhi, dalla piu' vecchia.
var _eyes: Array[Vector2] = []


func reset() -> void:
	shadow = 0
	_rewarded = false
	_stuck = false
	_eyes.clear()


func on_round_over() -> void:
	reset()


func tick() -> void:
	if shadow > 0 and fighter.rage_left <= 0:
		shadow -= 1
		if shadow == 0:
			_load_shots(0.0)
	if fighter.state != Fighter.State.DODGE:
		_rewarded = false


## Il colpo c'era e la schivata lo ha evitato: vale una volta per schivata.
func settle(rival: Fighter) -> void:
	if fighter.is_evading() and not _rewarded and _in_danger(rival):
		_rewarded = true
		_enter()


func _in_danger(rival: Fighter) -> bool:
	var parts := fighter.hurtboxes()
	if rival.runner.is_active() and not rival.runner.attack.grab and rival.runner.can_hit(fighter) \
			and parts.any(func(box: Rect2) -> bool: return rival.runner.overlaps(rival.position, rival.facing, box)):
		return true
	return fighter.battle.projectiles.any(func(shot: Projectile) -> bool:
		return shot.shooter != fighter and not shot.expired and not (shot is Bolt and shot.delay > 0) and parts.any(shot.touches))


func _enter() -> void:
	shadow = SHADOW_TICKS
	_load_shots(SHADOW_BONUS)
	fighter.battle.particles.burst(fighter.center(), 14, 90.0, VIOLET)


## Gli aculei gia' in volo valgono come ogni altro colpo.
func _load_shots(bonus: float) -> void:
	for shot in fighter.battle.projectiles:
		if shot.shooter == fighter:
			shot.bonus_damage = bonus


func on_start(_attack: AttackData) -> void:
	_stuck = false


func on_active(_attack: AttackData) -> void:
	if shadow > 0:
		fighter.runner.bonus_damage += SHADOW_BONUS


func on_active_end(attack: AttackData) -> void:
	if attack.slot == &"special_down" and not fighter.runner.has_hit() and fighter.rage_left <= 0:
		_stuck = true
		fighter.runner.extra_recovery += STUCK_TICKS


func on_hit(attack: AttackData, _target: Fighter) -> void:
	if shadow > 0:
		shadow = 0
		_load_shots(0.0)
	if attack.slot == &"counter":
		_enter()


## Con la coda incastrata la posa che tira resta ferma per tutto il recupero in piu'.
func shown_tick(tick_now: int) -> int:
	if not _stuck:
		return tick_now
	var attack := fighter.runner.attack
	var hold := attack.startup + attack.active + STUCK_FROM - 1
	return tick_now if tick_now <= hold else maxi(hold, tick_now - STUCK_TICKS)


func status() -> String:
	return "OMBRA" if shadow > 0 else ""


func timer_ratio() -> float:
	return float(shadow) / SHADOW_TICKS


func tint() -> Color:
	return SHADOW_TINT if shadow > 0 and fighter.is_alive() else super()


func roars(_attack: AttackData) -> bool:
	return false


func draw(canvas: CanvasItem) -> void:
	_draw_eyes(canvas)
	super(canvas)


## Scia rossa degli occhi quando e' in Ombra o in Rage.
func _draw_eyes(canvas: CanvasItem) -> void:
	if shadow <= 0 and fighter.rage_left <= 0:
		_eyes.clear()
		return
	var at := fighter.hurtboxes()[2 if fighter.hurtboxes().size() > 2 else 0].get_center() + Vector2(3 * fighter.shown_side(), -2)
	if _eyes.is_empty() or not _eyes[-1].is_equal_approx(at):
		_eyes.append(at)
	elif _eyes.size() > 1:
		_eyes.pop_front()
	if _eyes.size() > TRAIL_TICKS:
		_eyes.pop_front()
	for i in range(1, _eyes.size()):
		if _eyes[i].distance_to(_eyes[i - 1]) < 40.0: # Oltre e' un cambio di posizione, non un movimento.
			canvas.draw_line(_eyes[i - 1].round(), _eyes[i].round(), Color(EYES, 0.75 * i / _eyes.size()), 2.0)


func _draw_move(canvas: CanvasItem, attack: AttackData, at: int) -> void:
	var active := at >= 0 and at < attack.active
	match attack.slot:
		&"special_backward":
			if active:
				_arc(canvas, Vector2(0, -20), 30, at * 0.4, at * 0.4 + 2.2, VIOLET, 2)
				_arc(canvas, Vector2(0, -20), 30, at * 0.4 + PI, at * 0.4 + PI + 2.2, STEEL, 1)
		&"special_down":
			if at >= 0 and at < 10:
				for i in 9:
					var side := (i - 4) * (1.5 + at * 0.9)
					canvas.draw_rect(Rect2((Vector2(47 + side, -absf(sin(i * 2.1)) * (4 + at * 2) - 1)).round(), Vector2(2 + i % 3, 2)), DUST)
			elif _stuck and at >= 0 and fighter.runner.frame % 8 < 4:
				canvas.draw_rect(Rect2(44, -4, 3, 2), DUST)
				canvas.draw_rect(Rect2(52, -6, 2, 2), DUST)
		&"special_forward":
			if at < 0 or active:
				_draw_dust(canvas, fighter.runner.frame)
			if active:
				_arc(canvas, Vector2(34, -18), 34, -0.9, 0.7, STEEL, 2)
		&"special_up":
			if active:
				_arc(canvas, Vector2(0, -34), 44, at * 0.7 - 2.6, at * 0.7, STEEL, 2)
		&"normal_backward", &"chain_3":
			if active:
				_arc(canvas, Vector2(8, -20), 62, -0.5 + at * 0.12, 0.35 + at * 0.12, VIOLET, 2, 0.6)
		&"normal_up":
			if active:
				_arc(canvas, Vector2(12, -34), 32, -2.7, -0.45, STEEL, 2)
		&"normal_down":
			if active:
				_draw_dust(canvas, fighter.runner.frame)
		&"normal_forward", &"counter":
			if active:
				_arc(canvas, Vector2(34, -20), 36, -1.0, 0.6, STEEL, 2)
		&"air_down":
			if active:
				_arc(canvas, Vector2(8, -14), 34, 0.1, 1.5, STEEL, 2)
		&"normal_neutral", &"chain_2":
			if active:
				_arc(canvas, Vector2(26, -21), 26, -0.9, 0.6, STEEL, 1)
