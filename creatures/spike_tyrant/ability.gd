extends FighterAbility
## Ricrescita: spine che proteggono e che le speciali spendono.

const REGROWTH := 180

var _growth := 0


func reset() -> void:
	_growth = 0
	fighter.set_charges(1)


func tick() -> void:
	if fighter.charges >= fighter.stats.max_charges:
		_growth = 0
		return
	_growth += 2 if fighter.rage_left > 0 else 1
	if _growth >= REGROWTH:
		_growth = 0
		fighter.set_charges(fighter.charges + 1)


func incoming_factor() -> float:
	return 1.0 - 0.03 * fighter.charges


func can_use(attack: AttackData) -> bool:
	return attack.slot != &"special_neutral" or fighter.charges > 0


func on_active(attack: AttackData) -> void:
	match attack.slot:
		&"special_neutral":
			fighter.set_charges(fighter.charges - 1)
		&"special_forward":
			if fighter.charges > 0:
				fighter.runner.bonus_damage += 2.0
				fighter.set_charges(fighter.charges - 1)
		&"special_down":
			fighter.runner.bonus_damage += 2.0 * fighter.charges
			fighter.set_charges(0)


func timer_ratio() -> float:
	return float(_growth) / REGROWTH
