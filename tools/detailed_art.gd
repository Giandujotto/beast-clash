extends SceneTree
## Collega il set animato completo (atlante, clip con durate in tick) ai lottatori elencati in FIGHTERS.
## Uso (dopo --import e import_roster.gd): godot --headless --script res://tools/detailed_art.gd

const SLOTS := ["normal_neutral", "normal_up", "normal_down", "normal_forward", "normal_back", "chain_2", "chain_3",
	"air_down", "special_neutral", "special_up", "special_down", "special_forward", "special_back"]
const FLAME := "res://bc_beta/flame.wav"
const SAND := "res://bc_beta/sand.wav"
const SPARK := "res://bc_beta/spark.wav"
const FIGHTERS := {
	"ember_wing": {"creature": "res://resources/creatures/ember_wing.tres", "folder": "res://bc_beta/ember_wing/",
		"frames": "frames.tres", "portrait": "res://Pyrax/portrait.png", "face": Rect2(23, 14, 36, 36), "shot": AttackData.Effect.FLAME,
		"sounds": {"special_neutral": FLAME, "special_down": FLAME, "special_back": FLAME}},
	"dune_titan": {"creature": "res://creatures/dune_titan/creature.tres", "folder": "res://bc_beta/dune_titan/",
		"frames": "frames.tres", "face": Rect2(117, 686, 36, 36),
		"sounds": {"special_neutral": "res://bc_beta/rumble.wav", "special_forward": SAND, "special_down": SAND,
			"normal_down": SAND, "special_back": SAND}},
	# Le speciali offensive suonano solo con energia: ci pensa charge_ability.gd.
	"storm_fang": {"creature": "res://resources/creatures/storm_fang.tres", "folder": "res://bc_beta/storm_fang/",
		"frames": "frames.tres", "face": Rect2(120, 701, 36, 36), "sounds": {"special_neutral": SPARK}},
	"savage_rex": {"creature": "res://resources/creatures/savage_rex.tres", "folder": "res://savage_rex/",
		"frames": "SavageRex.tres", "shot": AttackData.Effect.ROCK, "sounds": {"special_neutral": "res://savage_rex/roar.wav"}},
	# Ritratto 36x36 in assets/creatures; con la lama calda le speciali suonano da temper_ability.gd.
	"inferno_blade": {"creature": "res://resources/creatures/inferno_blade.tres", "folder": "res://bc_beta/inferno_blade/",
		"frames": "frames.tres", "levels": ["frames.tres", "frames_1.tres", "frames_2.tres"],
		"effects": ["fx.tres", "fx_1.tres", "fx_2.tres"], "anchors": "anchors.json", "sounds": {}},
	"shadow_razor": {"creature": "res://resources/creatures/shadow_razor.tres", "folder": "res://bc_beta/shadow_razor/",
		"frames": "frames.tres", "anchors": "anchors.json", "shot": AttackData.Effect.QUILL,
		"sounds": {"special_down": "res://bc_beta/rumble.wav"}},
}


func _initialize() -> void:
	var failed := 0
	for id: String in FIGHTERS:
		failed += _dress(id, FIGHTERS[id])
	print("%d set animati, %d errori" % [FIGHTERS.size(), failed])
	quit(failed)


func _dress(id: String, look: Dictionary) -> int:
	var clips: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(look.folder + "clips.json"))
	var creature: CreatureData = load(look.creature)
	var failed := 0
	creature.sprite_frames = load(look.folder + look.frames)
	creature.sprite_origin = Vector2(96, 105)
	creature.animation_names = {&"hurt": &"hit", &"tumble": &"hit", &"stun": &"hit", &"victory": &"win"} \
		as Dictionary[StringName, StringName]
	creature.timed_frames = true
	creature.detailed_motion = true
	# Pixel percorsi in un ciclo alla velocita' piena.
	creature.stride = {&"walk": creature.stats.walk_speed * clips.walk.ticks / 60.0,
		&"run": creature.stats.run_speed * clips.run.ticks / 60.0} as Dictionary[StringName, float]
	creature.mouth_sockets = {} as Dictionary[StringName, PackedVector2Array]
	var in_folder := func(file: String) -> String: return look.folder + file
	creature.level_frames = PackedStringArray(look.get("levels", []).map(in_folder))
	creature.level_effects = PackedStringArray(look.get("effects", []).map(in_folder))
	var poses: Dictionary[StringName, PackedVector4Array] = {}
	if look.has("anchors"):
		poses = _pose_boxes(clips, look.folder + look.anchors)
	creature.pose_boxes = poses
	creature.static_pose = false
	creature.placeholder_art = false
	creature.idle_set = null # Le 16 celle dell'attesa sono gia' nell'atlante.
	if look.has("face"):
		var face := AtlasTexture.new()
		face.atlas = load(look.get("portrait", look.folder + "atlas.png"))
		face.region = look.face
		creature.portrait = face
	for slot: String in SLOTS:
		var attack: AttackData = creature.get(slot)
		attack.animation = attack.slot
		attack.phase_sprites = _phases(clips[attack.slot].frames, attack)
		if attack.phase_sprites == Vector2i.ZERO:
			printerr("%s: tempi diversi dalla clip %s" % [id, attack.slot])
			failed += 1
		# Gli effetti li disegna DetailedAbility; resta solo l'aspetto dei proiettili.
		attack.effect = look.shot if attack.projectile else AttackData.Effect.NONE
		attack.effect_strip = null
		attack.effect_columns = 1
		attack.effect_ticks = 3
		attack.effect_offset = Vector2.ZERO
		attack.effect_at_mouth = false
		attack.effect_linger = 0
		attack.sound = load(look.sounds[slot]) if look.sounds.has(slot) else null
		attack.hit_sound = load("res://bc_beta/impact.wav") if attack.damage > 0.0 else null
		if attack.counter:
			# La risposta ha una clip propria, con gli stessi suoni di un colpo.
			var answer := attack.counter
			answer.animation = answer.slot
			answer.phase_sprites = _phases(clips[answer.slot].frames, answer) if clips.has(answer.slot) else attack.phase_sprites
			answer.effect = AttackData.Effect.NONE
			answer.hit_sound = attack.hit_sound
			if answer.phase_sprites == Vector2i.ZERO:
				printerr("%s: tempi diversi dalla clip %s" % [id, answer.slot])
				failed += 1
		if not attack.resource_path.contains("::"):
			failed += int(ResourceSaver.save(attack, attack.resource_path) != OK)
	return failed + int(ResourceSaver.save(creature, creature.resource_path) != OK)


## Tre zone vulnerabili per posa; nei dati sono [sinistra, destra, basso, alto] per cella dell'atlante.
func _pose_boxes(clips: Dictionary, path: String) -> Dictionary[StringName, PackedVector4Array]:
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
func _phases(frames: Array, attack: AttackData) -> Vector2i:
	var result := Vector2i.ZERO
	var time := 0
	for i in frames.size():
		time += int(frames[i][1])
		if time == attack.startup:
			result.x = i + 1
		elif time == attack.startup + attack.active:
			result.y = i + 1 - result.x
	return result if result.x > 0 and result.y > 0 and time == attack.total_frames() else Vector2i.ZERO
