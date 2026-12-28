extends FighterAbility
## Fornace solare: tre finestre accese permettono la detonazione.

const DECAY := 240
const RADIUS := 74.0

var _idle := 0


func reset() -> void:
	_idle = 0


func tick() -> void:
	var runner := fighter.runner
	var preparing := runner.is_running() and runner.attack.slot == &"special_down" \
		and runner.frame < runner.attack.startup
	if fighter.charges == 0 or preparing:
		return
	_idle += 1
	if _idle >= DECAY:
		_idle = 0
		fighter.set_charges(fighter.charges - 1)


func can_use(attack: AttackData) -> bool:
	return attack.slot != &"special_down" or fighter.charges >= fighter.stats.max_charges


func on_active(attack: AttackData) -> void:
	if attack.grants_charge:
		_idle = 0
	elif attack.slot == &"special_down":
		fighter.set_charges(0)


func on_hit(attack: AttackData, _target: Fighter) -> void:
	if is_normal(attack):
		_light()


func on_rage() -> void:
	_light()


func timer_ratio() -> float:
	return 1.0 - float(_idle) / DECAY if fighter.charges > 0 else 0.0


func draw(canvas: CanvasItem) -> void:
	var runner := fighter.runner
	if not runner.is_running() or runner.attack.slot != &"special_down" or runner.frame >= runner.attack.startup:
		return
	var filled := RADIUS * runner.frame / runner.attack.startup
	canvas.draw_circle(fighter.center(), filled, Color(1.0, 0.67, 0.3, 0.25))
	draw_ring(canvas, fighter.center(), RADIUS, fighter.data.theme_color, 44)


func _light() -> void:
	_idle = 0
	fighter.set_charges(mini(fighter.charges + 1, fighter.stats.max_charges))
