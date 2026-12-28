extends FighterAbility
## Eclisse: i normali a segno mettono sigilli; con tre si trasforma.

const MAX_SEALS := 3
const SEAL_TIME := 240
const FORM_TIME := 210

var seals := 0
var form_left := 0
var _seal_left := 0


func reset() -> void:
	seals = 0
	form_left = 0
	_seal_left = 0


func tick() -> void:
	form_left = maxi(form_left - 1, 0)
	if seals > 0:
		_seal_left -= 1
		if _seal_left <= 0:
			seals = 0


func can_use(attack: AttackData) -> bool:
	return attack.slot != &"special_down" or seals >= MAX_SEALS


func on_active(attack: AttackData) -> void:
	if attack.slot == &"special_down":
		seals = 0
		form_left = FORM_TIME
	elif is_normal(attack) and form_left > 0:
		fighter.runner.bonus_damage += 2.0


func on_hit(attack: AttackData, _target: Fighter) -> void:
	if is_normal(attack) and form_left == 0:
		seals = mini(seals + (2 if fighter.rage_left > 0 else 1), MAX_SEALS)
		_seal_left = SEAL_TIME


func on_opponent_ko() -> void:
	seals = 0


func icons() -> Vector2i:
	return Vector2i(seals, MAX_SEALS)


func timer_ratio() -> float:
	return float(form_left) / FORM_TIME if form_left > 0 else float(_seal_left) / SEAL_TIME if seals > 0 else 0.0


func draw(canvas: CanvasItem) -> void:
	if form_left > 0:
		draw_ring(canvas, fighter.center(), 30.0, fighter.data.theme_color, 18)
	for other in fighter.battle.fighters:
		if other != fighter and other.is_alive():
			for i in seals:
				var at := other.position + Vector2(i * 9 - 13, -other.stats.hurtbox_size.y - 14)
				canvas.draw_rect(Rect2(at.round(), Vector2(6, 6)), fighter.data.theme_color)
				canvas.draw_rect(Rect2((at + Vector2(3, 0)).round(), Vector2(3, 4)), Color("2a1640"))
