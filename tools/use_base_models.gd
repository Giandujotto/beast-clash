extends SceneTree
## Dà alle creature senza animazioni definitive la posa statica di modelli_base e un ritratto
## ricavato dal disegno grande in concept/modelli.
## Uso: godot --headless --script res://tools/use_base_models.gd -- ritratti   (poi --import)
##      godot --headless --script res://tools/use_base_models.gd -- pose
## Una cartella con "definitivo.txt" non viene toccata.

const SIZE := 36
## Area quadrata del volto nel disegno grande: x, y, lato.
const FACES := {
	"abyss_leviathan": Vector3i(790, -15, 200), "savage_rex": Vector3i(771, 145, 205),
	"blast_fist": Vector3i(720, 30, 210), "shadow_razor": Vector3i(752, 240, 190),
	"inferno_blade": Vector3i(762, 85, 200), "thunder_ape": Vector3i(581, 60, 230),
	"bubble_spirit": Vector3i(806, 15, 185), "spike_tyrant": Vector3i(703, 140, 250),
	"plague_eclipse": Vector3i(815, 90, 185), "gale_crown": Vector3i(715, 50, 195),
	"solar_ram": Vector3i(688, 40, 228),
}
const LOOPING := [&"idle", &"walk", &"run", &"tumble"]
const ANIMATIONS := [&"idle", &"walk", &"run", &"jump", &"fall", &"land", &"hurt", &"tumble", &"ko", &"stun", &"victory",
	&"normal_neutral", &"normal_up", &"normal_down", &"normal_forward", &"normal_backward",
	&"special_neutral", &"special_up", &"special_down", &"special_forward", &"special_backward"]


func _initialize() -> void:
	var mode := OS.get_cmdline_user_args()
	if mode.size() != 1 or mode[0] not in ["ritratti", "pose"]:
		printerr("Indica ritratti oppure pose")
		quit(1)
		return
	var failed := 0
	for id: String in FACES:
		var folder := "res://assets/creatures/%s/" % id
		if FileAccess.file_exists(folder + "definitivo.txt"):
			continue
		failed += int((_portrait(id, folder) if mode[0] == "ritratti" else _pose(id, folder)) != OK)
	print("%s: %d errori" % [mode[0], failed])
	quit(failed)


func _portrait(id: String, folder: String) -> Error:
	var master := Image.load_from_file("res://concept/modelli/%s.png" % id)
	master.convert(Image.FORMAT_RGBA8)
	var face: Vector3i = FACES[id]
	var image := Image.create_empty(face.z, face.z, false, Image.FORMAT_RGBA8)
	image.blit_rect(master, Rect2i(face.x, maxi(face.y, 0), face.z, face.z), Vector2i(0, maxi(-face.y, 0)))
	# Alfa premoltiplicata: niente aloni chiari sul contorno.
	image.premultiply_alpha()
	image.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
	for y in SIZE:
		for x in SIZE:
			var color := image.get_pixel(x, y)
			if color.a > 0.5:
				image.set_pixel(x, y, Color(color.r / color.a, color.g / color.a, color.b / color.a))
			else:
				image.set_pixel(x, y, Color.TRANSPARENT)
	return image.save_png(folder + "portrait.png")


func _pose(id: String, folder: String) -> Error:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for anim: StringName in ANIMATIONS:
		frames.add_animation(anim)
		frames.set_animation_loop(anim, anim in LOOPING)
		frames.add_frame(anim, load("res://modelli_base/standard/%s.png" % id))
	var error := ResourceSaver.save(frames, folder + "sprite_frames.tres")
	if error != OK:
		return error
	frames.take_over_path(folder + "sprite_frames.tres")
	var path := "res://resources/creatures/%s.tres" % id
	var creature: CreatureData = load(path)
	creature.sprite_frames = frames
	creature.sprite_origin = Vector2(96, 105)
	creature.portrait = load(folder + "portrait.png")
	creature.placeholder_art = true
	creature.static_pose = true
	return ResourceSaver.save(creature, path)
