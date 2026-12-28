class_name DebugOverlay
extends CanvasLayer
## Dati interni dei due lottatori, attivati con F1 nelle build di debug.

var battle: Battle
var _labels: Array[Label] = []


func _ready() -> void:
	for player in battle.fighters.size():
		var label := UiKit.label("", 10, GameSession.PLAYER_COLORS[player])
		label.position = Vector2(4 if player == 0 else 304, 52)
		add_child(label)
		_labels.append(label)


func _process(_delta: float) -> void:
	for player in _labels.size():
		_labels[player].text = describe(battle.fighters[player])


static func describe(fighter: Fighter) -> String:
	var runner := fighter.runner
	var lines: Array[String] = [
		"%s %s %d" % [Fighter.State.keys()[fighter.state], "→" if fighter.facing > 0 else "←", fighter.state_frame],
		"VEL %d,%d  PV %.1f/%d" % [fighter.velocity.x, fighter.velocity.y, fighter.hit_points(), fighter.stats.max_hp],
		"CATENA %d  SCHIVATA %d" % [fighter.chain_stage, fighter.dodge_cooldown],
		"SALTI %d VOLO %d PLANATA %d" % [fighter.jumps_left, fighter.flight_left, fighter.glide_left],
		"RISORSE %d/%d  RABBIA %d" % [fighter.ability.icons().x, fighter.ability.icons().y, fighter.rage_left],
	]
	if runner.is_running():
		var attack := runner.attack
		var phase := "S" if runner.frame < attack.startup else ("A" if runner.is_active() else "R")
		lines.append("%s %s %d/%d" % [attack.display_name, phase, runner.frame, attack.total_frames()])
	for attack: AttackData in runner.cooldowns():
		lines.append("CD %s %d" % [attack.display_name, runner.cooldowns()[attack]])
	return "\n".join(lines)
