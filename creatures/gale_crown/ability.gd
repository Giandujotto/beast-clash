extends FighterAbility
## Vela di ritorno: rimanda il primo proiettile nemico, dissolve quelli gia' riflessi.

## Copre tutto il corpo, testa compresa: un proiettile lo tocca sempre prima della creatura.
const RADIUS := 48.0
const HEIGHT := 24.0
const DURATION := 100
const RAGE_DURATION := 145
const WARNING := 20

var ring_left := 0


func reset() -> void:
	ring_left = 0


func tick() -> void:
	ring_left = maxi(ring_left - 1, 0)


func on_active(attack: AttackData) -> void:
	if attack.slot == &"special_down":
		ring_left = RAGE_DURATION if fighter.rage_left > 0 else DURATION


func intercept(projectile: Projectile) -> bool:
	if ring_left <= 0 or projectile.shooter == fighter:
		return false
	var center := _center()
	var area := projectile.rect()
	if center.distance_to(center.clamp(area.position, area.end)) > RADIUS:
		return false
	ring_left = 0
	if projectile.reflected:
		projectile.expired = true
	else:
		projectile.reflect(fighter)
	return true


func icons() -> Vector2i:
	return Vector2i(int(ring_left > 0), 1)


func timer_ratio() -> float:
	return minf(float(ring_left) / DURATION, 1.0)


func draw(canvas: CanvasItem) -> void:
	if ring_left <= 0:
		return
	draw_ring(canvas, _center(), RADIUS, fighter.data.theme_color, 28)
	if ring_left <= WARNING:
		var top := _center() - Vector2(0, RADIUS)
		canvas.draw_polyline(PackedVector2Array([top, top + Vector2(-4, 8), top + Vector2(3, 14), top + Vector2(-2, 22)]), Color.WHITE, 2.0)


func _center() -> Vector2:
	return fighter.position - Vector2(0, HEIGHT)
