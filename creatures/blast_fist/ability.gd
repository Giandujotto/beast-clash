extends FighterAbility
## Capsule: una sola miccia per proprietario, posata a terra o fissata al bersaglio.

const FUSE := 90
const RADIUS := 30.0
const MINE_DISTANCE := 18.0

static var _explosion: AttackData


func reset() -> void:
	fighter.set_charges(1)


func can_use(attack: AttackData) -> bool:
	return attack.slot != &"special_down" or fighter.charges > 0


func on_active(attack: AttackData) -> void:
	if attack.slot == &"special_down" and fighter.charges > 0:
		fighter.set_charges(fighter.charges - 1)
		var limits := fighter.ground_limits
		_light(clampf(fighter.position.x + MINE_DISTANCE * fighter.facing, limits.x, limits.y))


func on_hit(attack: AttackData, target: Fighter) -> void:
	if attack.slot == &"special_forward" and fighter.charges > 0:
		fighter.set_charges(fighter.charges - 1)
		_light(target.position.x).bearer = target


func on_rage() -> void:
	fighter.set_charges(mini(fighter.charges + 1, fighter.stats.max_charges))


func timer_ratio() -> float:
	var fuses := fighter.battle.zones_of(fighter, FieldZone.Kind.FUSE)
	return 0.0 if fuses.is_empty() else float(fuses[0].left) / FUSE


func _light(x: float) -> FieldZone:
	var zone := fighter.battle.add_zone(FieldZone.Kind.FUSE, fighter, x, RADIUS * 2.0, FUSE, 1)
	zone.attack = explosion()
	return zone


static func explosion() -> AttackData:
	if _explosion == null:
		_explosion = AttackData.new()
		_explosion.display_name = "Detonazione"
		_explosion.slot = &"fuse"
		_explosion.damage = 6.0
		_explosion.launch_angle = 68.0
		_explosion.launch_multiplier = 1.05
		_explosion.area_blast = true
		_explosion.effect = AttackData.Effect.IMPACT
		_explosion.effect_color = Color("9ed94c")
	return _explosion
