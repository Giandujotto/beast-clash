extends SceneTree
## Ritratti dedicati 36x36, ricavati dai disegni in concept/ e non dalla miniatura di gioco.
## Uso: godot --headless --script res://tools/make_portraits.gd

const SIZE := 36
## sorgente, area del volto (quadrata), destinazione
const PORTRAITS := [
	["res://concept/dune_titan.png", Rect2i(200, 92, 120, 120), "res://creatures/dune_titan/portrait.png"],
	["res://concept/ember_wing.png", Rect2i(124, 56, 38, 38), "res://assets/creatures/ember_wing/portrait.png"],
	["res://concept/storm_fang.png", Rect2i(122, 66, 44, 44), "res://assets/creatures/storm_fang/portrait.png"],
]


func _initialize() -> void:
	for entry: Array in PORTRAITS:
		var image := Image.load_from_file(entry[0]).get_region(entry[1])
		image.convert(Image.FORMAT_RGBA8)
		for y in image.get_height():
			for x in image.get_width():
				var color := image.get_pixel(x, y)
				# Bordi semitrasparenti sporchi e fondo scuro della tavola.
				if entry[1].size.x > 100 and maxi(color.r8, maxi(color.g8, color.b8)) < 48:
					image.set_pixel(x, y, Color("140e20"))
				elif color.a8 < 200:
					image.set_pixel(x, y, Color.TRANSPARENT)
		image.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
		for y in SIZE:
			for x in SIZE:
				var color := image.get_pixel(x, y)
				color.a = 1.0 if color.a > 0.5 else 0.0
				image.set_pixel(x, y, color)
		image.save_png(entry[2])
	quit()
