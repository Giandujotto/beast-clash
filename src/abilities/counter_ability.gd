extends FighterAbility
## Passo ombra: la finestra e il contrattacco sono in AttackData.counter.


func on_active(attack: AttackData) -> void:
	if attack.slot == &"counter" and fighter.rage_left > 0:
		fighter.runner.bonus_damage += 2.0


func draw(canvas: CanvasItem) -> void:
	var runner := fighter.runner
	if runner.is_active() and runner.attack.counter:
		draw_ring(canvas, fighter.center(), 24.0, fighter.data.theme_color, 14, 3.0)
