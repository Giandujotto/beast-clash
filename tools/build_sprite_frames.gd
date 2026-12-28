extends SceneTree
## Crea creatures/<id>/sprite_frames.tres dai PNG in creatures/<id>/frames/<animazione>_<NN>.png.
## Uso (dopo --import): godot --headless --script res://tools/build_sprite_frames.gd -- <id>
## Con una larghezza di cella (-- <id> 192) legge invece le strisce assets/creatures/<id>/<animazione>.png.

const LOOPING: Array[String] = ["idle", "walk", "run", "tumble", "glide"]


func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.size() == 2:
		quit(_build_from_strips(arguments[0], int(arguments[1])))
	else:
		quit(_build(arguments[0]) if arguments.size() == 1 else 1)


func _build(id: String) -> int:
	var folder := "res://creatures/%s/frames" % id
	var files := Array(ResourceLoader.list_directory(folder)).filter(
		func(file: String) -> bool: return file.get_extension() == "png")
	files.sort()
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	var size := Vector2.ZERO
	for file: String in files:
		var texture := load(folder.path_join(file)) as Texture2D
		if size == Vector2.ZERO:
			size = texture.get_size()
		elif texture.get_size() != size:
			printerr("%s misura %s, gli altri %s: servono tele uniformi" % [file, texture.get_size(), size])
			return 1
		var anim := file.get_basename().rsplit("_", true, 1)[0]
		if not frames.has_animation(anim):
			frames.add_animation(anim)
			frames.set_animation_loop(anim, anim in LOOPING)
			frames.set_animation_speed(anim, 5.0)
		frames.add_frame(anim, texture)
	if not frames.has_animation(&"idle"):
		printerr("Manca almeno l'animazione idle")
		return 1
	print("%s: %d animazioni, %d fotogrammi da %s" % [id, frames.get_animation_names().size(), files.size(), size])
	return ResourceSaver.save(frames, "res://creatures/%s/sprite_frames.tres" % id)


func _build_from_strips(id: String, cell_width: int) -> int:
	var folder := "res://assets/creatures/%s" % id
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	var height := 0
	var count := 0
	for file in ResourceLoader.list_directory(folder):
		if file.get_extension() != "png" or file == "portrait.png":
			continue
		var strip := load(folder.path_join(file)) as Texture2D
		if height == 0:
			height = strip.get_height()
		if strip.get_height() != height or strip.get_width() % cell_width != 0:
			printerr("%s non e' composto da celle %dx%d" % [file, cell_width, height])
			return 1
		var anim := file.get_basename()
		frames.add_animation(anim)
		frames.set_animation_loop(anim, anim in LOOPING)
		frames.set_animation_speed(anim, 5.0)
		@warning_ignore("integer_division")
		for column in strip.get_width() / cell_width:
			var cell := AtlasTexture.new()
			cell.atlas = strip
			cell.region = Rect2(column * cell_width, 0, cell_width, height)
			frames.add_frame(anim, cell)
			count += 1
	if not frames.has_animation(&"idle"):
		printerr("Manca almeno l'animazione idle")
		return 1
	print("%s: %d animazioni, %d fotogrammi" % [id, frames.get_animation_names().size(), count])
	return ResourceSaver.save(frames, folder.path_join("sprite_frames.tres"))
