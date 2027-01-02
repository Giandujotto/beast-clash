class_name FighterVisual
extends AnimatedSprite2D
## Sceglie il fotogramma da mostrare leggendo lo stato del Fighter. Non influenza mai il gameplay.

const FLASH_FRAMES := 4
## Dopo questi frame la creatura eliminata scompare.
const COLLAPSE_TICKS := 20.0
const COLLAPSE_SLIDE := 14.0
const COLLAPSE_DEPTH := 13.0
## Pixel per tick con cui il disegno torna a terra dopo un salto annullato.
const SETTLE_SPEED := 4.0
## Velocita' (frame di gioco per fotogramma) delle animazioni cicliche.
const LOOP_SPEED := {&"idle": 12, &"walk": 7, &"run": 5, &"jump": 6, &"fall": 8,
	&"hurt": 6, &"tumble": 4, &"land": 3, &"ko": 5, &"victory": 10, &"stun": 8}
const CHARGE_COLOR := Color(1.0, 0.8, 0.35)
const SINK_SPEED := 12.0
const SINK_DEPTH := 73.0
const TUMBLE_SPEED := 260.0
const MODELS := "res://creatures/%s/art/base.png"
const MODEL_OFFSET := Vector2(0, -41)

var _fighter: Fighter
var _flash := 0
var _settling := 0.0
var _travelled := 0.0
## Posa statica di prova mostrata al posto del disegno animato, che intanto continua ad aggiornarsi.
var _model: Sprite2D
var _last_x := 0.0
## Tick dall'ultimo contatto con il suolo, per finire la clip di atterraggio.
var _since_landing := 999
## Disegni e scie per livello, con la scia sopra il corpo.
var _levels: Array[SpriteFrames] = []
var _trails: Array[SpriteFrames] = []
var _trail: Sprite2D
var _rage_breath_canvas: Node2D


func setup(fighter: Fighter) -> void:
	_fighter = fighter
	sprite_frames = fighter.data.shown_frames()
	centered = false
	stop()
	material = material.duplicate()
	for path in fighter.data.level_frames:
		_levels.append(load(path))
	for path in fighter.data.level_effects:
		_trails.append(load(path))
	if _trails:
		_trail = Sprite2D.new()
		_trail.centered = false
		_trail.material = material.duplicate()
		add_child(_trail)
	if fighter.data.rage_breath:
		_rage_breath_canvas = Node2D.new()
		_rage_breath_canvas.name = "RageBreath"
		_rage_breath_canvas.visible = false
		add_child(_rage_breath_canvas)
		_rage_breath_canvas.draw.connect(_draw_rage_breath)


## Colora la seconda creatura quando i giocatori scelgono la stessa.
func set_alternate_palette(enabled: bool) -> void:
	var shift := 0.45 if enabled else 0.0
	(material as ShaderMaterial).set_shader_parameter(&"hue_shift", shift)
	if _trail:
		(_trail.material as ShaderMaterial).set_shader_parameter(&"hue_shift", shift)


func flash() -> void:
	_flash = FLASH_FRAMES


## I piedi sono gia' a terra: il disegno scende da questa altezza in pochi tick invece di scattare.
func settle(height: float) -> void:
	_settling = height


func refresh() -> void:
	if _fighter == null or _fighter.data == null:
		return
	_track_stride()
	_since_landing = _fighter.state_frame if _fighter.state == Fighter.State.LAND else _since_landing + 1
	# Con il set completo chi scava affonda nel terreno invece di sparire.
	var sinking := _fighter.is_burrowed() and _fighter.data.detailed_motion
	visible = sinking or not _fighter.is_burrowed()
	flip_h = _fighter.shown_side() < 0
	var level := _fighter.ability.art_level()
	if _levels and sprite_frames != _levels[level]:
		sprite_frames = _levels[level]
	var width := _show_frame()
	var origin := _fighter.data.origin_for(animation)
	offset = Vector2(origin.x - width if flip_h else -origin.x, -origin.y)
	if sinking:
		offset.y += minf(SINK_DEPTH, SINK_SPEED * (_fighter.runner.frame - _fighter.runner.attack.burrow_start + 1))
	# Chi ha una sola posa crolla: scivola indietro e si accascia, con le zampe sotto il corpo.
	var collapse := _collapse()
	offset.y += roundf(COLLAPSE_DEPTH * collapse * collapse)
	(material as ShaderMaterial).set_shader_parameter(&"clip_below_feet", sinking or collapse > 0.0)
	if _trail:
		_trail.texture = _trails[level].get_frame_texture(animation, frame)
		_trail.offset = offset
		_trail.flip_h = flip_h
	# Tremolio durante l'hitstop di chi e' stato colpito.
	var shaking := _fighter.hitstop > 0 and _fighter.state in [Fighter.State.HITSTUN, Fighter.State.KO]
	position = _static_motion() if _fighter.data.static_pose else Vector2.ZERO
	position.y -= roundf(_settling)
	_settling = move_toward(_settling, 0.0, SETTLE_SPEED)
	if _fighter.state == Fighter.State.GUARD:
		position.x -= (5.0 if _fighter.guard_stun > 0 else 2.0) * _fighter.facing
	if shaking:
		# Piu' lungo e' il fermo, piu' ampio parte il tremolio; poi si smorza.
		var swing := clampf(ceilf(_fighter.hitstop * 0.5), 2.0, 4.0)
		position.x += swing if _fighter.hitstop % 2 == 0 else -swing
	_flash = maxi(_flash - 1, 0)
	(material as ShaderMaterial).set_shader_parameter(&"flash", 1.0 if _flash > 0 else 0.0)
	@warning_ignore("integer_division")
	modulate = _fighter.ability.tint().lerp(CHARGE_COLOR, _fighter.charge_ratio()).darkened(0.35 * collapse)
	modulate.a = 0.45 if _fighter.is_evading() else 1.0
	_update_model()
	refresh_rage_breath()


## Separato da refresh(): Battle lo richiama anche dopo avere aggiornato il timer
## della Rage, senza far avanzare una seconda volta la posa, il tremolio o la camminata.
func refresh_rage_breath() -> void:
	if _rage_breath_canvas == null:
		return
	_rage_breath_canvas.visible = visible and _fighter.rage_left > 0 \
		and _fighter.controls_enabled and _fighter.state != Fighter.State.KO \
		and not _fighter.is_burrowed()
	if _rage_breath_canvas.visible:
		_rage_breath_canvas.queue_redraw()


func _draw_rage_breath() -> void:
	if not _rage_breath_canvas.visible:
		return
	var texture := sprite_frames.get_frame_texture(animation, frame)
	_fighter.data.rage_breath.draw_pose(_rage_breath_canvas, texture,
		_fighter.data.origin_for(animation), -1 if flip_h else 1, -_fighter.rage_left)


## Avanzamento del crollo dopo il KO, da 0 a 1; sempre 0 per chi ha l'animazione.
func _collapse() -> float:
	if not _fighter.data.static_pose or _fighter.state != Fighter.State.KO:
		return 0.0
	return minf(_fighter.state_frame / COLLAPSE_TICKS, 1.0)


## Spostamenti a pixel interi per le creature con una sola posa. Solo visivi.
func _static_motion() -> Vector2:
	match _fighter.state:
		Fighter.State.KO:
			var fall := _collapse()
			return Vector2(-roundf(COLLAPSE_SLIDE * fall * (2.0 - fall)) * _fighter.facing, 0)
		Fighter.State.CHARGE:
			# Si raccoglie sempre di piu', poi trema a piena carica.
			var ratio := _fighter.charge_ratio()
			var tremble := float(_fighter.state_frame % 4 / 2) if ratio >= 0.9 else 0.0
			return Vector2(-roundf(2.0 + 4.0 * ratio) * _fighter.facing + tremble, 0)
		Fighter.State.WALK:
			return Vector2(0, -float(posmod(floori(_travelled / 8.0), 2)))
		Fighter.State.RUN:
			return Vector2(0, -2.0 * posmod(floori(_travelled / 13.0), 2))
		Fighter.State.ATTACK:
			var attack := _fighter.runner.attack
			var at := _fighter.runner.frame
			# Si raccoglie, scatta nel verso del colpo e torna.
			var reach := 8.0
			if at < attack.startup:
				reach = -4.0 * at / attack.startup
			elif at >= attack.startup + attack.active:
				reach *= 1.0 - minf(float(at - attack.startup - attack.active) / maxi(attack.recovery, 1), 1.0)
			var move := String(attack.animation)
			if attack.slot == &"air_down":
				return Vector2(reach * 0.5 * _fighter.facing, maxf(reach, 0.0)).round()
			if move.ends_with("up"):
				return Vector2(0, -maxf(reach, 0.0)).round()
			return Vector2(reach * _fighter.facing * (-1 if move.ends_with("backward") else 1), 0).round()
	return Vector2.ZERO


## Vero se per questa creatura esiste una posa di prova.
func has_model() -> bool:
	return ResourceLoader.exists(MODELS % _fighter.data.id)


func _update_model() -> void:
	if not GameSession.test_models or not has_model():
		if _model:
			_model.queue_free()
			_model = null
		return
	if _model == null:
		_model = Sprite2D.new()
		_model.texture = load(MODELS % _fighter.data.id)
		_model.offset = MODEL_OFFSET
		_model.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_model.material = material
		_fighter.add_child(_model)
	_model.visible = visible and not _fighter.is_burrowed()
	_model.flip_h = flip_h
	_model.modulate = modulate
	_model.position = _fighter.position.round() - _fighter.position + position
	# Si nasconde solo il disegno animato: refresh() ne ricalcola la visibilita' a ogni tick.
	visible = false


## Posizione della bocca nell'arena, specchiata una sola volta.
func mouth() -> Vector2:
	var sockets: PackedVector2Array = _fighter.data.mouth_sockets.get(animation, PackedVector2Array())
	if sockets.is_empty():
		return _fighter.center()
	var local := sockets[mini(frame, sockets.size() - 1)]
	return _fighter.position + Vector2(local.x * _fighter.shown_side(), local.y)


## Pixel percorsi nel verso dello sguardo da quando si cammina o corre.
func _track_stride() -> void:
	var moved := (_fighter.position.x - _last_x) * _fighter.facing
	_last_x = _fighter.position.x
	if _fighter.state not in [Fighter.State.WALK, Fighter.State.RUN]:
		_travelled = 0.0
	elif absf(moved) < 12.0: # Oltre e' un riposizionamento, non un passo.
		_travelled += moved


## Durata complessiva in tick di "amount" pose a partire da "first".
func _ticks(anim: StringName, first: int, amount: int) -> int:
	var total := 0
	for i in range(first, first + amount):
		total += roundi(sprite_frames.get_frame_duration(anim, i))
	return total


## Prima posa, tra "first" e "first + amount", la cui durata cumulativa supera "tick".
func _pose_at(anim: StringName, first: int, amount: int, tick: int) -> int:
	for i in amount:
		tick -= roundi(sprite_frames.get_frame_duration(anim, first + i))
		if tick < 0:
			return first + i
	return first + amount - 1


func _timed_frame(anim: StringName, count: int) -> int:
	var total := _ticks(anim, 0, count)
	var tick := _fighter.state_frame
	if _fighter.data.detailed_motion:
		if anim == _fighter.data.clip(&"land"):
			return _pose_at(anim, 0, count, _since_landing)
		if _fighter.state == Fighter.State.AIR and anim != &"glide":
			# Ogni tick la gravita' toglie la stessa velocita': da questa si ricava il punto della clip.
			var from := _fighter.stats.jump_force if _fighter.velocity.y < 0.0 else 0.0
			var gained := (_fighter.velocity.y + from) / (_fighter.stats.gravity / Engine.physics_ticks_per_second)
			return _pose_at(anim, 0, count, maxi(int(gained), 0))
	match _fighter.state:
		Fighter.State.JUMP_SQUAT:
			return 0
		Fighter.State.AIR:
			if anim == _fighter.data.clip(&"jump"):
				tick += _ticks(anim, 0, 1) # La prima posa e' gia' stata usata per lo slancio.
	if _fighter.data.stride.has(anim):
		tick = int(fposmod(_travelled / _fighter.data.stride[anim], 1.0) * total)
	elif sprite_frames.get_animation_loop(anim):
		tick %= total
	return _pose_at(anim, 0, count, tick)


## Imposta animazione e fotogramma; restituisce la larghezza del fotogramma.
func _show_frame() -> float:
	var anim := _fighter.data.clip(_animation_for_state())
	if not sprite_frames.has_animation(anim):
		anim = &"hurt" if anim == &"stun" else &"idle"
	var count := sprite_frames.get_frame_count(anim)
	var index := 0
	if _fighter.state == Fighter.State.ATTACK:
		index = _attack_frame(count)
	elif _fighter.state == Fighter.State.CHARGE and anim != &"charge":
		index = mini(int(_fighter.charge_ratio() * 2.0), maxi(count / 3 - 1, 0))
	elif _fighter.state == Fighter.State.GUARD:
		index = 0 # Ferma e raccolta dietro lo scudo.
	elif anim == &"idle" and _fighter.data.idle_set:
		@warning_ignore("integer_division")
		index = _fighter.state_frame / _fighter.data.idle_ticks() % count
	elif _fighter.data.timed_frames:
		index = _timed_frame(anim, count)
	else:
		@warning_ignore("integer_division")
		index = _fighter.state_frame / int(LOOP_SPEED.get(anim, 6))
		index = index % count if sprite_frames.get_animation_loop(anim) else mini(index, count - 1)
	animation = anim
	frame = index
	var texture := sprite_frames.get_frame_texture(anim, index)
	return texture.get_width() if texture else 0.0


## Distribuisce i fotogrammi tra startup, active e recovery: l'animazione segue sempre i
## frame data, anche quando si ribilancia la mossa.
func _attack_frame(count: int) -> int:
	var attack := _fighter.runner.attack
	var at := _fighter.ability.shown_tick(_fighter.runner.frame)
	@warning_ignore("integer_division")
	var third := maxi(count / 3, 1)
	var sprites := attack.phase_sprites if attack.phase_sprites != Vector2i.ZERO \
		else Vector2i(third, third)
	var active_end := attack.startup + attack.active
	if at < attack.startup:
		# Uno scavo prima del colpo nasconde la creatura: i fotogrammi servono solo fino a li'.
		var visible_startup := attack.startup
		if attack.burrow_end > attack.burrow_start and not _fighter.data.detailed_motion:
			visible_startup = mini(attack.startup, attack.burrow_start)
		return _sprite_at(0, sprites.x, float(at) / maxi(visible_startup, 1), count)
	if at < active_end:
		return _sprite_at(sprites.x, sprites.y, float(at - attack.startup) / attack.active, count)
	var used := sprites.x + sprites.y
	return _sprite_at(used, count - used, float(at - active_end) / maxi(attack.recovery, 1), count)


func _sprite_at(first: int, amount: int, progress: float, count: int) -> int:
	if _fighter.data.timed_frames and amount > 0:
		var anim := _fighter.data.clip(_fighter.runner.attack.animation)
		return _pose_at(anim, first, amount, int(progress * _ticks(anim, first, amount) + 0.001))
	return clampi(first + clampi(int(progress * amount), 0, maxi(amount - 1, 0)), 0, count - 1)


func _animation_for_state() -> StringName:
	if _fighter.celebrating and _fighter.is_on_floor() and _fighter.state == Fighter.State.IDLE:
		return &"victory"
	if _fighter.data.detailed_motion:
		if _fighter.state == Fighter.State.IDLE and _since_landing < _ticks(&"land", 0, sprite_frames.get_frame_count(&"land")):
			return &"land"
		if _fighter.state == Fighter.State.RUN and _fighter.velocity.x * _fighter.facing < 0.0:
			return &"walk"
	match _fighter.state:
		Fighter.State.WALK:
			return &"walk"
		Fighter.State.RUN:
			return &"run"
		Fighter.State.JUMP_SQUAT:
			return &"jump" if _fighter.data.timed_frames else &"land"
		Fighter.State.LAND:
			return &"land"
		Fighter.State.AIR:
			if _fighter.gliding and sprite_frames.has_animation(_fighter.data.clip(&"glide")):
				return &"glide"
			return &"jump" if _fighter.velocity.y < 0.0 or _fighter.flying else &"fall"
		Fighter.State.ATTACK:
			# Una clip con il nome della mossa (chain_2, air_down...) ha la precedenza sulla posa provvisoria.
			if _fighter.runner.exit_direction != 0:
				return &"dig_charge"
			var slot := _fighter.runner.attack.slot
			return slot if sprite_frames.has_animation(_fighter.data.clip(slot)) else _fighter.runner.attack.animation
		Fighter.State.CHARGE:
			return &"charge" if sprite_frames.has_animation(_fighter.data.clip(&"charge")) \
				else _fighter.data.normal_forward.animation
		Fighter.State.DODGE:
			return &"dodge" if sprite_frames.has_animation(_fighter.data.clip(&"dodge")) else &"run"
		Fighter.State.HITSTUN:
			return &"tumble" if _fighter.velocity.length() > TUMBLE_SPEED else &"hurt"
		Fighter.State.GRABBED:
			return &"hurt"
		Fighter.State.STUNNED:
			return &"stun"
		Fighter.State.KO:
			return &"ko"
	return &"idle"
