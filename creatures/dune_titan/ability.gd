extends DetailedAbility
## Diablos A2. Lo scavo conserva il cooldown della risorsa originale.

const CHARGED_ADVANCE := 90.0
## Pixel percorsi uscendo in carica dallo scavo.
const EXIT_ADVANCE := 84.0
const SAND_SLOTS := [&"special_neutral", &"special_forward", &"special_down", &"normal_down", &"special_backward"]
const SAND_TICKS := 11
const SAND := [Color("db9057"), Color("ffcf81"), Color("96564b")]


var _extra := 0
var _extended := false


func on_start(attack: AttackData) -> void:
	if attack == fighter.data.special_down:
		_extended = fighter.rage_left > 0
		_extra = 60 if _extended else 0


func tick() -> void:
	if not fighter.is_burrowed():
		return
	var run := fighter.runner
	if not _extended and fighter.rage_left > 0:
		_extended = true
		_extra = 60
	if fighter.controls_enabled and fighter.input.just_pressed(&"special"):
		run.exit_direction = fighter.input.horizontal()
		fighter.input.consume(&"special")
		fighter.input.consume(&"up")
		run.frame = run.attack.startup - 1
		if run.exit_direction != 0:
			fighter.facing = run.exit_direction
			run.exit_advance = EXIT_ADVANCE
			run.exit_hit = run.attack.duplicate() as AttackData
			run.exit_hit.launch_angle = 30.0
			run.exit_hit.hitbox_offset = Vector2(36, -22)
			run.exit_hit.hitbox_size = Vector2(72, 44)
	elif run.frame == run.attack.startup - 1 and _extra > 0:
		_extra -= 1
		run.frame -= 1


func timer_ratio() -> float:
	if not fighter.is_burrowed():
		return 0.0
	return (fighter.runner.attack.startup - fighter.runner.frame + _extra) / (150.0 if _extended else 90.0)


func status() -> String:
	return "SCAVO" if fighter.is_burrowed() else ""


func on_active(attack: AttackData) -> void:
	var d := fighter.data
	if fighter.rage_left > 0 and attack in [d.normal_neutral, d.normal_forward, d.normal_up, d.normal_down,
			d.special_neutral, d.special_forward, d.special_up, d.special_down, d.air_down, d.chain_3]:
		fighter.runner.bonus_damage += 2.0


func roars(_attack: AttackData) -> bool:
	return false


func on_charge(attack: AttackData, ratio: float) -> void:
	var base := attack.impulse.x * attack.active / Engine.physics_ticks_per_second
	fighter.runner.impulse_scale = lerpf(base, CHARGED_ADVANCE, ratio) / base


func spins(attack: AttackData) -> bool:
	return attack.slot == &"special_backward"


func _draw_move(canvas: CanvasItem, attack: AttackData, at: int) -> void:
	# La spallata non e' una falciata d'ala: mostra una breve scia d'urto
	# orizzontale all'altezza del petto, invece dell'arco basso generico.
	if attack.slot == &"normal_down":
		if at >= 0 and at < attack.active:
			for i in 3:
				canvas.draw_rect(Rect2(24 + at * 4 - i * 4, -30 + i * 7, 9 + at * 2 - i * 2, 1), PALE if i == 1 else GOLD)
	else:
		super(canvas, attack, at)
	var buried := fighter.is_burrowed()
	if not buried and not (attack.slot in SAND_SLOTS and at >= 0 and at < SAND_TICKS):
		return
	var time := fighter.runner.frame
	for i in 33:
		var spread := (time * 2 + 9 * i) % 23 * (1.2 if buried else 2.0)
		var height := (i * 13 + time) % 11 * (1.0 if buried else 2.6)
		canvas.draw_rect(Rect2(roundf(spread if i % 2 else -spread), roundf(-2.0 - height), 4 + i % 7, 3 + i % 6), SAND[i % 3])
