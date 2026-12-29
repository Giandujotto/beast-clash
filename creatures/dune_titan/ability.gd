extends DetailedAbility
## Scavo: con la Rabbia le riemersioni fanno 2 punti in piu'. La Cornata caricata avanza di piu'.

const CHARGED_ADVANCE := 60.0
const SAND_SLOTS := [&"special_forward", &"special_down", &"normal_down", &"special_backward"]
const SAND_TICKS := 11
const SAND := [Color("db9057"), Color("ffcf81"), Color("96564b")]


func on_active(attack: AttackData) -> void:
	if fighter.rage_left > 0 and attack.burrow_end > attack.burrow_start:
		fighter.runner.bonus_damage += 2.0


func on_charge(attack: AttackData, ratio: float) -> void:
	var base := attack.impulse.x * attack.active / Engine.physics_ticks_per_second
	fighter.runner.impulse_scale = lerpf(base, CHARGED_ADVANCE, ratio) / base


func spins(attack: AttackData) -> bool:
	return super(attack) or attack.slot == &"special_backward"


func _draw_move(canvas: CanvasItem, attack: AttackData, at: int) -> void:
	super(canvas, attack, at)
	var buried := fighter.is_burrowed()
	if not buried and not (attack.slot in SAND_SLOTS and at >= 0 and at < SAND_TICKS):
		return
	var time := fighter.runner.frame
	for i in 33:
		var spread := (time * 2 + 9 * i) % 23 * (1.2 if buried else 2.0)
		var height := (i * 13 + time) % 11 * (1.0 if buried else 2.6)
		canvas.draw_rect(Rect2(roundf(spread if i % 2 else -spread), roundf(-2.0 - height), 4 + i % 7, 3 + i % 6), SAND[i % 3])
