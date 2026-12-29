extends DetailedAbility
## Tempra: calore 0-2 che potenzia le speciali offensive e si disperde col tempo. Il livello sceglie anche
## il colore della lama e della scia, che stanno gia' nei disegni del set.

const COOLING := 300
const BONUS := [0.0, 1.0, 3.0]
const FLAME := preload("res://assets/sounds/flame.wav")

var _idle := 0
## Livello con cui e' partito il colpo in corso: la lama lo conserva fino alla fine dei tick attivi.
var _struck := -1


func reset() -> void:
	_idle = 0
	_struck = -1


func tick() -> void:
	if fighter.charges == 0 or fighter.rage_left > 0:
		return
	_idle += 1
	if _idle >= COOLING:
		_idle = 0
		fighter.set_charges(fighter.charges - 1)


func on_start(_attack: AttackData) -> void:
	_struck = -1


func on_active(attack: AttackData) -> void:
	if attack.grants_charge:
		_idle = 0
	elif not is_normal(attack):
		_struck = fighter.charges
		fighter.runner.bonus_damage += BONUS[_struck]
		if _struck > 0:
			Sfx.play_stream(FLAME)
		if _struck == 2:
			_idle = 0
			fighter.set_charges(1)


func on_active_end(_attack: AttackData) -> void:
	_struck = -1


func art_level() -> int:
	return _struck if _struck >= 0 and fighter.state == Fighter.State.ATTACK else mini(fighter.charges, 2)


func timer_ratio() -> float:
	return 1.0 - float(_idle) / COOLING if fighter.charges > 0 else 0.0


## Le scie sono nel set: qui resta solo la linea di caduta della ghigliottina.
func draw(canvas: CanvasItem) -> void:
	var runner := fighter.runner
	if runner.is_running() and runner.attack.slot == &"special_down" and runner.frame < runner.attack.startup:
		var x := fighter.position.x + 38.0 * fighter.facing
		for i in 8:
			canvas.draw_rect(Rect2(roundf(x) - 1, fighter.position.y - 58 + i * 7, 2, 4), Color(1.0, 0.8, 0.5, 0.8))
