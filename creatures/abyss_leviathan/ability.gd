extends FighterAbility
## Campo conduttivo: la sfera lascia pozze, la scarica le consuma e colpisce anche li'.

const MAX_POOLS := 2
const WIDTH := 44.0
const HEIGHT := 26.0
const DURATION := 240
const RAGE_DURATION := 300


func on_projectile_end(projectile: Projectile) -> void:
	var x := projectile.position.x
	if x < fighter.ground_limits.x or x > fighter.ground_limits.y:
		return
	fighter.battle.add_zone(FieldZone.Kind.POOL, fighter, x, WIDTH,
		RAGE_DURATION if fighter.rage_left > 0 else DURATION, MAX_POOLS)


func on_active(attack: AttackData) -> void:
	if attack.slot != &"special_down":
		return
	for pool in fighter.battle.zones_of(fighter, FieldZone.Kind.POOL):
		fighter.runner.extra_areas.append(Rect2(pool.position.x - WIDTH * 0.5, pool.position.y - HEIGHT, WIDTH, HEIGHT))
		pool.expired = true


func icons() -> Vector2i:
	return Vector2i(fighter.battle.zones_of(fighter, FieldZone.Kind.POOL).size(), MAX_POOLS)


func draw(canvas: CanvasItem) -> void:
	var runner := fighter.runner
	if not runner.is_running() or runner.attack.slot != &"special_down":
		return
	if runner.frame < runner.attack.startup:
		draw_ring(canvas, fighter.center(), 38.0, Color(0.75, 0.95, 1.0, 0.8), 26)
	elif runner.is_active():
		for area in runner.extra_areas:
			AttackFx.paint(canvas, area, AttackData.Effect.LIGHTNING, runner.attack.effect_color, runner.frame, 1)
