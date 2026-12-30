class_name AttackFx
extends Node2D
## Disegna l'effetto dell'attacco in corso di un Fighter, sempre allineato alla sua hitbox.

const SOLID := Color("ffe39a")
const VULNERABLE := Color("63dcff")
const HIT := Color("ff4962")
## Scudo della parata, pieno e quasi rotto.
const GUARD := Color("8fdcff")
const GUARD_LOW := Color("ff7a4d")

var fighter: Fighter
var show_boxes := false


func _process(_delta: float) -> void:
	queue_redraw()
	# La sabbia esce da dietro la creatura, gli altri effetti la coprono.
	var attack := fighter.runner.attack if fighter else null
	z_index = -1 if attack and attack.effect == AttackData.Effect.SAND and not fighter.is_burrowed() else 0


func _draw() -> void:
	if fighter == null or fighter.data == null:
		return
	var runner := fighter.runner
	if runner.is_running() and _lingers(runner):
		paint_strip(self, runner.attack, fighter.visual.mouth(), runner.frame - runner.attack.startup, fighter.facing)
	if runner.is_active() and runner.attack.has_hitbox() and not fighter.is_burrowed():
		var attack := runner.attack
		var side := fighter.facing * (1 if attack.hitbox_offset.x >= 0.0 else -1)
		var area := attack.hitbox_at(fighter.position, fighter.facing)
		if attack.effect_strip:
			paint_strip(self, attack, fighter.visual.mouth() if attack.effect_at_mouth else area.get_center(), runner.frame - attack.startup, fighter.facing)
		else:
			paint(self, area, attack.effect, attack.effect_color, runner.frame, side)
		if runner.bonus_damage > 0.0 and attack.effect != AttackData.Effect.NONE:
			paint(self, area.grow(6), AttackData.Effect.LIGHTNING, attack.effect_color, runner.frame, side)
	if fighter.state == Fighter.State.CHARGE:
		_draw_charge()
	elif fighter.state == Fighter.State.GUARD:
		_draw_guard()
	if fighter.is_burrowed() and runner.attack.effect == AttackData.Effect.SAND:
		_draw_mound(runner.attack.effect_color, runner.frame)
	elif fighter.state == Fighter.State.STUNNED:
		_draw_stars()
	if fighter.is_alive():
		fighter.ability.draw(self)
	if show_boxes and fighter.is_alive():
		_draw_boxes()


## F1: corpo solido in giallo, parti vulnerabili in azzurro, colpi in rosso.
func _draw_boxes() -> void:
	if not fighter.is_burrowed():
		draw_rect(fighter.hurtbox(), SOLID, false, 1.0)
	for box in fighter.hurtboxes():
		draw_rect(box, Color(VULNERABLE, 0.2))
		draw_rect(box, VULNERABLE, false, 1.0)
	var runner := fighter.runner
	if runner.is_active() and runner.attack.has_hitbox():
		var attack := runner.attack
		var area := attack.hitbox_at(fighter.position, fighter.facing).grow(runner.reach_bonus)
		if attack.cone_length > 0.0:
			draw_colored_polygon(attack.cone_at(fighter.position, fighter.facing), Color(HIT, 0.4))
		elif attack.circular:
			draw_arc(area.get_center(), area.size.x * 0.5, 0.0, TAU, 48, HIT, 1.0)
		else:
			draw_rect(area, Color(HIT, 0.2))
			draw_rect(area, HIT, false, 1.0)
	for projectile in fighter.battle.projectiles:
		if projectile.shooter != fighter or projectile is Bolt and projectile.delay > 0:
			continue
		if projectile is Bolt or projectile.attack.projectile.single_hit:
			draw_arc(projectile.position, projectile.rect().size.x * 0.5, 0.0, TAU, 32, HIT, 1.0)
		else:
			draw_rect(projectile.rect(), HIT, false, 1.0)


static func _lingers(runner: AttackRunner) -> bool:
	var end := runner.attack.startup + runner.attack.active
	return runner.attack.effect_at_mouth and runner.frame >= end and runner.frame < end + runner.attack.effect_linger


## Cresta di sabbia sopra la creatura che scava.
func _draw_mound(color: Color, time: int) -> void:
	for i in 13:
		var x := (i - 6) * 3.0
		var height := roundf((1.0 - absf(i - 6) / 7.0) * 9.0 + 2.0 * absf(sin(i * 1.9 + time * 0.8)))
		var base := fighter.position + Vector2(x, 0)
		draw_rect(Rect2((base - Vector2(2, height)).round(), Vector2(4, height)), color.darkened(0.25))
		draw_rect(Rect2((base - Vector2(2, height)).round(), Vector2(4, 2)), color.lightened(0.35))


## Barra della carica sopra la testa: piena al rilascio automatico.
func _draw_charge() -> void:
	var at := (fighter.position - Vector2(14, fighter.stats.hurtbox_size.y + 18.0)).round()
	var ratio := fighter.charge_ratio()
	draw_rect(Rect2(at, Vector2(28, 5)), Color("120d1c"))
	draw_rect(Rect2(at + Vector2.ONE, Vector2(roundf(26.0 * ratio), 3)), Color.WHITE if ratio >= 1.0 else FighterVisual.CHARGE_COLOR)


## Scudo davanti alla creatura: vira al rosso con la tenuta e si illumina nella finestra perfetta e sui colpi.
func _draw_guard() -> void:
	var size := fighter.stats.hurtbox_size
	var reach := size.x * 0.5 + 24.0
	var tall := size.y * 0.5 + 14.0
	var color := GUARD_LOW.lerp(GUARD, clampf(fighter.guard_left / fighter.rules.guard_stamina, 0.0, 1.0))
	var ready := fighter.state_frame >= fighter.rules.guard_startup
	var bright := ready and (fighter.is_perfect_guard() or fighter.guard_stun > 0)
	for layer in 3:
		var points := PackedVector2Array()
		for i in 13:
			var angle := lerpf(-1.05, 1.05, i / 12.0)
			points.append((fighter.center() + Vector2(cos(angle) * (reach - layer * 4.0) * fighter.facing, sin(angle) * (tall - layer * 2.0))).round())
		var tone := Color.WHITE if bright and layer == 0 else color
		draw_polyline(points, Color(tone, [0.95, 0.5, 0.25][layer] * (1.0 if ready else 0.4)), 2.0)


func _draw_stars() -> void:
	var top := fighter.position - Vector2(0, fighter.stats.hurtbox_size.y + 16.0)
	for i in 3:
		var angle := fighter.state_frame * 0.18 + i * TAU / 3.0
		var at := top + Vector2(cos(angle) * 14.0, sin(angle) * 4.0)
		draw_rect(Rect2((at - Vector2(2, 0.5)).round(), Vector2(5, 1)), Color("ffe95c"))
		draw_rect(Rect2((at - Vector2(0, 2.5)).round(), Vector2(1, 5)), Color("ffe95c"))


## Disegna la striscia di effetti dell'attacco, specchiata secondo l'orientamento.
static func paint_strip(canvas: CanvasItem, attack: AttackData, center: Vector2, time: int, facing: int) -> void:
	var cell := Vector2(attack.effect_strip.get_width() / float(attack.effect_columns),
		attack.effect_strip.get_height())
	@warning_ignore("integer_division")
	var column := (time / attack.effect_ticks) % attack.effect_columns
	var at := center + Vector2(attack.effect_offset.x * facing, attack.effect_offset.y) - cell * 0.5
	# Una larghezza negativa specchia la texture.
	canvas.draw_texture_rect_region(attack.effect_strip,
		Rect2(at.round(), Vector2(cell.x * (-facing if attack.effect_flip else facing), cell.y)), Rect2(Vector2(column * cell.x, 0), cell))


## Disegna un effetto dentro "area" con blocchi di pixel interi.
static func paint(canvas: CanvasItem, area: Rect2, effect: AttackData.Effect, color: Color,
		time: int, side: int) -> void:
	var center := area.get_center()
	var half := area.size * 0.5
	var bright := color.lerp(Color.WHITE, 0.6)
	var dark := color.darkened(0.35)
	match effect:
		AttackData.Effect.SLASH:
			for claw in 3:
				for i in 9:
					var t := i / 8.0
					var arc := sin(t * PI)
					var at := center + Vector2((arc * half.x - claw * 5.0) * side, (t * 2.0 - 1.0) * half.y)
					_dot(canvas, at, 1 + int(arc * 2.0), bright if claw == 0 else color)
		AttackData.Effect.BITE:
			# Mezzaluna sul bordo anteriore: la bocca la mostra gia' lo sprite.
			for i in 17:
				var t := i / 16.0
				var arc := sin(t * PI)
				var at := center + Vector2((0.35 + arc * 0.65) * half.x * side, (t * 2.0 - 1.0) * half.y)
				_dot(canvas, at - Vector2(2 * side, 0), 1 + int(arc * 4.0), color)
				_dot(canvas, at, 1 + int(arc * 3.0), bright)
		AttackData.Effect.FIRE:
			var layers: Array[Color] = [Color("c8321e"), color, Color("ffd24a"), Color("fff3b8")]
			for layer in layers.size():
				for i in 11:
					var at := _scatter(i + layer * 13, time, 3)
					var reach := 0.95 - layer * 0.2
					var size := clampf(minf(half.x, half.y) * (0.75 - layer * 0.13), 2.0, 11.0)
					_dot(canvas, center + at * half * reach, roundi(size), layers[layer])
		AttackData.Effect.LIGHTNING:
			for bolt in 2:
				var previous := Vector2(area.position.x, center.y)
				var steps := 6
				for i in range(1, steps + 1):
					var jitter := _scatter(i + bolt * 9, time, 2).y * half.y
					var next := Vector2(area.position.x + area.size.x * i / steps, center.y + jitter)
					if i == steps:
						next.y = center.y
					canvas.draw_line(previous.round(), next.round(), color, 3.0)
					canvas.draw_line(previous.round(), next.round(), bright, 1.0)
					previous = next
		AttackData.Effect.IMPACT:
			for i in 12:
				var direction := Vector2.from_angle(i * TAU / 12.0)
				_dot(canvas, center + direction * half * (0.6 + 0.1 * (time % 4)), 3,
					bright if i % 2 == 0 else color)
		AttackData.Effect.SPIKES:
			for i in 5:
				var y := area.position.y + (i + 0.5) * area.size.y / 5.0
				var reach := area.size.x * (0.6 + 0.4 * sin(i * 1.7))
				var start := center.x - half.x * side
				canvas.draw_line(Vector2(start, y).round(), Vector2(start + reach * side, y).round(), dark, 3.0)
				canvas.draw_line(Vector2(start, y).round(), Vector2(start + reach * side, y).round(), bright, 1.0)
		AttackData.Effect.WIND:
			for i in 4:
				var y := area.position.y + (i + 0.5) * area.size.y / 4.0
				var shift := float((time * 5 + i * 11) % 14) - 7.0
				canvas.draw_line(Vector2(center.x - half.x * 0.7 + shift, y).round(),
					Vector2(center.x + half.x * 0.6 + shift, y).round(), bright, 1.0)

		AttackData.Effect.SAND:
			# Ventaglio di punte dal centro in basso, come un'eruzione.
			var root := Vector2(center.x, area.end.y)
			for layer in 3:
				var tint: Color = [dark, color, bright][layer]
				for i in 11:
					var lean := (i - 5) / 5.0
					var sway := 0.75 + 0.25 * sin(i * 2.7 + time * 0.9 + layer)
					var tip := root + Vector2(lean * half.x * 1.25, -area.size.y * (1.15 - absf(lean) * 0.75)) \
						* sway * (1.0 - layer * 0.24)
					var foot := root + Vector2(lean * half.x * 0.7, 0)
					canvas.draw_colored_polygon(PackedVector2Array([(foot - Vector2(4 - layer, 0)).round(),
						tip.round(), (foot + Vector2(4 - layer, 0)).round()]), tint)
		AttackData.Effect.ORB:
			var radius := minf(half.x, half.y)
			canvas.draw_circle(center.round(), radius, dark)
			canvas.draw_circle(center.round(), radius - 1.5, color)
			canvas.draw_circle((center + Vector2(-side, -1) * radius * 0.3).round(), radius * 0.4, bright)
		AttackData.Effect.FLAME:
			paint_flame(canvas, center, minf(half.x, half.y) + 1.0, side, time)
		AttackData.Effect.QUILL:
			# Aculeo: punta chiara davanti e coda sottile.
			for part: Array in [[-9, -1, 14, 3, dark], [-7, 0, 13, 1, color], [2, -1, 5, 2, bright], [7, 0, 3, 1, bright]]:
				var x: float = part[0] if side > 0 else -part[0] - part[2]
				canvas.draw_rect(Rect2(center.round() + Vector2(x, part[1]), Vector2(part[2], part[3])), part[4])
		AttackData.Effect.ROCK:
			for part: Array in [[-5, -4, 10, 9, "261e29"], [-3, -6, 6, 12, "261e29"], [-4, -3, 8, 6, "ad7557"],
					[-3, -4, 5, 3, "ffe3ad"], [-1, 0, 4, 3, "70423a"]]:
				canvas.draw_rect(Rect2(center.round() + Vector2(part[0], part[1]), Vector2(part[2], part[3])), Color(part[4]))
			canvas.draw_rect(Rect2(center.round() + Vector2(-side * 10, 2), Vector2(2, 2)), Color("f8cb8e"))
		AttackData.Effect.SHOCKWAVE:
			for ring in 3:
				var progress := fmod(time * 0.13 + ring / 3.0, 1.0)
				var tint := bright if ring == 0 else color
				tint.a = 1.0 - progress * 0.8
				for i in 40:
					_dot(canvas, center + Vector2.from_angle(i * TAU / 40.0) * half * progress, 2, tint)


## Sfera di fuoco a pixel interi con la scia alle spalle.
static func paint_flame(canvas: CanvasItem, at: Vector2, radius: float, side: int, time: int) -> void:
	for i in range(4, 0, -1):
		var tail := at + Vector2(-side * i * 3 - 3, sin(time + i) * i - 3.0)
		canvas.draw_rect(Rect2(tail.round(), Vector2(6, 6)), Color("e74423") if i > 2 else Color("ff761b"))
	for layer: Array in [[radius, Color("e44621")], [radius - 2.0, Color("ff9726")], [radius - 4.0, Color("fff6b8")]]:
		var size := int(layer[0])
		for row in range(-size, size + 1):
			var width := sqrt(size * size - row * row)
			canvas.draw_rect(Rect2((at + Vector2(-width, row)).round(), Vector2(roundf(width * 2.0), 1)), layer[1])


static func _dot(canvas: CanvasItem, at: Vector2, size: int, color: Color) -> void:
	canvas.draw_rect(Rect2((at - Vector2.ONE * size * 0.5).round(), Vector2.ONE * size), color)


## Posizione pseudo-casuale in [-1, 1], stabile per "hold" frame.
static func _scatter(index: int, time: int, hold: int) -> Vector2:
	@warning_ignore("integer_division")
	var key := index * 7.13 + (time / hold) * 3.77
	return Vector2(sin(key * 12.9898), sin(key * 78.233 + 1.3))
