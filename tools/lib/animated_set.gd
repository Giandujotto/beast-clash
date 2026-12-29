extends RefCounted
## Collega a una creatura il set animato completo di creatures/<id>/art/ (atlante, clip con durate in tick).
## Le opzioni sono nella voce "set" del data.json: frames, levels ed effects (versioni per livello), anchors (zone
## del corpo per posa), shot (aspetto dei proiettili), sounds (mossa -> file in assets/sounds), face (riquadro
## del ritratto nell'atlante, oppure nell'immagine "portrait").

const Files := preload("res://tools/lib/creature_files.gd")
const SOUNDS := "res://assets/sounds/"
const SLOTS := ["normal_neutral", "normal_up", "normal_down", "normal_forward", "normal_back", "chain_2", "chain_3",
	"air_down", "special_neutral", "special_up", "special_down", "special_forward", "special_back"]


## Restituisce quante mosse hanno tempi diversi dalla loro clip.
static func dress(creature: CreatureData, look: Dictionary) -> int:
	var root := Files.folder(creature.id)
	var folder := root + "art/"
	var clips: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder + "clips.json"))
	var failed := 0
	creature.sprite_frames = load(folder + look.frames)
	creature.sprite_origin = Vector2(96, 105)
	creature.animation_names = {&"hurt": &"hit", &"tumble": &"hit", &"stun": &"hit", &"victory": &"win"} \
		as Dictionary[StringName, StringName]
	creature.timed_frames = true
	creature.detailed_motion = true
	# Pixel percorsi in un ciclo alla velocita' piena.
	creature.stride = {&"walk": creature.stats.walk_speed * clips.walk.ticks / 60.0,
		&"run": creature.stats.run_speed * clips.run.ticks / 60.0} as Dictionary[StringName, float]
	creature.mouth_sockets = {} as Dictionary[StringName, PackedVector2Array]
	var in_folder := func(file: String) -> String: return folder + file
	creature.level_frames = PackedStringArray(look.get("levels", []).map(in_folder))
	creature.level_effects = PackedStringArray(look.get("effects", []).map(in_folder))
	var poses: Dictionary[StringName, PackedVector4Array] = {}
	if look.has("anchors"):
		poses = _pose_boxes(clips, folder + look.anchors)
	creature.pose_boxes = poses
	creature.static_pose = false
	creature.placeholder_art = false
	creature.idle_set = null # Le 16 celle dell'attesa sono gia' nell'atlante.
	if look.has("face"):
		var face := AtlasTexture.new()
		face.atlas = load(root + look.portrait if look.has("portrait") else folder + "atlas.png")
		face.region = Rect2(look.face[0], look.face[1], look.face[2], look.face[3])
		creature.portrait = face
	for slot: String in SLOTS:
		var attack: AttackData = creature.get(slot)
		attack.animation = attack.slot
		attack.phase_sprites = _phases(clips[attack.slot].frames, attack)
		if attack.phase_sprites == Vector2i.ZERO:
			printerr("%s: tempi diversi dalla clip %s" % [creature.id, attack.slot])
			failed += 1
		# Gli effetti li disegna DetailedAbility; resta solo l'aspetto dei proiettili.
		attack.effect = AttackData.Effect[String(look.shot).to_upper()] if attack.projectile else AttackData.Effect.NONE
		attack.effect_strip = null
		attack.effect_columns = 1
		attack.effect_ticks = 3
		attack.effect_offset = Vector2.ZERO
		attack.effect_at_mouth = false
		attack.effect_linger = 0
		attack.sound = load(SOUNDS + look.sounds[slot]) if look.get("sounds", {}).has(slot) else null
		attack.hit_sound = load(SOUNDS + "impact.wav") if attack.damage > 0.0 else null
		if attack.counter:
			# La risposta ha una clip propria, con gli stessi suoni di un colpo.
			var answer := attack.counter
			answer.animation = answer.slot
			answer.phase_sprites = _phases(clips[answer.slot].frames, answer) if clips.has(answer.slot) else attack.phase_sprites
			answer.effect = AttackData.Effect.NONE
			answer.hit_sound = attack.hit_sound
			if answer.phase_sprites == Vector2i.ZERO:
				printerr("%s: tempi diversi dalla clip %s" % [creature.id, answer.slot])
				failed += 1
	return failed


## Tre zone vulnerabili per posa; nei dati sono [sinistra, destra, basso, alto] per cella dell'atlante.
static func _pose_boxes(clips: Dictionary, path: String) -> Dictionary[StringName, PackedVector4Array]:
	var anchors: Array = JSON.parse_string(FileAccess.get_file_as_string(path))
	var result: Dictionary[StringName, PackedVector4Array] = {}
	for clip: String in clips:
		var boxes := PackedVector4Array()
		for pose: Array in clips[clip].frames:
			for box: Array in anchors[int(pose[0])].body_boxes:
				boxes.append(Vector4(box[0], -box[3], box[1] - box[0], box[3] - box[2]))
		result[StringName(clip)] = boxes
	return result


## Quante pose coprono avvio e colpo; zero se i confini non coincidono con quelli della mossa.
static func _phases(frames: Array, attack: AttackData) -> Vector2i:
	var result := Vector2i.ZERO
	var time := 0
	for i in frames.size():
		time += int(frames[i][1])
		if time == attack.startup:
			result.x = i + 1
		elif time == attack.startup + attack.active:
			result.y = i + 1 - result.x
	return result if result.x > 0 and result.y > 0 and time == attack.total_frames() else Vector2i.ZERO
