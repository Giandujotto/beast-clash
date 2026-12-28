extends FighterAbility
## Presa magnetica: aggancio e lancio sono nel motore (AttackData.grab).


func on_start(attack: AttackData) -> void:
	if attack.grab and fighter.rage_left > 0:
		fighter.runner.reach_bonus = 6.0


func draw(canvas: CanvasItem) -> void:
	if fighter.grab_target:
		draw_ring(canvas, fighter.grab_target.center(), 10.0 + fighter.grab_timer, fighter.data.theme_color, 12, 3.0)
