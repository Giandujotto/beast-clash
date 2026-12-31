extends DetailedAbility
## Rathalos B2. Volo, attacchi, veleno e Rage per singolo combattente.

const DIVE_FX := preload("res://creatures/ember_wing/art/picchiata_fx.png")
const DIVE_LOW := [Rect2(41, -12, 9, 10), Rect2(47, -9, 12, 9), Rect2(56, -7, 13, 7)]
const DIVE_HIGH := [Rect2(34, -13, 9, 12), Rect2(37, -3, 11, 13), Rect2(40, 9, 13, 12), Rect2(43, 20, 16, 12), Rect2(46, 31, 18, 12), Rect2(50, 41, 19, 11)]
const VENOM := {&"normal_down": 180, &"normal_backward": 180}


# Spostamento verticale in pixel per tick. La picchiata si prolunga da alta quota.
const SLAM_DY := [0.0, 0.0, -8.0, -10.0, -7.0, -4.0, 0.0, 6.0, 10.0, 14.0]
var _slam_pending := false
var _slam_diving := false
var _slam_air_start := false


## All'apice del secondo salto il volo si attiva senza tenere premuto Su.
const HOVER_TICKS := 180
var _first_jump := false
var _awaiting_apex := false
var _hover_left := 0
var _rage_flight_ready := false


func _stop_hover() -> void:
	_awaiting_apex = false
	_hover_left = 0


func _after_jump() -> void:
	_stop_hover()
	_awaiting_apex = _first_jump and fighter.jumps_left == 0
	_first_jump = fighter.jumps_left > 0


func on_hurt() -> void:
	_first_jump = false
	_stop_hover()


func on_round_over() -> void:
	_stop_hover()


func _grant_extension() -> void:
	if _rage_flight_ready and fighter.rage_left > 0 and _hover_left > 0:
		_hover_left += HOVER_TICKS
		_rage_flight_ready = false


func on_rage() -> void:
	_rage_flight_ready = true
	_grant_extension()


func hold_altitude() -> bool:
	if fighter.is_on_floor() and fighter.state != Fighter.State.AIR:
		_first_jump = false
	if fighter.is_on_floor() or fighter.jumps_left > 0 or fighter.state not in [Fighter.State.AIR, Fighter.State.ATTACK]:
		_stop_hover()
		return false
	if _awaiting_apex:
		if fighter.velocity.y + fighter.stats.gravity / Engine.physics_ticks_per_second < 0.0:
			return false
		_awaiting_apex = false
		_hover_left = HOVER_TICKS
		_grant_extension()
	if _hover_left <= 0:
		return false
	_hover_left -= 1
	return true


func status() -> String:
	if _hover_left > 0:
		return "VOLO %.1f" % (ceilf(_hover_left / 6.0) / 10.0)
	return ""


func reset() -> void:
	_first_jump = false
	_stop_hover()
	_rage_flight_ready = false
	if not fighter.jumped.is_connected(_after_jump):
		fighter.jumped.connect(_after_jump)
	_slam_pending = false
	_slam_diving = false
	_slam_air_start = false


func on_start(attack: AttackData) -> void:
	if attack in [fighter.data.normal_up, fighter.data.special_up, fighter.data.special_down, fighter.data.air_down]:
		_stop_hover()
	_slam_pending = attack == fighter.data.normal_up
	_slam_diving = false
	_slam_air_start = _slam_pending and not fighter.is_on_floor()
	if _slam_pending:
		fighter.velocity = Vector2.ZERO
		if _slam_air_start:
			fighter.velocity.y = -fighter.stats.gravity / Engine.physics_ticks_per_second
	elif attack == fighter.data.air_down:
		fighter.velocity = Vector2(0, -fighter.stats.gravity / Engine.physics_ticks_per_second)
	elif attack == fighter.data.normal_forward and fighter.is_on_floor():
		fighter.velocity.x = attack.impulse.x * fighter.facing


func on_active(attack: AttackData) -> void:
	if fighter.rage_left > 0 and attack in [fighter.data.special_neutral, fighter.data.special_up, fighter.data.special_down, fighter.data.special_back]:
		fighter.runner.bonus_damage += 2.0


func tick() -> void:
	if fighter.state == Fighter.State.ATTACK and fighter.runner.attack == fighter.data.air_down:
		var dive_frame := fighter.runner.frame + 1
		if dive_frame < fighter.runner.attack.startup:
			fighter.velocity = Vector2(0, -fighter.stats.gravity / Engine.physics_ticks_per_second)
		elif dive_frame == fighter.runner.attack.startup + fighter.runner.attack.active:
			fighter.velocity.y = minf(fighter.velocity.y, fighter.stats.max_fall_speed)
	if fighter.state == Fighter.State.ATTACK and fighter.runner.attack == fighter.data.special_up:
		var step := fighter.runner.frame + 1 - fighter.runner.attack.startup
		# La seconda zona segue il getto fino al suolo, relativa ai piedi.
		if step >= 0 and step < 9:
			var depth := roundi((step + 1) * (285.0 / 60.0 - (step + 2) * 320.0 / 3600.0))
			var width := 28 + roundi(step * 1.75)
			fighter.runner.chain_area = Rect2(21 - width / 2.0, 3, width, depth - 3)
		else:
			fighter.runner.chain_area = Rect2()
	if not _slam_pending:
		return
	if fighter.state != Fighter.State.ATTACK or fighter.runner.attack != fighter.data.normal_up:
		_slam_pending = false
		return
	var next_tick := mini(fighter.runner.frame + 1, 9)
	fighter.velocity.x = 0.0
	if next_tick == 1 and not _slam_air_start:
		return
	var hz := float(Engine.physics_ticks_per_second)
	fighter.velocity.y = float(SLAM_DY[next_tick]) * hz - fighter.stats.gravity / hz
	_slam_diving = next_tick >= 7
	# Fighter avanza il contatore dopo tick(). Tieni la posa di discesa
	# fino al contatto reale, anche se la mossa inizia in quota.
	if next_tick == 9:
		fighter.runner.frame = 7


func settle(_rival: Fighter) -> void:
	if fighter.state == Fighter.State.ATTACK and fighter.runner.attack == fighter.data.special_down:
		fighter.runner.extra_areas.clear()
		if fighter.runner.is_active():
			var zones := DIVE_LOW if fighter.is_on_floor() else DIVE_HIGH
			for zone: Rect2 in zones:
				var box := zone
				if fighter.facing < 0:
					box.position.x = -zone.end.x
				box.position += fighter.position
				fighter.runner.extra_areas.append(box)
		return
	if not _slam_pending or not _slam_diving or not fighter.is_on_floor():
		return
	if fighter.state != Fighter.State.ATTACK or fighter.runner.attack != fighter.data.normal_up:
		return
	# Classic ha già saltato alla ripresa al contatto col suolo. Riapri
	# la fase attiva una sola volta prima della risoluzione dei colpi.
	_slam_pending = false
	fighter.runner.frame = fighter.runner.attack.startup
	fighter.velocity = Vector2.ZERO
	fighter.visual.refresh()


func art_level() -> int:
	if fighter.state == Fighter.State.AIR and _awaiting_apex:
		return 1
	if fighter.state == Fighter.State.ATTACK:
		if fighter.runner.attack == fighter.data.normal_up:
			return 1 if _slam_air_start else 0
		if not fighter.is_on_floor() and fighter.runner.attack in [fighter.data.normal_neutral, fighter.data.normal_forward, fighter.data.normal_back, fighter.data.special_neutral, fighter.data.special_forward, fighter.data.special_down, fighter.data.special_back, fighter.data.air_down]:
			return 1
	return 0


func _slam_dust(canvas: CanvasItem, at: int) -> void:
	if at < 0 or at > 5 or not fighter.is_on_floor():
		return
	for i in 22:
		var x := -17 + 4 * i
		var h := 2 + (i * 13 + 3) % 7
		var lift := roundi(h * sin(0.52 * (at + 1)))
		var size := maxi(1, 4 - floori(at * 0.5))
		var tint_color := Color("ffe6ac") if at < 2 else Color("c99368")
		canvas.draw_rect(Rect2(x, -lift - 1, size, size), tint_color)
		if at <= 2:
			canvas.draw_rect(Rect2(x, -2, 4, 2), Color("e9ab65"))


func on_hit(attack: AttackData, target: Fighter) -> void:
	if VENOM.has(attack.slot):
		target.poison(VENOM[attack.slot])


func _draw_move(canvas: CanvasItem, attack: AttackData, at: int) -> void:
	if attack.slot == &"special_down":
		if at >= 0 and at < attack.active:
			var row := 0 if fighter.is_on_floor() else 88
			canvas.draw_texture_rect_region(DIVE_FX, Rect2(24, -28, 56, 88), Rect2(at * 56, row, 56, 88))
		return
	if attack.slot in [&"special_neutral", &"special_forward", &"special_up", &"special_backward"]:
		return
	if attack.slot == &"normal_up":
		_slam_dust(canvas, at)
		return
	# Il muso resta visibile. La polvere segna gli appoggi della corsa.
	if attack.slot == &"normal_forward":
		if fighter.is_on_floor() and fighter.runner.frame >= 4 and fighter.runner.frame < 17:
			_draw_dust(canvas, fighter.runner.frame)
		return
	if attack.slot in [&"air_down", &"normal_neutral", &"normal_down", &"normal_backward"]:
		return
	super(canvas, attack, at)
