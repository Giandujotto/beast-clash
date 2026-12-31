extends FighterAbility
## Pista di schiuma: una sola striscia, lenta per l'avversario e veloce per chi la posa.

const WIDTH := 88.0
const DURATION := 180
const RAGE_DURATION := 240
## Surf dalla propria pista: 112 px invece di 80.
const TRACK_BOOST := 1.4


func on_start(attack: AttackData) -> void:
	if attack.slot == &"special_forward" and _on_own_track():
		fighter.runner.impulse_scale = TRACK_BOOST


func on_active(attack: AttackData) -> void:
	if attack.slot == &"special_down":
		fighter.battle.add_zone(FieldZone.Kind.FOAM, fighter, fighter.position.x, WIDTH,
			RAGE_DURATION if fighter.rage_left > 0 else DURATION, 1)


func icons() -> Vector2i:
	return Vector2i(fighter.battle.zones_of(fighter, FieldZone.Kind.FOAM).size(), 1)


func timer_ratio() -> float:
	var tracks := fighter.battle.zones_of(fighter, FieldZone.Kind.FOAM)
	return 0.0 if tracks.is_empty() else float(tracks[0].left) / tracks[0].duration


func _on_own_track() -> bool:
	for track in fighter.battle.zones_of(fighter, FieldZone.Kind.FOAM):
		if track.covers(fighter.position.x):
			return true
	return false
