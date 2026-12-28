extends DetailedAbility
## Planata e veleno. La planata la gestisce il motore con glide_frames; gli artigli avvelenano.

## Durata del veleno per mossa, in tick.
const VENOM := {&"normal_forward": 180, &"special_forward": 300}


func on_rage() -> void:
	if fighter.rules:
		fighter.glide_reserve = 15
	else:
		fighter.glide_left += 15


func on_hit(attack: AttackData, target: Fighter) -> void:
	if VENOM.has(attack.slot):
		target.poison(VENOM[attack.slot])


func timer_ratio() -> float:
	return clampf(float(fighter.glide_left + fighter.glide_reserve) / fighter.stats.glide_frames, 0.0, 1.0)


func _draw_move(canvas: CanvasItem, attack: AttackData, at: int) -> void:
	super(canvas, attack, at)
	if at < 0 or at >= attack.active or attack.slot not in [&"special_down", &"special_backward"]:
		return
	for i in 7:
		var height := -9.0 + 8 * i if attack.slot == &"special_down" else -28.0 + sin(at + i) * 4.0
		AttackFx.paint_flame(canvas, Vector2(30 + i * 4, height), 6 + i, 1, fighter.runner.frame)
