class_name AttackRunner
extends RefCounted
## Avanzamento dell'attacco in corso, cooldown e usi aerei di una creatura.

var attack: AttackData
var frame := 0
## Danno extra della mossa in corso (cariche consumate).
var bonus_damage := 0.0
## Modifiche alla sola mossa in corso, decise dalle abilita'.
var extra_recovery := 0
var impulse_scale := 1.0
var reach_bonus := 0.0
## Velocita' sottoterra, decisa quando si fissa il tragitto.
var burrow_speed := 0.0
var exit_direction := 0
var exit_hit: AttackData
var extra_areas: Array[Rect2] = []
## Area relativa ai piedi e al verso, aggiunta ai seguiti della catena.
var chain_area := Rect2()
## Classic: un solo impatto per attivazione, anche per le mosse nate a colpi multipli.
var single_hit := false

var _cooldowns: Dictionary[AttackData, int] = {}
var _air_uses: Dictionary[AttackData, int] = {}
var _last_hit_frame: Dictionary[Node, int] = {}


func is_running() -> bool:
	return attack != null


func can_start(candidate: AttackData, grounded: bool) -> bool:
	if candidate == null or _cooldowns.get(candidate, 0) > 0:
		return false
	if grounded:
		return candidate.usable_on_ground
	if not candidate.usable_in_air:
		return false
	return candidate.air_uses < 0 or _air_uses.get(candidate, 0) < candidate.air_uses


func start(new_attack: AttackData) -> void:
	attack = new_attack
	frame = 0
	_clear_modifiers()
	_last_hit_frame.clear()
	# Gli usi si contano anche da terra: una mossa di recupero non si ripete nello stesso volo.
	_air_uses[new_attack] = _air_uses.get(new_attack, 0) + 1


## Avanza di un frame. Restituisce true quando la mossa e' finita.
func advance() -> bool:
	frame += 1
	if frame == attack.startup and attack.cooldown_from_active and attack.cooldown > 0:
		_cooldowns[attack] = attack.cooldown
	return frame >= attack.total_frames() + extra_recovery


func stop() -> void:
	if attack and attack.cooldown > 0 and not attack.cooldown_from_active:
		_cooldowns[attack] = attack.cooldown
	attack = null
	frame = 0
	_clear_modifiers()


func _clear_modifiers() -> void:
	bonus_damage = 0.0
	extra_recovery = 0
	impulse_scale = 1.0
	reach_bonus = 0.0
	exit_direction = 0
	exit_hit = null
	burrow_speed = 0.0
	extra_areas = []
	chain_area = Rect2()


func has_hit() -> bool:
	return not _last_hit_frame.is_empty()


## Salta al recupero, lasciandone "frames".
func skip_to_recovery(frames: int) -> void:
	frame = attack.total_frames() - mini(frames, attack.recovery)


func overlaps(origin: Vector2, facing: int, target: Rect2) -> bool:
	if exit_hit:
		return exit_hit.overlaps(origin, facing, target)
	if attack.overlaps(origin, facing, target, reach_bonus):
		return true
	if chain_area.has_area():
		var area := chain_area
		if facing < 0:
			area.position.x = -area.end.x
		area.position += origin
		if area.intersects(target):
			return true
	return extra_areas.any(func(area: Rect2) -> bool: return area.intersects(target))


func tick_cooldowns() -> void:
	for key: AttackData in _cooldowns.keys():
		_cooldowns[key] -= 1
		if _cooldowns[key] <= 0:
			_cooldowns.erase(key)


## Ricariche in corso, per il debug.
func cooldowns() -> Dictionary[AttackData, int]:
	return _cooldowns


func reset_air_uses() -> void:
	_air_uses.clear()


func reset() -> void:
	stop()
	_cooldowns.clear()
	_air_uses.clear()


func is_active() -> bool:
	return attack != null and attack.is_active(frame)


func is_burrowed() -> bool:
	return attack != null and attack.is_burrowed(frame)


## Interrompe lo scavo e passa al recupero.
func surface() -> void:
	frame = maxi(attack.burrow_end, attack.startup + attack.active)


func is_armored(incoming_damage: float) -> bool:
	return attack != null and attack.armor > 0.0 and frame < attack.startup + attack.active \
		and incoming_damage <= attack.armor


func first_strike() -> bool:
	return attack.second_strike > 0 and frame < attack.startup + attack.second_strike


func impact_bonus() -> float:
	if attack.second_strike == 0:
		return bonus_damage
	var half := (attack.damage + bonus_damage) * 0.5
	return (floorf(half) if first_strike() else ceilf(half)) - attack.damage


func can_hit(target: Node) -> bool:
	if not is_active() or not attack.has_hitbox():
		return false
	if not _last_hit_frame.has(target):
		return true
	if attack.second_strike > 0:
		return not first_strike() and _last_hit_frame[target] < attack.startup + attack.second_strike
	return not single_hit and attack.multi_hit_interval > 0 \
		and frame - _last_hit_frame[target] >= attack.multi_hit_interval


func register_hit(target: Node) -> void:
	_last_hit_frame[target] = frame
