class_name UiKit
extends RefCounted
## Piccole fabbriche di controlli condivise dalle schermate. Dimensioni font: multipli di 10.


static func label(text: String, font_size := 10, color := Color.WHITE) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	result.add_theme_color_override("font_shadow_color", Color(0.05, 0.03, 0.09))
	@warning_ignore("integer_division")
	result.add_theme_constant_override("shadow_offset_x", maxi(font_size / 10, 1))
	@warning_ignore("integer_division")
	result.add_theme_constant_override("shadow_offset_y", maxi(font_size / 10, 1))
	return result


static func button(text: String, action: Callable) -> Button:
	var result := Button.new()
	result.text = text
	result.focus_entered.connect(func() -> void: Sfx.play(&"move"))
	result.mouse_entered.connect(result.grab_focus)
	result.pressed.connect(func() -> void:
		Sfx.play(&"select")
		action.call())
	return result
