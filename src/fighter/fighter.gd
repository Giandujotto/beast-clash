class_name Fighter
extends CharacterBody2D
## Una creatura in campo: movimento, stati, attacchi e reazione ai colpi.
## Viene fatta avanzare da Battle con tick(), cosi' l'ordine tra i giocatori e' deterministico.
## L'origine del nodo corrisponde ai piedi.

signal attack_started(attack: AttackData)
signal projectile_requested(attack: AttackData)
signal damaged(amount: float, launch_speed: float)
signal stunned
signal charges_changed
signal jumped
signal landed

signal grab_thrown(attack: AttackData, target: Fighter)

enum State { IDLE, WALK, RUN, JUMP_SQUAT, AIR, LAND, ATTACK, HITSTUN, STUNNED, KO, GRABBED, DODGE, CHARGE, GUARD }

const JUMP_SQUAT_FRAMES := 3
const LAND_FRAMES := 3
const KNOCKDOWN_FRAMES := 16
## Subito dopo un'inversione a terra, "direzione + attacco" vale ancora come attacco all'indietro.
const TURN_GRACE_FRAMES := 7
## La direzione puo' arrivare qualche frame dopo il pulsante.
const REAIM_FRAMES := 2
## Classic: "su" premuto entro questi tick prima di un attacco era la mira, non un salto.
const UP_ATTACK_WINDOW := 8
const BOUNCE_SPEED := 300.0
## Tempo dal contatto in cui non si puo' subire un altro stordimento.
const STUN_IMMUNITY := 120
## Distanza minima dal bordo mentre si e' sottoterra.
const BURROW_MARGIN := 28.0
const HITSTUN_AIR_DRAG := 0.992
## Termina prima se si attacca.
const RESPAWN_INVULNERABILITY := 90
## Spinta dei primi due colpi della catena, in px/s.
const CHAIN_PUSH := 14.0
## Oltre l'ingombro dei due musi, distanza da cui un attacco affonda ancora.
const LUNGE_MARGIN := 4.0
## Distanza dal muro sotto cui il rivale non ha spazio per arretrare, e quota di spinta che torna indietro:
## chi attacca frena piu' lentamente di chi e' colpito.
const WALL_NEAR := 20.0
const RECOIL_SHARE := 1.0
const GRAB_HOLD_FRAMES := 8
const GRAB_IMMUNITY := 60
const RAGE_PERCENT := 100.0
const RAGE_FRAMES := 360
const POISON_PERIOD := 60
const POISON_COLOR := Color("da97fa")

## Regole Classic, oppure null nella modalita' precedente.
var rules: ClassicRules
var player := 0
var data: CreatureData
var stats: CreatureStats
var input: FighterInput
var runner := AttackRunner.new()

var state := State.IDLE
var state_frame := 0
var facing := 1
## Danno subito nella vita o nel round in corso.
var percent := 0.0
var lives := 3
var hitstop := 0
var invulnerable := 0
var controls_enabled := true
var celebrating := false ## Mostra "victory" quando e' ferma a terra.
var jumps_left := 0
var flight_left := 0
var flying := false
var gliding := false
var glide_left := 0
## Tick di planata in piu', usati dopo la riserva normale e persi a fine Rage.
var glide_reserve := 0
var charges := 0
var stun_immunity := 0
var ability := FighterAbility.new()
var battle: Battle
var grab_target: Fighter
var grab_timer := 0
var grab_immunity := 0
var rage_left := 0
## Tick di veleno rimasti: 1 PV ogni POISON_PERIOD, senza interrompere ne' spingere.
var poison_left := 0
var dodge_cooldown := 0
## Danni che la guardia puo' ancora assorbire e tick in cui e' bloccata dal colpo parato.
var guard_left := 0.0
var guard_stun := 0
## Posizione nella catena: 1 e 2 possono proseguire, 3 e' il finale, 0 fuori catena.
var chain_stage := 0
## Effetti del terreno, aggiornati da Battle a ogni tick.
var accel_factor := 1.0
var decel_factor := 1.0
var run_factor := 1.0
## Estremi orizzontali del terreno, impostati da Battle.
var ground_limits := Vector2(-INF, INF)

var _lag_frames := 0
var _hitstun := 0
var _stun := 0
var _has_jumped := false
## Ultimo salto, per annullarlo se "su" era la mira di un attacco: eta' della pressione, da terra o in aria, velocita' di prima.
var _jump_age := 999
var _jump_from_ground := false
var _jump_height := 0.0
var _speed_before_jump := Vector2.ZERO
var _rage_used := false
var _poison_clock := 0
var _pending_launch := Vector2.ZERO
var _turn_age := 999
var _attack_left_ground := false
var _neutral_button := -1
var _contact_frame := -1
var _follow_up_queued := false
var _follow_up_aim := 0
var _dodge_side := 1
## Tick passati fuori dalla guardia e dall'ultimo colpo parato; vero se questa guardia puo' essere perfetta.
var _off_guard := 999
var _since_block := 999
var _fresh_guard := false

@onready var visual: FighterVisual = $Visual
@onready var _collision: CollisionShape2D = $Collision


func setup(creature: CreatureData, player_index: int, fighter_input: FighterInput) -> void:
	data = creature
	stats = creature.stats
	player = player_index
	input = fighter_input
	rules = GameSession.rules()
	input.cancel_opposites = rules != null
	runner.single_hit = rules != null
	if creature.ability:
		ability = creature.ability.new()
	ability.fighter = self
	# Corpo di collisione stretto: solo per il terreno, i colpi usano hurtbox().
	var shape := RectangleShape2D.new()
	shape.size = Vector2(minf(stats.hurtbox_size.x, 16.0), stats.hurtbox_size.y)
	_collision.shape = shape
	_collision.position.y = -stats.hurtbox_size.y * 0.5
	visual.setup(self)


func spawn(at: Vector2, new_facing: int, protected := false) -> void:
	position = at
	velocity = Vector2.ZERO
	facing = new_facing
	percent = 0.0
	hitstop = 0
	stun_immunity = 0
	set_charges(0)
	grab_immunity = 0
	rage_left = 0
	glide_reserve = 0
	poison_left = 0
	_rage_used = false
	dodge_cooldown = 0
	guard_left = rules.guard_stamina if rules else 0.0
	guard_stun = 0
	_off_guard = 999
	_since_block = 999
	celebrating = false
	_leave_chain()
	ability.reset()
	invulnerable = RESPAWN_INVULNERABILITY if protected else 0
	_pending_launch = Vector2.ZERO
	_jump_age = 999
	runner.reset()
	input.clear_buffer()
	_restore_air_options()
	_set_state(State.AIR if protected else State.IDLE)
	visual.refresh()


func set_charges(amount: int) -> void:
	charges = amount
	charges_changed.emit()


## Corpo solido, usato per separazione e muri.
func hurtbox() -> Rect2:
	var size := stats.hurtbox_size
	return Rect2(position - Vector2(size.x * 0.5, size.y), size)


## Parti che i colpi possono raggiungere, in coordinate globali.
func hurtboxes() -> Array[Rect2]:
	var result: Array[Rect2] = []
	if is_burrowed():
		var trail := GameSession.CLASSIC_RULES.buried_box
		result.append(Rect2(position + trail.position, trail.size))
	elif data.body_boxes.is_empty():
		result.append(hurtbox())
	elif data.pose_boxes.has(visual.animation):
		# Seguono la posa mostrata, che dipende solo dallo stato del lottatore.
		var boxes := data.pose_boxes[visual.animation]
		for i in 3:
			var box := boxes[visual.frame * 3 + i]
			result.append(_body_part(Rect2(box.x, box.y, box.z, box.w)))
	else:
		for box in data.body_boxes:
			result.append(_body_part(box))
	return result


func _body_part(box: Rect2) -> Rect2:
	var left := box.position.x if shown_side() > 0 else -box.end.x
	return Rect2(position + Vector2(left, box.position.y), box.size)


## Lato verso cui guarda il disegno: opposto a "facing" mentre la mossa mostra le spalle.
func shown_side() -> int:
	if state == State.ATTACK and runner.frame >= runner.attack.turned.x and runner.frame < runner.attack.turned.y:
		return -facing
	return facing


func center() -> Vector2:
	return position - Vector2(0, stats.hurtbox_size.y * 0.5)


func is_alive() -> bool:
	return state != State.KO


func can_be_hit() -> bool:
	return can_be_reached() and not is_evading()


## Le prese raggiungono anche chi sta schivando.
func can_be_reached() -> bool:
	return is_alive() and invulnerable <= 0


func is_evading() -> bool:
	return state == State.DODGE and state_frame >= rules.dodge_safe.x and state_frame <= rules.dodge_safe.y


## Punti vita rimasti nel round.
func hit_points() -> float:
	return maxf(stats.max_hp - percent, 0.0)


## Il colpo in corso e' il primo o il secondo di una catena.
func is_linking() -> bool:
	return chain_stage == 1 or chain_stage == 2


## Quota di carica accumulata, da 0 a 1.
func charge_ratio() -> float:
	return rules.charge_ratio(state_frame) if state == State.CHARGE else 0.0


func can_be_grabbed() -> bool:
	return is_on_floor() and grab_immunity <= 0 and state != State.GRABBED and not is_burrowed()


## Nella finestra di un contrattacco.
func is_countering() -> bool:
	return state == State.ATTACK and runner.is_active() and runner.attack.counter != null


func is_burrowed() -> bool:
	return state == State.ATTACK and runner.is_burrowed()


func tick() -> void:
	if state == State.KO:
		state_frame += 1
		visual.refresh()
		return
	# L'input si legge anche durante l'hitstop, cosi' il buffer non perde pressioni.
	input.poll()
	if hitstop > 0:
		hitstop -= 1
		if hitstop == 0 and _pending_launch != Vector2.ZERO:
			velocity = Knockback.apply_influence(_pending_launch, input.held_vector())
			_pending_launch = Vector2.ZERO
		visual.refresh()
		return
	state_frame += 1
	_turn_age += 1
	_jump_age += 1
	invulnerable = maxi(invulnerable - 1, 0)
	stun_immunity = maxi(stun_immunity - 1, 0)
	grab_immunity = maxi(grab_immunity - 1, 0)
	if rules == null:
		rage_left = maxi(rage_left - 1, 0)
	runner.tick_cooldowns()
	dodge_cooldown = maxi(dodge_cooldown - 1, 0)
	if rules:
		_tick_guard_stamina()
	if battle == null or battle.phase == Battle.Phase.FIGHTING:
		ability.tick()
		_tick_poison()
	flying = false
	gliding = false
	if state == State.GRABBED or grab_target:
		velocity = Vector2.ZERO
		if grab_target:
			_tick_grab()
		visual.refresh()
		return
	if rules and (is_free() or state == State.GUARD and guard_stun <= 0):
		_face_rival()
	match state:
		State.IDLE, State.WALK, State.RUN:
			_tick_ground()
		State.JUMP_SQUAT:
			_tick_jump_squat()
		State.AIR:
			_tick_air()
		State.LAND:
			_brake()
			if state_frame >= _lag_frames:
				_set_state(State.IDLE)
				_tick_ground()
		State.ATTACK:
			_tick_attack()
		State.HITSTUN:
			_tick_hitstun()
		State.DODGE:
			_tick_dodge()
		State.CHARGE:
			_tick_charge()
		State.GUARD:
			_tick_guard()
		State.STUNNED:
			_brake(0.5)
			if state_frame >= _stun:
				_set_state(State.IDLE if is_on_floor() else State.AIR)
	_move()
	visual.refresh()


## Applica un colpo gia' verificato. source_facing e' l'orientamento di chi attacca.
func receive_hit(attack: AttackData, source_facing: int, bonus_damage := 0.0, link := false) -> void:
	var damage := (attack.damage + bonus_damage) * ability.incoming_factor()
	percent = minf(percent + damage, 999.0)
	ability.on_hurt()
	_check_rage()
	# In Classic il fermo immagine e' di tutta la partita e lo gestisce Battle.
	var stop := 0 if rules else Knockback.hitstop_frames(damage)
	if attack.stun_frames > 0:
		_receive_stun(attack, stop)
		return
	if runner.is_armored(damage):
		hitstop = maxi(hitstop, stop)
		visual.flash()
		damaged.emit(damage, 0.0)
		return
	_release_grab()
	if rules:
		_receive_classic(attack, source_facing, damage, link)
		return
	var speed := Knockback.launch_speed(attack, percent, stats, damage - attack.damage)
	var launch := Knockback.launch_velocity(speed, attack.launch_angle, source_facing)
	if is_on_floor() and launch.y > 0.0:
		launch.y *= -0.7
	runner.stop()
	_pending_launch = launch
	velocity = Vector2.ZERO
	hitstop = stop
	_hitstun = Knockback.hitstun_frames(speed)
	if absf(launch.x) > 1.0:
		facing = -int(signf(launch.x))
	# Essere colpiti restituisce i salti: si puo' sempre tentare il recupero.
	if stats.restore_air_on_hit:
		_restore_air_options()
	else:
		jumps_left = maxi(stats.max_jumps - 1, 0)
	_set_state(State.HITSTUN)
	visual.flash()
	damaged.emit(damage, speed)


func _receive_classic(attack: AttackData, source_facing: int, damage: float, link: bool) -> void:
	runner.stop()
	_leave_chain()
	input.clear_buffer()
	var speed := Knockback.classic_speed(attack, damage, stats)
	var push := Knockback.launch_velocity(speed, attack.launch_angle, source_facing)
	velocity.x = push.x
	if link:
		velocity.x = CHAIN_PUSH * source_facing
	elif not is_on_floor() or (attack.launch_angle >= 60.0 and attack.launch_angle <= 120.0):
		velocity.y = push.y
	_hitstun = rules.chain_hitstun if link else Knockback.classic_hitstun(damage)
	_set_state(State.HITSTUN, true)
	visual.flash()
	damaged.emit(damage, speed)


## Lo stordimento non si somma e non si ripete finche' dura l'immunita'.
func _receive_stun(attack: AttackData, stop: int) -> void:
	if stun_immunity > 0:
		return
	_release_grab()
	runner.stop()
	_leave_chain()
	velocity.x = 0.0
	hitstop = stop
	_stun = attack.stun_frames
	stun_immunity = STUN_IMMUNITY
	_set_state(State.STUNNED, true)
	visual.flash()
	stunned.emit()


## Chiamato quando un proprio attacco va a segno.
func confirm_hit(attack: AttackData) -> void:
	if rules:
		if _contact_frame < 0:
			_contact_frame = runner.frame
			if is_linking():
				# Senza un seguito il rivale deve tornare libero prima di un nuovo primo colpo.
				var earliest := _contact_frame + 1 + rules.chain_hitstun + rules.chain_break_gap
				runner.extra_recovery = maxi(runner.extra_recovery, earliest - runner.attack.total_frames())
		return
	apply_hitstop(Knockback.hitstop_frames(attack.damage + runner.bonus_damage))


## Un nuovo colpo conserva la durata maggiore, senza sommare i danni.
func poison(ticks: int) -> void:
	if rules == null:
		return
	if poison_left == 0:
		_poison_clock = 0
	poison_left = maxi(poison_left, ticks)


func _tick_poison() -> void:
	if poison_left <= 0:
		return
	poison_left -= 1
	_poison_clock += 1
	if _poison_clock < POISON_PERIOD:
		return
	_poison_clock = 0
	percent += 1.0
	battle.particles.burst(center(), 8, 70.0, POISON_COLOR)


## Regole precedenti: scatta appena si subisce il colpo, senza primo piano.
func _check_rage() -> void:
	if rules == null and GameSession.rage_enabled and not _rage_used and percent >= RAGE_PERCENT:
		_rage_used = true
		rage_left = RAGE_FRAMES
		ability.on_rage()


## Classic, a fine tick e dopo tutti i danni: consuma la Rage e dice se si attiva adesso.
func update_rage() -> bool:
	if rage_left > 0:
		rage_left -= 1
		if rage_left == 0:
			glide_reserve = 0
	var left := hit_points()
	if not GameSession.rage_enabled or _rage_used or left <= 0.0 or left >= stats.max_hp * rules.rage_hp_ratio:
		return false
	_rage_used = true
	rage_left = rules.rage_ticks
	ability.on_rage()
	return true


## Il colpo intercettato non ha effetto: si passa subito alla risposta, rivolti alla fonte.
func start_counter(attacker: Fighter) -> void:
	if attacker.position.x != position.x:
		facing = int(signf(attacker.position.x - position.x))
	runner.start(runner.attack.counter)


# --- Prese ---------------------------------------------------------------

func start_grab(target: Fighter) -> void:
	grab_target = target
	grab_timer = GRAB_HOLD_FRAMES
	velocity = Vector2.ZERO
	target.enter_grab()


func enter_grab() -> void:
	_release_grab()
	runner.stop()
	_leave_chain()
	velocity = Vector2.ZERO
	_set_state(State.GRABBED, true)


func _tick_grab() -> void:
	if grab_target.state != State.GRABBED:
		grab_target = null
		return
	grab_timer -= 1
	if grab_timer > 0:
		return
	var target := grab_target
	var attack := runner.attack
	_release_grab()
	if rules and absf(attack.launch_angle) > 90.0:
		battle.swap_sides(self, target)
	target.receive_hit(attack, facing, runner.bonus_damage)
	if rules == null:
		apply_hitstop(Knockback.hitstop_frames(attack.damage))
	runner.frame = attack.startup + attack.active
	ability.on_hit(attack, target)
	grab_thrown.emit(attack, target)


## Lascia il bersaglio senza danni; per un po' non puo' essere riafferrato.
func _release_grab() -> void:
	if grab_target == null:
		return
	if grab_target.state == State.GRABBED:
		grab_target._set_state(State.IDLE)
	grab_target.grab_immunity = GRAB_IMMUNITY
	grab_target = null


func apply_hitstop(frames: int) -> void:
	hitstop = maxi(hitstop, frames)


func knock_out() -> void:
	_release_grab()
	runner.stop()
	velocity = Vector2.ZERO
	hitstop = 0
	_pending_launch = Vector2.ZERO
	_set_state(State.KO)
	visual.refresh()


# --- Stati ---------------------------------------------------------------

func _tick_ground() -> void:
	if not is_on_floor():
		# Cadere dal bordo consuma il salto da terra.
		jumps_left = mini(jumps_left, stats.max_jumps - 1)
		_set_state(State.AIR)
		_tick_air()
		return
	if _try_dodge() or _try_attack():
		return
	if controls_enabled and _jump_requested():
		_consume_jump()
		_remember_jump(true)
		_set_state(State.JUMP_SQUAT)
		return
	if _try_guard():
		return
	var direction := _move_direction()
	if direction == 0:
		_brake()
		_set_state(State.IDLE)
		return
	if direction != facing and rules == null:
		facing = direction
		_turn_age = 0
	var speed := stats.run_speed * run_factor * ability.run_factor() if input.running else stats.walk_speed
	var rate := stats.acceleration * accel_factor
	if signf(velocity.x) != direction and velocity.x != 0.0:
		rate += stats.deceleration * decel_factor
	velocity.x = move_toward(velocity.x, direction * speed, rate * _delta())
	_set_state(State.RUN if input.running else State.WALK)


func _tick_jump_squat() -> void:
	# L'attacco ha la precedenza sul salto: SU + attacco funziona anche da terra.
	# In Classic vale solo per la mossa alta: gli altri attacchi premuti adesso escono in aria.
	if rules == null and _try_attack():
		return
	if rules and _aimed_up():
		if not _try_attack():
			_set_state(State.IDLE)
		return
	if state_frame < JUMP_SQUAT_FRAMES:
		return
	velocity.y = -stats.jump_force
	_has_jumped = true
	jumps_left = stats.max_jumps - 1
	_set_state(State.AIR)
	jumped.emit()


func _tick_air() -> void:
	if rules and _jump_age <= UP_ATTACK_WINDOW:
		_take_back_jump()
	if _try_attack():
		return
	if controls_enabled and _jump_requested() and jumps_left > 0:
		_consume_jump()
		_remember_jump(false)
		jumps_left -= 1
		velocity.y = -stats.air_jump_force
		_has_jumped = true
		var direction := _move_direction()
		if direction != 0:
			velocity.x = direction * maxf(absf(velocity.x), stats.air_speed * 0.8)
		jumped.emit()
	elif controls_enabled and flight_left > 0 and jumps_left == 0 \
			and _jump_held() and velocity.y > -stats.flight_speed:
		flying = true
		flight_left -= 1
		velocity.y = move_toward(velocity.y, -stats.flight_speed, stats.gravity * 2.0 * _delta())
	elif rules and controls_enabled and glide_left + glide_reserve > 0 and _jump_held() and velocity.y > 0.0:
		# Classic: basta scendere da liberi. La gravita' agisce fino alla velocita' di planata.
		gliding = true
		if glide_left > 0:
			glide_left -= 1
		else:
			glide_reserve -= 1
		velocity.y = minf(velocity.y + stats.gravity * _delta(), stats.glide_fall_speed)
	elif rules == null and controls_enabled and _has_jumped and glide_left > 0 and _jump_held() \
			and velocity.y >= stats.glide_fall_speed:
		gliding = true
		glide_left -= 1
		velocity.y = stats.glide_fall_speed
	_steer_in_air(1.0)


func _tick_attack() -> void:
	if rules:
		_queue_follow_up()
		if _continue_chain() or _continue_special():
			return
	elif _neutral_button >= 0 and runner.frame <= REAIM_FRAMES and input.aim() != Vector2.ZERO:
		var better := _resolve_attack(_neutral_button as AttackData.AttackButton, input.aim())
		if _can_use(better):
			_begin_attack(better, input.aim())
	if runner.advance():
		runner.stop()
		_leave_chain()
		_set_state(State.IDLE if is_on_floor() else State.AIR)
		if rules:
			_tick_free()
		return
	var attack := runner.attack
	if runner.frame == attack.startup:
		_update_charges(attack)
		ability.on_active(attack)
		if attack.sound:
			Sfx.play_stream(attack.sound)
	elif runner.frame == attack.startup + attack.active:
		ability.on_active_end(attack)
	if attack.recoil > 0.0 and runner.frame <= attack.startup:
		# L'ultimo tick prima del colpo e' gia' dello slancio.
		velocity.x = -facing * attack.recoil / (attack.startup - 1) / _delta() if runner.frame < attack.startup else 0.0
	if attack.impulse != Vector2.ZERO:
		var surfaced := attack.burrow_end > attack.burrow_start and runner.frame >= attack.burrow_end
		var holding := attack.hold_impulse and runner.is_active() and not surfaced
		if runner.frame == attack.impulse_frame or holding:
			velocity.x = attack.impulse.x * facing * runner.impulse_scale
			if not (attack.hold_impulse and attack.hold_keeps_fall) \
					or (attack.impulse.y != 0.0 and runner.frame == attack.impulse_frame):
				velocity.y = attack.impulse.y
		elif attack.stop_after_hold and runner.frame == attack.startup + attack.active:
			velocity.x = 0.0
	if runner.is_burrowed():
		if attack.burrow_range != Vector2.ZERO:
			velocity.x = facing * runner.burrow_speed
		elif attack.burrow_speed > 0.0:
			velocity.x = _move_direction() * attack.burrow_speed
		return
	if runner.frame == attack.burrow_end and attack.burrow_end > attack.burrow_start:
		velocity.x = 0.0
	if runner.exit_direction != 0 and runner.is_active():
		velocity.x = runner.exit_direction * 330.0
	elif runner.exit_direction != 0 and runner.frame == attack.startup + attack.active:
		velocity.x = 0.0
	if runner.frame == attack.startup and attack.projectile:
		projectile_requested.emit(attack)
	if is_on_floor():
		if runner.frame > attack.impulse_frame and not (attack.recoil > 0.0 and runner.frame < attack.startup) and not (attack.hold_impulse and runner.is_active()):
			_brake(0.7)
	elif not (attack.hold_impulse and runner.is_active()):
		_steer_in_air(0.7)


func _update_charges(attack: AttackData) -> void:
	if attack.grants_charge:
		charges = mini(charges + 1, stats.max_charges)
		charges_changed.emit()


func _can_use(attack: AttackData, grounded := is_on_floor()) -> bool:
	if attack and attack.grants_charge and charges >= stats.max_charges:
		return false
	return runner.can_start(attack, grounded) and ability.can_use(attack)


func _tick_hitstun() -> void:
	if rules:
		if state_frame > 1:
			velocity.x *= Knockback.CLASSIC_DRAG
		if state_frame >= _hitstun:
			_set_state(State.IDLE if is_on_floor() else State.AIR)
		return
	if is_on_floor():
		_brake(0.5)
	else:
		velocity.x *= HITSTUN_AIR_DRAG
	if state_frame >= _hitstun:
		_set_state(State.IDLE if is_on_floor() else State.AIR)


# --- Attacchi ------------------------------------------------------------

## Priorita': speciale, poi normale. Una sola mossa alla volta.
func _try_attack() -> bool:
	if not controls_enabled:
		return false
	for button: AttackData.AttackButton in [AttackData.AttackButton.SPECIAL, AttackData.AttackButton.NORMAL]:
		var action := &"special" if button == AttackData.AttackButton.SPECIAL else &"normal"
		var pressed := input.is_buffered(action)
		if not pressed and not (button == AttackData.AttackButton.SPECIAL and ability.repeats_special()):
			continue
		var aim := input.aim_at_press(action) if pressed else Vector2.ZERO
		var attack := _resolve_attack(button, aim)
		if not _can_use(attack) and not ability.forces(attack):
			continue
		input.consume(&"normal")
		input.consume(&"special")
		if rules and attack == data.normal_forward and is_on_floor():
			_set_state(State.CHARGE, true)
			return true
		if aim == Vector2.UP:
			input.consume(&"up")
		_neutral_button = button if aim == Vector2.ZERO else -1
		_begin_attack(attack, aim)
		return true
	return false


func _resolve_attack(button: AttackData.AttackButton, aim: Vector2) -> AttackData:
	if rules and button == AttackData.AttackButton.NORMAL and aim == Vector2.DOWN \
			and not is_on_floor() and data.air_down:
		return data.air_down
	return data.get_attack(button, _relative_direction(aim))


func _relative_direction(aim: Vector2) -> AttackData.Direction:
	if aim == Vector2.UP:
		return AttackData.Direction.UP
	if aim == Vector2.DOWN:
		return AttackData.Direction.DOWN
	if aim == Vector2.ZERO:
		return AttackData.Direction.NEUTRAL
	if int(aim.x) != facing or _just_turned():
		return AttackData.Direction.BACK
	return AttackData.Direction.FORWARD


func _just_turned() -> bool:
	return rules == null and is_on_floor() and _turn_age <= TURN_GRACE_FRAMES


func _begin_attack(attack: AttackData, aim: Vector2) -> void:
	# Attacco all'indietro appena dopo essersi girati: si ripristina l'orientamento originale.
	if aim.x != 0.0 and int(aim.x) == facing and _just_turned():
		facing = -facing
	_turn_age = 999
	if aim != Vector2.ZERO:
		_neutral_button = -1
	if aim == Vector2.UP:
		input.consume(&"up")
	invulnerable = 0
	_leave_chain()
	runner.start(attack)
	if rules and attack == data.normal_neutral and is_on_floor() and data.chain_2:
		chain_stage = 1
	ability.on_start(attack)
	_attack_left_ground = not is_on_floor()
	_set_state(State.ATTACK, true)
	attack_started.emit(attack)


# --- Classic -------------------------------------------------------------

## Tick di fermo immagine: i timer non avanzano, si conserva solo la pressione utile alla catena.
func tick_frozen(left: int) -> void:
	input.poll_frozen()
	if state == State.ATTACK:
		_queue_follow_up()
		ability.follow_up()
	hitstop = left
	visual.refresh()
	hitstop = 0


## Fermo immagine del KO: trema il disegno, tutto il resto aspetta.
func tick_ko_hold(left: int) -> void:
	hitstop = left
	visual.refresh()
	hitstop = 0


## Durante il risultato avanza solo la grafica.
func tick_result(age: int) -> void:
	if state != State.KO and is_on_floor() and age > 24 and state != State.IDLE:
		runner.stop()
		_leave_chain()
		_set_state(State.IDLE)
	state_frame += 1
	visual.refresh()


func _face_rival() -> void:
	if battle == null or battle.fighters.size() < 2:
		return
	var rival := battle.fighters[1 - player]
	if rival.is_alive() and rival.position.x != position.x:
		facing = 1 if rival.position.x > position.x else -1


## Fine di una mossa: si puo' agire nello stesso tick.
func _tick_free() -> void:
	_face_rival()
	if is_on_floor():
		_tick_ground()
	else:
		_tick_air()


func _try_dodge() -> bool:
	if rules == null or not GameSession.dodge_enabled or not controls_enabled \
			or dodge_cooldown > 0 or not input.is_buffered(&"dodge"):
		return false
	input.consume(&"dodge")
	_dodge_side = input.horizontal() if input.horizontal() != 0 else -facing
	dodge_cooldown = rules.dodge_cooldown
	_set_state(State.DODGE, true)
	_slide()
	return true


func _tick_dodge() -> void:
	if state_frame >= rules.dodge_duration:
		velocity.x = 0.0
		_set_state(State.IDLE)
		_tick_free()
		return
	_slide()


## La guardia si tiene premuta, solo a terra. Attacco, salto e schivata la interrompono.
func _try_guard() -> bool:
	if rules == null or not controls_enabled or not input.is_held(&"guard"):
		return false
	if state != State.GUARD:
		_fresh_guard = _off_guard >= rules.guard_perfect_rearm
		_set_state(State.GUARD)
	_brake(2.0)
	return true


func _tick_guard() -> void:
	if guard_stun > 0:
		guard_stun -= 1
		velocity.x *= Knockback.CLASSIC_DRAG
		return
	_tick_ground()


func _tick_guard_stamina() -> void:
	_since_block += 1
	_off_guard = 0 if state == State.GUARD else _off_guard + 1
	if state != State.GUARD and _since_block >= rules.guard_rest:
		guard_left = minf(guard_left + rules.guard_refill, rules.guard_stamina)


## La guardia ferma questo colpo. Prese e ruggiti che stordiscono passano sempre.
func guards(attack: AttackData) -> bool:
	return state == State.GUARD and state_frame >= rules.guard_startup and not attack.grab and attack.stun_frames <= 0


## Solo i primi tick di una guardia nuova; durante il colpo parato non conta.
func is_perfect_guard() -> bool:
	return _fresh_guard and guard_stun <= 0 and state_frame < rules.guard_startup + rules.guard_perfect_ticks


## Colpo parato. Restituisce falso se la guardia si e' rotta.
func receive_guarded(attack: AttackData, source_facing: int, bonus_damage := 0.0, link := false) -> bool:
	if is_perfect_guard():
		visual.flash()
		return true
	var damage := attack.damage + bonus_damage
	# Il danno che passa non toglie mai l'ultimo punto vita.
	percent = maxf(percent, minf(percent + damage * rules.guard_chip, stats.max_hp - 1.0))
	guard_left -= damage
	_since_block = 0
	_fresh_guard = false
	velocity.x = CHAIN_PUSH * source_facing if link else \
		absf(Knockback.classic_speed(attack, damage, stats)) * rules.guard_push * source_facing
	if guard_left > 0.0:
		guard_stun = rules.chain_hitstun if link else Knockback.classic_hitstun(damage)
		return true
	guard_left = rules.guard_stamina
	guard_stun = 0
	input.clear_buffer()
	_stun = rules.guard_break_stun
	stun_immunity = STUN_IMMUNITY
	_set_state(State.STUNNED, true)
	visual.flash()
	stunned.emit()
	return false


## Fine di una catena: i due si separano. Se il rivale e' al muro arretra chi ha colpito.
func part_from(rival: Fighter) -> void:
	var side := signf(rival.position.x - position.x)
	var wall := rival.ground_limits.y - rival.half_width() if side > 0.0 else rival.ground_limits.x + rival.half_width()
	if absf(wall - rival.position.x) < WALL_NEAR:
		velocity.x = -side * rules.chain_finish_push * RECOIL_SHARE
	else:
		rival.velocity.x += side * rules.chain_finish_push


## Il proprio colpo ha trovato una parata perfetta: niente seguito e recupero piu' lungo.
func suffer_perfect_guard() -> void:
	runner.extra_recovery += rules.guard_perfect_recoil
	_leave_chain()


func _slide() -> void:
	velocity.x = _dodge_side * rules.dodge_length / rules.dodge_duration / _delta()


## Il verso e la mossa sono gia' decisi: conta solo quando si rilascia l'attacco.
func _tick_charge() -> void:
	_brake()
	if controls_enabled and input.is_held(&"normal") and state_frame < rules.charge_max:
		return
	var ratio := charge_ratio()
	_begin_attack(data.normal_forward, Vector2.ZERO)
	runner.bonus_damage = data.normal_forward.damage * (rules.charge_multiplier - 1.0) * ratio
	runner.extra_recovery = roundi(rules.charge_extra_recovery * ratio)
	ability.on_charge(runner.attack, ratio)


func _leave_chain() -> void:
	chain_stage = 0
	_contact_frame = -1
	_follow_up_queued = false


## Una sola pressione in memoria per colpo, con la verticale tenuta in quell'istante.
func _queue_follow_up() -> void:
	if not is_linking() or not controls_enabled or not input.just_pressed(&"normal"):
		return
	if _contact_frame >= 0 and runner.frame + 1 - _contact_frame > rules.chain_window:
		return
	if _aimed_up():
		input.consume(&"up") # Mira del finale, non un salto.
	if not _follow_up_queued:
		_follow_up_queued = true
		_follow_up_aim = int(input.aim_at_press(&"normal").y)
	input.consume(&"normal")


## Il seguito parte soltanto dopo un impatto valido.
func _continue_chain() -> bool:
	if not _follow_up_queued or not is_linking() or _contact_frame < 0 or not is_on_floor():
		return false
	var next := data.chain_2
	var stage := chain_stage + 1
	if stage == 3:
		next = data.chain_3
		if _follow_up_aim != 0:
			next = data.normal_up if _follow_up_aim < 0 else data.normal_down
	position.x += facing * rules.chain_advance
	velocity.x = 0.0
	_begin_attack(next, Vector2.ZERO)
	chain_stage = stage
	if data.body_boxes.is_empty():
		runner.chain_area = _chain_reach(next)
	return true


## Il colpo in corso e' andato a segno da pochi tick: si puo' ancora concatenare.
func in_contact_window() -> bool:
	return rules != null and _contact_frame >= 0 and runner.frame + 1 - _contact_frame <= rules.chain_window


## Seguito speciale deciso dall'abilita', che stabilisce anche quando puo' partire e il passo di raccordo.
func _continue_special() -> bool:
	var next := ability.follow_up()
	if next == null or not controls_enabled or not ability.follow_up_ready(next):
		return false
	input.consume(&"special")
	position.x += facing * ability.follow_up_step()
	velocity.x = 0.0
	_begin_attack(next, Vector2.ZERO)
	return true


## Portata minima verso il rivale per i seguiti, alla quota del colpo.
func _chain_reach(attack: AttackData) -> Rect2:
	var reach := rules.chain_min_reach
	if attack == data.normal_up:
		return Rect2(0, -68, reach, 53)
	if attack == data.normal_down:
		return Rect2(0, -13, reach, 13)
	return Rect2(0, -stats.hurtbox_size.y - 4.0, reach, stats.hurtbox_size.y + 4.0)


## Inizio dello scavo, dopo che entrambi si sono mossi: il tragitto si decide una volta e non insegue.
func aim_burrow(rival: Fighter) -> void:
	if not is_burrowed() or runner.attack.burrow_range == Vector2.ZERO or runner.burrow_speed > 0.0 \
			or runner.frame != runner.attack.burrow_start:
		return
	var beyond := (rival.position.x - position.x) * facing + 2.0 \
		+ front_room() + rival.front_room()
	var length := clampf(beyond, runner.attack.burrow_range.x, runner.attack.burrow_range.y)
	var pace := length / (runner.attack.burrow_end - runner.attack.burrow_start)
	runner.burrow_speed = pace / _delta()
	position.x += facing * pace
	keep_inside()


## Meta' del corpo solido.
func half_width() -> float:
	return stats.hurtbox_size.x * 0.5


## Spazio davanti ai piedi: corpo solido piu' una parte del muso disegnato.
func front_room() -> float:
	return half_width() + (maxf(data.front - half_width(), 0.0) * rules.front_share if rules else 0.0)


## Sta portando un colpo con il corpo: dall'avvio alla fine dei tick attivi puo' affondare sul rivale.
func is_striking() -> bool:
	return state == State.ATTACK and runner.attack.has_hitbox() and runner.frame < runner.attack.startup + runner.attack.active


## Affondo: a contatto di muso, i pixel di questo tick che servono perche' il colpo arrivi, e non oltre i corpi.
func lunge_step(rival: Fighter) -> float:
	if rules.front_share <= 0.0 or not is_striking() or is_burrowed() \
			or runner.frame > runner.attack.startup or not is_on_floor() or not rival.is_on_floor():
		return 0.0
	var away := (rival.position.x - position.x) * facing
	if away <= 0.0 or away > front_room() + rival.front_room() + LUNGE_MARGIN:
		return 0.0
	var boxes := rival.hurtboxes()
	for step in range(0, ceili(maxf(away - half_width() - rival.half_width(), 0.0)) + 1):
		var origin := position + Vector2(step * facing, 0)
		if boxes.any(func(box: Rect2) -> bool: return runner.overlaps(origin, facing, box)):
			return 0.0 if step == 0 else float(step + 1) * facing / (runner.attack.startup - runner.frame + 1)
	return 0.0


## Senza mosse, colpi o prese in corso.
func is_free() -> bool:
	return state in [State.IDLE, State.WALK, State.RUN, State.JUMP_SQUAT, State.AIR, State.LAND]


## Muri laterali: il corpo resta dentro il terreno e perde la spinta verso l'esterno.
func keep_inside() -> void:
	var half := stats.hurtbox_size.x * 0.5
	var low := ground_limits.x + half
	var high := ground_limits.y - half
	if position.x < low:
		position.x = low
		velocity.x = maxf(velocity.x, 0.0)
	elif position.x > high:
		position.x = high
		velocity.x = minf(velocity.x, 0.0)


# --- Movimento -----------------------------------------------------------

func _move() -> void:
	if ability.hold_altitude():
		gliding = true
		velocity.y = 0.0
	var gravity_scale := 1.0
	if state == State.ATTACK:
		gravity_scale = runner.attack.gravity_scale
		if runner.is_active():
			gravity_scale *= runner.attack.active_gravity_scale
		# A terra la gravita' resta: senza, si perderebbe il contatto e il recovery verrebbe saltato.
		if runner.attack.hold_impulse and runner.is_active() and not is_on_floor() \
				and not runner.attack.hold_keeps_fall:
			gravity_scale = 0.0
	if not flying and not gliding:
		var diving := state == State.ATTACK and velocity.y > stats.max_fall_speed
		var launched := state == State.HITSTUN and velocity.y > stats.max_fall_speed
		if not diving and not launched:
			velocity.y = minf(velocity.y + stats.gravity * gravity_scale * _delta(),
				stats.max_fall_speed)
	if state == State.ATTACK and runner.is_active() and runner.attack.active_fall_limit > 0.0:
		velocity.y = minf(velocity.y, runner.attack.active_fall_limit)
	var was_on_floor := is_on_floor()
	var impact := velocity
	if is_burrowed():
		# Lo scavo non supera mai il bordo: si limita la velocita' prima di muoversi.
		var low := ground_limits.x + BURROW_MARGIN - position.x
		var high := ground_limits.y - BURROW_MARGIN - position.x
		velocity.x = clampf(velocity.x * _delta(), minf(low, 0.0), maxf(high, 0.0)) / _delta()
	move_and_slide()
	if not is_on_floor():
		if state == State.ATTACK:
			_attack_left_ground = true
	elif not was_on_floor:
		_on_touchdown(impact)
	elif state == State.AIR:
		_set_state(State.IDLE)


func _on_touchdown(impact: Vector2) -> void:
	_restore_air_options()
	match state:
		State.HITSTUN when rules != null:
			# Nessun rimbalzo: resta stordito in piedi per i tick che mancano.
			velocity.y = 0.0
		State.ATTACK when rules != null:
			# Toccando terra si chiude il colpo aereo e resta il recupero, una sola volta.
			# Proiettili e mosse senza area offensiva proseguono.
			if _attack_left_ground and runner.attack.has_hitbox():
				_attack_left_ground = false
				runner.frame = maxi(runner.frame, runner.attack.startup + runner.attack.active)
				velocity.x = 0.0
		State.HITSTUN:
			if impact.y > BOUNCE_SPEED:
				velocity = Vector2(impact.x * 0.7, -impact.y * 0.45)
				return
			runner.stop()
			_land(KNOCKDOWN_FRAMES)
		State.ATTACK:
			if runner.attack.landing_continues:
				pass
			elif _attack_left_ground and runner.attack.landing_keeps_recovery:
				runner.frame = maxi(runner.frame, runner.attack.startup + runner.attack.active)
				velocity.x = 0.0
			elif _attack_left_ground:
				var lag := runner.attack.landing_lag
				runner.stop()
				_land(lag)
		_:
			_land(LAND_FRAMES)


func _land(lag: int) -> void:
	_lag_frames = lag
	_set_state(State.LAND, true)
	landed.emit()


func _brake(factor := 1.0) -> void:
	velocity.x = move_toward(velocity.x, 0.0, stats.deceleration * decel_factor * factor * _delta())


func _steer_in_air(factor: float) -> void:
	var direction := _move_direction()
	var rate := stats.acceleration * stats.air_control * factor * _delta()
	if direction != 0:
		# Chi e' gia' piu' veloce del limite (corsa, lancio) non viene frenato di colpo.
		if signf(velocity.x) == direction and absf(velocity.x) > stats.air_speed:
			rate *= 0.25
		velocity.x = move_toward(velocity.x, direction * stats.air_speed, rate)
	else:
		velocity.x = move_toward(velocity.x, 0.0, rate * 0.3)


func _jump_requested() -> bool:
	if rules and _aimed_up():
		# Mossa alta che adesso non puo' partire, per esempio in ricarica: non diventa un salto.
		input.consume(&"up")
	return input.is_buffered(&"up")


## Attacco appena premuto con "su" tenuto, non ancora partito. Null se non c'e'.
func _aimed_up() -> AttackData:
	if controls_enabled:
		for button: AttackData.AttackButton in [AttackData.AttackButton.SPECIAL, AttackData.AttackButton.NORMAL]:
			var action := &"special" if button == AttackData.AttackButton.SPECIAL else &"normal"
			if input.is_buffered(action) and input.aim_at_press(action) == Vector2.UP:
				return data.get_attack(button, AttackData.Direction.UP)
	return null


func _remember_jump(from_ground: bool) -> void:
	_jump_age = 0
	_jump_from_ground = from_ground
	_jump_height = position.y
	_speed_before_jump = velocity


## "Su" e attacco non arrivano mai nello stesso tick: se l'attacco segue da vicino il salto non c'e' stato.
## Da terra si torna a terra, in aria si riprende la caduta di prima con il salto ancora da spendere.
func _take_back_jump() -> void:
	var attack := _aimed_up()
	if attack == null or not _can_use(attack, _jump_from_ground):
		return
	if _jump_from_ground:
		visual.settle(_jump_height - position.y)
		position.y = _jump_height
		velocity.y = 0.0
		apply_floor_snap()
		_restore_air_options()
	else:
		velocity.y = minf(_speed_before_jump.y + stats.gravity * _jump_age * _delta(), stats.max_fall_speed)
		jumps_left += 1
	_jump_age = 999


func _jump_held() -> bool:
	return input.is_held(&"up")


func _consume_jump() -> void:
	input.consume(&"up")


func _move_direction() -> int:
	return input.horizontal() if controls_enabled else 0


func _restore_air_options() -> void:
	# In aria il salto da terra e' gia' perso; toccando terra il salto lo ripristina comunque.
	jumps_left = maxi(stats.max_jumps - 1, 0)
	flight_left = stats.flight_frames
	glide_left = stats.glide_frames
	_has_jumped = false
	runner.reset_air_uses()


func _set_state(new_state: State, restart := false) -> void:
	if state != new_state or restart:
		state = new_state
		state_frame = 0


func _delta() -> float:
	return 1.0 / Engine.physics_ticks_per_second
