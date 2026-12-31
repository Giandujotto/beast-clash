class_name Knockback
extends RefCounted
## Formule pure di danno e lancio, senza stato: facili da bilanciare e da testare.

## Velocita' massima di una spinta.
const CLASSIC_CAP := 250.0
## Quota di spinta orizzontale che resta a ogni tick.
const CLASSIC_DRAG := 0.85


## Spinta limitata, indipendente dai danni accumulati. "dealt" e' il danno effettivo.
static func classic_speed(attack: AttackData, dealt: float, stats: CreatureStats) -> float:
	if dealt <= 0.0:
		return 0.0
	# Le creature nate prima del kit non hanno un moltiplicatore.
	var factor := attack.launch_multiplier if attack.launch_multiplier > 0.0 else 1.0
	return minf(CLASSIC_CAP, (90.0 + 5.0 * dealt) * factor * sqrt(100.0 / maxf(stats.weight, 1.0)))


static func classic_hitstun(dealt: float) -> int:
	return mini(22, 8 + roundi(dealt * 0.5))


static func launch_velocity(speed: float, angle_degrees: float, facing: int) -> Vector2:
	var angle := deg_to_rad(angle_degrees)
	return Vector2(cos(angle) * facing, -sin(angle)) * speed
