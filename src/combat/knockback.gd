class_name Knockback
extends RefCounted
## Formule pure di danno e lancio, senza stato: facili da bilanciare e da testare.

const GROWTH := 3.0
## Oltre questa velocita' la crescita si dimezza, per non perdere il controllo.
const SOFT_CAP := 480.0
const HARD_CAP := 760.0
## Limite per gli attacchi con launch_multiplier.
const LAUNCH_CAP := 720.0
const CLASSIC_CAP := 250.0
## Quota di spinta orizzontale che resta a ogni tick in Classic.
const CLASSIC_DRAG := 0.85
const HITSTUN_PER_SPEED := 0.075
const MIN_HITSTUN := 8
const MAX_HITSTUN := 42
## Correzione massima dell'angolo di lancio con la direzione tenuta premuta.
const MAX_INFLUENCE_DEGREES := 14.0


## percent e' il danno accumulato, incluso il colpo appena subito.
static func launch_speed(attack: AttackData, percent: float, stats: CreatureStats,
		bonus_damage := 0.0) -> float:
	if attack.launch_multiplier > 0.0:
		var dealt := attack.damage + bonus_damage
		return minf(LAUNCH_CAP, (92.0 + 6.0 * dealt + 1.85 * percent) * attack.launch_multiplier
			* sqrt(100.0 / maxf(stats.weight, 1.0)) * stats.knockback_taken) if dealt > 0.0 else 0.0
	var weight_factor := 200.0 / (stats.weight + 100.0)
	var growth := percent * 0.1 + percent * (attack.damage + bonus_damage) * 0.05
	var speed := attack.base_knockback + growth * weight_factor * attack.knockback_scaling * GROWTH
	speed *= stats.knockback_taken
	if speed > SOFT_CAP:
		speed = SOFT_CAP + (speed - SOFT_CAP) * 0.5
	return minf(speed, HARD_CAP)


## Classic: spinta limitata, indipendente dai danni accumulati. "dealt" e' il danno effettivo.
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


## Ruota il lancio verso la direzione tenuta, al massimo di MAX_INFLUENCE_DEGREES.
static func apply_influence(velocity: Vector2, held: Vector2) -> Vector2:
	if held == Vector2.ZERO or velocity == Vector2.ZERO:
		return velocity
	var strength := velocity.normalized().cross(held.normalized())
	return velocity.rotated(deg_to_rad(MAX_INFLUENCE_DEGREES) * strength)


static func hitstun_frames(speed: float) -> int:
	return clampi(roundi(speed * HITSTUN_PER_SPEED), MIN_HITSTUN, MAX_HITSTUN)


static func hitstop_frames(damage: float) -> int:
	return clampi(roundi(2.0 + damage * 0.45), 3, 11)
