class_name CombatResolver
extends RefCounted
## Confronta hitbox e hurtbox dopo che tutti si sono mossi. I contatti vengono prima raccolti e
## poi applicati, cosi' due attacchi nello stesso frame si scambiano senza favorire il giocatore 1.
## Ordine: deviazioni, contromosse, colpi diretti, prese, proiettili, detonazioni.

signal hit_landed(at: Vector2, attack: AttackData, target: Fighter, bonus: float)
## "broken": il colpo ha rotto la guardia.
signal hit_guarded(at: Vector2, attack: AttackData, target: Fighter, bonus: float, perfect: bool, broken: bool)
signal projectiles_clashed(at: Vector2)
signal intercepted(at: Vector2, by: Fighter)

## Recupero di entrambi quando due prese si annullano.
const FAILED_GRAB_RECOVERY := 12


class Hit:
	var attack: AttackData
	var source: Fighter
	var target: Fighter
	var facing: int
	var at: Vector2
	var bonus := 0.0
	## Primo o secondo colpo di una catena Classic: trattiene invece di lanciare.
	var link := false
	## Dato con il corpo, non da un proiettile o da una trappola.
	var direct := false
	## Terzo colpo di una catena.
	var finish := false


func resolve(fighters: Array[Fighter], projectiles: Array[Projectile], zones: Array[FieldZone] = []) -> void:
	_intercept_projectiles(fighters, projectiles)
	_clash_projectiles(projectiles)
	var hits: Array[Hit] = []
	var grabs: Array[Hit] = []
	var counters: Array[Hit] = []
	for attacker in fighters:
		if attacker.hitstop > 0 or attacker.grab_target or not attacker.runner.is_active():
			continue
		var attack := attacker.runner.exit_hit if attacker.runner.exit_hit else attacker.runner.attack
		for target in fighters:
			if target == attacker or not (target.can_be_reached() if attack.grab else target.can_be_hit()) or not attacker.runner.can_hit(target):
				continue
			if not target.hurtboxes().any(func(box: Rect2) -> bool:
					return attacker.runner.overlaps(attacker.position, attacker.facing, box)):
				continue
			var hit := _make_hit(attack, attacker, target, attacker.facing,
				attack.hitbox_at(attacker.position, attacker.facing), attacker.runner.impact_bonus())
			hit.link = attacker.is_linking() or attacker.runner.first_strike()
			hit.direct = true
			hit.finish = attacker.chain_stage == 3 and not attacker.runner.first_strike()
			if attack.grab:
				if target.can_be_grabbed():
					grabs.append(hit)
			elif target.is_countering() and not attack.area_blast:
				counters.append(hit)
			else:
				hits.append(hit)
	for hit in counters:
		hit.source.runner.register_hit(hit.target)
		hit.target.start_counter(hit.source)
		intercepted.emit(hit.at, hit.target)
	for hit in hits:
		hit.source.runner.register_hit(hit.target)
		hit.source.confirm_hit(hit.attack)
	_resolve_grabs(grabs, hits)
	for projectile in projectiles:
		if projectile.expired:
			continue
		for target in fighters:
			if target != projectile.shooter and target.can_be_hit() \
					and target.hurtboxes().any(projectile.touches):
				projectile.expired = true
				hits.append(_make_hit(projectile.attack, projectile.shooter, target, projectile.side_for(target),
					projectile.rect(), projectile.bonus_damage))
				if projectile.volley > 0:
					for other in projectiles:
						if other.volley == projectile.volley:
							other.expired = true
				break
	for zone in zones:
		if not zone.exploding:
			continue
		for target in fighters:
			if target != zone.source and target.can_be_hit() \
					and target.hurtboxes().any(func(box: Rect2) -> bool:
						return zone.position.distance_to(zone.position.clamp(box.position, box.end)) <= zone.width * 0.5):
				var side := signf(target.position.x - zone.position.x)
				if side == 0.0:
					side = signf(target.position.x - zone.source.position.x)
				hits.append(_make_hit(zone.attack, zone.source, target, int(side) if side != 0.0 else 1,
					Rect2(zone.position, Vector2.ZERO), 0.0))
	# Piu' fonti nello stesso tick: i danni si sommano e resta il lancio piu' forte, applicato per ultimo.
	hits.sort_custom(func(a: Hit, b: Hit) -> bool: return _strength(a) < _strength(b))
	for hit in hits:
		if hit.target.rules and hit.target.guards(hit.attack):
			var perfect := hit.target.is_perfect_guard()
			var held := hit.target.receive_guarded(hit.attack, hit.facing, hit.bonus, hit.link)
			if perfect and hit.direct:
				hit.source.suffer_perfect_guard()
			elif hit.finish and held:
				hit.source.part_from(hit.target)
			hit_guarded.emit(hit.at, hit.attack, hit.target, hit.bonus, perfect, not held)
			continue
		hit.target.receive_hit(hit.attack, hit.facing, hit.bonus, hit.link)
		if hit.finish and hit.target.state == Fighter.State.HITSTUN:
			hit.source.part_from(hit.target)
		hit.source.ability.on_hit(hit.attack, hit.target)
		hit_landed.emit(hit.at, hit.attack, hit.target, hit.bonus)


func _strength(hit: Hit) -> float:
	if hit.target.rules:
		return Knockback.classic_speed(hit.attack, hit.attack.damage + hit.bonus, hit.target.stats)
	return Knockback.launch_speed(hit.attack, hit.target.percent, hit.target.stats, hit.bonus)


func _resolve_grabs(grabs: Array[Hit], hits: Array[Hit]) -> void:
	if grabs.size() > 1:
		for grab in grabs:
			grab.source.runner.skip_to_recovery(FAILED_GRAB_RECOVERY)
		return
	for grab in grabs:
		# Un colpo diretto nello stesso tick interrompe la presa prima dell'aggancio.
		if not hits.any(func(hit: Hit) -> bool: return hit.target == grab.source):
			grab.source.runner.register_hit(grab.target)
			grab.source.start_grab(grab.target)


func _intercept_projectiles(fighters: Array[Fighter], projectiles: Array[Projectile]) -> void:
	for projectile in projectiles:
		# Un riflesso da vicino puo' finire subito nel campo dell'altro: si ricontrollano tutti.
		for pass_index in fighters.size():
			for fighter in fighters:
				if not projectile.expired and projectile.can_be_reflected() and fighter.is_alive() and fighter.ability.intercept(projectile):
					intercepted.emit(projectile.position, fighter)
					break


func _clash_projectiles(projectiles: Array[Projectile]) -> void:
	for i in projectiles.size():
		for j in range(i + 1, projectiles.size()):
			var a := projectiles[i]
			var b := projectiles[j]
			if a.volley > 0 and b.volley > 0 or not (a.can_be_reflected() and b.can_be_reflected()):
				continue # Pietre e palle di fuoco si incrociano senza annullarsi: ognuna puo' ancora colpire.
			if a.shooter != b.shooter and not a.expired and not b.expired \
					and a.rect().intersects(b.rect()):
				a.expired = true
				b.expired = true
				projectiles_clashed.emit((a.position + b.position) * 0.5)


func _make_hit(attack: AttackData, source: Fighter, target: Fighter, facing: int, hitbox: Rect2,
		bonus: float) -> Hit:
	var hit := Hit.new()
	hit.attack = attack
	hit.source = source
	hit.target = target
	hit.facing = facing
	if attack.outward and target.position.x != source.position.x:
		hit.facing = int(signf(target.position.x - source.position.x))
	hit.bonus = bonus
	hit.at = target.hurtboxes()[0].get_center() if target.is_burrowed() else target.center()
	for box in target.hurtboxes():
		if hitbox.intersects(box):
			hit.at = hitbox.intersection(box).get_center()
			break
	return hit
