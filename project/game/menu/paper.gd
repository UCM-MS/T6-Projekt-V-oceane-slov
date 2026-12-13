extends Node2D

const INK := Color("172e3b")
const CREAM := Color("fff6d8")
const GOLD := Color("ffce52")
const CORAL := Color("ff7959")


func _ready() -> void:
	style_button($DiveButton, CORAL, 25)
	style_button($TutorialButton, GOLD, 21)
	style_button($SettingsButton, CREAM, 21)


static func style_button(button: Button, color: Color, font_size: int, radius := 12) -> void:
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.75
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", font_size)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = color
		if state == "hover":
			box.bg_color = color.lightened(0.22)
		elif state == "pressed":
			box.bg_color = color.darkened(0.1)
		elif state == "disabled":
			box.bg_color = color.lerp(CREAM, 0.28)
		if button.icon and radius == 12:
			box.content_margin_left = 24
			box.content_margin_right = 24
		box.border_color = INK
		box.set_border_width_all(2)
		box.set_corner_radius_all(radius)
		box.shadow_color = INK
		box.shadow_size = 1
		box.shadow_offset = Vector2(0, 1 if state == "pressed" else 3)
		button.add_theme_stylebox_override(state, box)
		var suffix := "" if state == "normal" else "_" + state
		button.add_theme_color_override("font" + suffix + "_color", INK)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_border_width_all(2)
	focus.set_expand_margin_all(4)
	focus.border_color = INK
	focus.set_corner_radius_all(radius + 4)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_color_override("font_focus_color", INK)
	button.add_theme_constant_override("h_separation", 9)


func _draw() -> void:
	var paper := PackedVector2Array([
		Vector2(0, 4), Vector2(49, 6), Vector2(60, 1), Vector2(182, 5),
		Vector2(242, 2), Vector2(410, 4), Vector2(413, 81), Vector2(408, 299),
		Vector2(413, 404), Vector2(378, 400), Vector2(367, 409), Vector2(321, 402),
		Vector2(281, 406), Vector2(241, 400), Vector2(169, 406), Vector2(143, 402),
		Vector2(101, 408), Vector2(68, 401), Vector2(6, 405), Vector2(2, 231), Vector2(4, 97)])
	draw_colored_polygon(Transform2D(0.0, Vector2(5, 9)) * paper, Color(0.04, 0.18, 0.22, 0.28))
	draw_colored_polygon(paper, CREAM)
	for y in range(34, 400, 31):
		draw_line(Vector2(5, y), Vector2(408, y), Color("599fba44"), 1, true)
	draw_line(Vector2(29, 6), Vector2(29, 402), Color("d5625944"), 1.5, true)
	draw_set_transform(Vector2(148, -16), deg_to_rad(5))
	draw_rect(Rect2(0, 0, 121, 34), Color("ffdb73b8"))
	for x in range(0, 103, 20):
		draw_line(Vector2(x, 32), Vector2(x + 16, 2), Color("e4a43966"), 8, true)
