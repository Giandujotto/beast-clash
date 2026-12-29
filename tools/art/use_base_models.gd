extends SceneTree
## Dà alle creature senza animazioni definitive la posa statica art/base.png e un ritratto
## ricavato dal disegno grande indicato in "icon" (data.json); "face" e' l'area quadrata del volto: x, y, lato.
## Uso: godot --headless --script res://tools/art/use_base_models.gd -- ritratti [id ...]   (poi --import)
##      godot --headless --script res://tools/art/use_base_models.gd -- pose [id ...]
## Chi ha un set animato non viene toccato.

const Files := preload("res://tools/lib/creature_files.gd")
const SIZE := 36
const LOOPING := [&"idle", &"walk", &"run", &"tumble"]
const ANIMATIONS := [&"idle", &"walk", &"run", &"jump", &"fall", &"land", &"hurt", &"tumble", &"ko", &"stun", &"victory",
	&"normal_neutral", &"normal_up", &"normal_down", &"normal_forward", &"normal_backward",
	&"special_neutral", &"special_up", &"special_down", &"special_forward", &"special_backward"]


func _initialize() -> void:
	var mode := OS.get_cmdline_user_args()
	if mode.is_empty() or mode[0] not in ["ritratti", "pose"]:
		printerr("Indica ritratti oppure pose")
		quit(1)
		return
	var failed := 0
	for id in Files.ids(Array(mode.slice(1))):
		var data := Files.read(id)
		if data.has("set") or data.is_empty():
			continue
		failed += int((_portrait(data) if mode[0] == "ritratti" else _pose(id)) != OK)
	print("%s: %d errori" % [mode[0], failed])
	quit(failed)


func _portrait(data: Dictionary) -> Error:
	var master := Image.load_from_file(data.icon.drawing)
	master.convert(Image.FORMAT_RGBA8)
	var face := Vector3i(data.face[0], data.face[1], data.face[2])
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
	return image.save_png(Files.folder(data.id) + "portrait.png")


func _pose(id: String) -> Error:
	var folder := Files.folder(id)
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for anim: StringName in ANIMATIONS:
		frames.add_animation(anim)
		frames.set_animation_loop(anim, anim in LOOPING)
		frames.add_frame(anim, load(folder + "art/base.png"))
	var error := ResourceSaver.save(frames, folder + "art/frames.tres")
	if error != OK:
		return error
	frames.take_over_path(folder + "art/frames.tres")
	var path := folder + "creature.tres"
	var creature: CreatureData = load(path)
	creature.sprite_frames = frames
	creature.sprite_origin = Vector2(96, 105)
	creature.portrait = load(folder + "portrait.png")
	creature.placeholder_art = true
	creature.static_pose = true
	return ResourceSaver.save(creature, path)
