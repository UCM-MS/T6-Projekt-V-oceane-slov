extends Node2D

const INK := Color("172e3b")
const CREAM := Color("fff6d8")
const GOLD := Color("ffce52")
const CORAL := Color("ff7959")


func _ready() -> void:
	style_button($DiveButton, CORAL, 25)
	style_button($TutorialButton, GOLD, 21)
	style_button($SettingsButton, CREAM, 21)
	style_button($QuitButton, Color("ffc5ad"), 21)


static func style_button(button: Button, color: Color, font_size: int, radius := 12) -> void:
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.75
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", font_size)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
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
	tint_button(button, color)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_border_width_all(2)
	focus.set_expand_margin_all(4)
	focus.border_color = INK
	focus.set_corner_radius_all(radius + 4)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_color_override("font_focus_color", INK)
	button.add_theme_constant_override("h_separation", 9)


# Karty v obchode pri výbere menia iba farby už vytvorených štýlov.
static func tint_button(button: Button, color: Color) -> void:
	button.get_theme_stylebox("normal").bg_color = color
	button.get_theme_stylebox("hover").bg_color = color.lightened(0.22)
	button.get_theme_stylebox("pressed").bg_color = color.darkened(0.1)
	button.get_theme_stylebox("disabled").bg_color = color.lerp(CREAM, 0.28)


func _draw() -> void:
	draw_sheet(self, Vector2(413, 409))


static func draw_sheet(canvas: CanvasItem, size: Vector2) -> void:
	var paper := PackedVector2Array([
		Vector2(0, 4), Vector2(49, 6), Vector2(60, 1), Vector2(182, 5),
		Vector2(242, 2), Vector2(410, 4), Vector2(413, 81), Vector2(408, 299),
		Vector2(413, 404), Vector2(378, 400), Vector2(367, 409), Vector2(321, 402),
		Vector2(281, 406), Vector2(241, 400), Vector2(169, 406), Vector2(143, 402),
		Vector2(101, 408), Vector2(68, 401), Vector2(6, 405), Vector2(2, 231), Vector2(4, 97)])
	var scale_factor := size / Vector2(413, 409)
	for i in paper.size():
		paper[i] *= scale_factor
	canvas.draw_colored_polygon(Transform2D(0.0, Vector2(5, 9)) * paper, Color(0.04, 0.18, 0.22, 0.28))
	canvas.draw_colored_polygon(paper, CREAM)
	for y in range(34, int(size.y) - 9, 31):
		canvas.draw_line(Vector2(5 * scale_factor.x, y), Vector2(size.x - 5 * scale_factor.x, y), Color("599fba44"), 1, true)
	canvas.draw_line(Vector2(29, 6), Vector2(29, size.y - 7), Color("d5625944"), 1.5, true)
	if size.y < 100:
		return
	canvas.draw_set_transform(Vector2(size.x * 0.5 - 58.5, -16), deg_to_rad(5))
	canvas.draw_rect(Rect2(0, 0, 121, 34), Color("ffdb73b8"))
	for x in range(0, 103, 20):
		canvas.draw_line(Vector2(x, 32), Vector2(x + 16, 2), Color("e4a43966"), 8, true)


static var sheet_theme: Theme


static func style_panel(panel: Control) -> void:
	if not sheet_theme:
		sheet_theme = _create_theme()
	panel.theme = sheet_theme
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.draw.connect(func(): draw_sheet(panel, panel.size))


static func _create_theme() -> Theme:
	var local := Theme.new()
	local.default_font_size = 17
	local.set_color("font_color", "Label", INK)
	local.set_color("default_color", "RichTextLabel", INK)
	_style_switches(local)
	_style_sliders(local)
	return local


static func _style_switches(theme: Theme) -> void:
	for state in ["", "_focus", "_pressed", "_hover", "_hover_pressed"]:
		theme.set_color("font" + state + "_color", "CheckButton", INK)
	theme.set_icon("checked", "CheckButton", preload("res://menu/switch_on.svg"))
	theme.set_icon("unchecked", "CheckButton", preload("res://menu/switch_off.svg"))
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = INK
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(8)
	theme.set_stylebox("focus", "CheckButton", focus)
	theme.set_stylebox("focus", "HSlider", focus)


static func _style_sliders(theme: Theme) -> void:
	var knob := preload("res://menu/knob.svg")
	theme.set_icon("grabber", "HSlider", knob)
	theme.set_icon("grabber_highlight", "HSlider", knob)
	for state in ["slider", "grabber_area", "grabber_area_highlight"]:
		var track := StyleBoxFlat.new()
		track.bg_color = Color("cfcdaf") if state == "slider" else Color("17786f")
		track.set_corner_radius_all(5)
		track.content_margin_top = 4
		track.content_margin_bottom = 4
		theme.set_stylebox(state, "HSlider", track)


static func add_portrait(card: Control, at: Vector2) -> void:
	var guide := Sprite2D.new()
	guide.texture = preload("res://sprites/HermitCrabPortrait.png")
	guide.scale = Vector2.ONE * 194.0 / guide.texture.get_width()
	guide.position = at
	guide.rotation_degrees = -4
	guide.draw.connect(func():
		var rect := guide.get_rect()
		guide.draw_rect(rect.grow(5), CREAM, false, 10.0)
		guide.draw_rect(rect.grow(10), INK, false, 2.0)
		guide.draw_rect(Rect2(-32, rect.position.y - 20, 64, 20), Color("ffdb73ce"))
	)
	card.add_child(guide)
	var bob := guide.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	bob.tween_property(guide, "position:y", at.y - 8.0, 1.2)
	bob.tween_property(guide, "position:y", at.y, 1.2)
