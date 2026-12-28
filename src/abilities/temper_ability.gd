extends FighterAbility
## Tempra: calore 0-2 che potenzia le speciali e si disperde col tempo.

const COOLING := 300
const BONUS := [0.0, 1.0, 3.0]

var _idle := 0


func reset() -> void:
	_idle = 0


func tick() -> void:
	if fighter.charges == 0 or fighter.rage_left > 0:
		return
	_idle += 1
	if _idle >= COOLING:
		_idle = 0
		fighter.set_charges(fighter.charges - 1)


func on_active(attack: AttackData) -> void:
	if attack.grants_charge:
		_idle = 0
	elif not is_normal(attack):
		fighter.runner.bonus_damage += BONUS[fighter.charges]
		if fighter.charges == 2:
			_idle = 0
			fighter.set_charges(1)


func timer_ratio() -> float:
	return 1.0 - float(_idle) / COOLING if fighter.charges > 0 else 0.0


func draw(canvas: CanvasItem) -> void:
	var runner := fighter.runner
	if runner.is_running() and runner.attack.slot == &"special_down" and runner.frame < runner.attack.startup:
		var x := fighter.position.x + 38.0 * fighter.facing
		for i in 8:
			canvas.draw_rect(Rect2(roundf(x) - 1, fighter.position.y - 58 + i * 7, 2, 4), Color(1.0, 0.8, 0.5, 0.8))
