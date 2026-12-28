extends DetailedAbility
## Frenesia: da 70 PV in giu' corre di piu' e carica piu' forte, ma una carica a
## vuoto si paga. La carica a segno puo' proseguire nella rotazione.

var _spin_queued := false


func reset() -> void:
	_spin_queued = false


func is_frenzied() -> bool:
	return fighter.hit_points() <= GameSession.CLASSIC_RULES.frenzy_hp


func run_factor() -> float:
	return 1.12 if is_frenzied() else 1.0


func on_start(_attack: AttackData) -> void:
	_spin_queued = false


func on_active(attack: AttackData) -> void:
	if attack.slot == &"special_forward" and is_frenzied():
		fighter.runner.bonus_damage += 2.0
	elif attack.slot == &"special_down" and fighter.rage_left > 0:
		fighter.runner.reach_bonus = 6.0


func on_hit(attack: AttackData, _target: Fighter) -> void:
	# Lo scatto si ferma sul primo impatto, il recupero resta.
	if attack.slot == &"special_forward" and fighter.runner.attack == attack:
		fighter.runner.impulse_scale = 0.0


func on_active_end(attack: AttackData) -> void:
	if attack.slot == &"special_forward" and is_frenzied() and not fighter.runner.has_hit():
		fighter.runner.extra_recovery = 6


func follow_up() -> AttackData:
	if fighter.runner.attack.slot != &"special_forward" or not fighter.in_contact_window():
		return null
	if fighter.input.just_pressed(&"special") and fighter.input.aim_at_press(&"special").y > 0.0:
		_spin_queued = true
	return fighter.data.special_down if _spin_queued else null


func follow_up_keys() -> Array:
	var ready := fighter.runner.attack.slot == &"special_forward" and fighter.in_contact_window() and not _spin_queued
	return [&"down", &"special"] if ready else []


func status() -> String:
	return "FURIA" if is_frenzied() else ""


func tint() -> Color:
	return RAGE_TINT if is_frenzied() and fighter.is_alive() else super()


func spins(attack: AttackData) -> bool:
	return super(attack) or attack.slot == &"special_down"


func _draw_move(canvas: CanvasItem, attack: AttackData, at: int) -> void:
	super(canvas, attack, at)
	if attack.slot == &"special_backward" and at >= -7 and at <= 4:
		for i in 9:
			canvas.draw_rect(Rect2(22 + (i * 13 + at * 2) % 30, -3 - (at + 8) * (i % 4), 3, 3), Color("e7aa68"))
