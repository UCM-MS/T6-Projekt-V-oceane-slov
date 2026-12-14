extends PanelContainer

const Paper = preload("res://menu/paper.gd")
const HoverButton = preload("res://menu/hover_button.gd")
const CHECK := preload("res://menu/tick.svg")
const MINT := Color("87e4c4")


func _ready() -> void:
	Paper.style_panel(self)
	var bold := FontVariation.new()
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.65
	%Heading.add_theme_font_override("font", bold)
	%Description.add_theme_font_override("font", bold)
	%DifficultyDescription.add_theme_font_override("font", bold)
	for hint in [%SelectionHint, %MenuHint, %DisplaySaveHint, %AudioSettings.get_node("SaveHint")]:
		hint.add_theme_color_override("font_color", Color("96321f"))
	Paper.style_button(%DictionaryButton, Paper.CREAM, 18)
	Paper.style_button(%Done, Paper.CORAL, 20)
	%Done.get_theme_stylebox("disabled").bg_color = Color("dfd9c5")
	%Done.add_theme_color_override("font_disabled_color", Color("686155"))
	visibility_changed.connect(_reset_scroll)


func _reset_scroll() -> void:
	if visible:
		%Scroll.scroll_vertical = 0


func choice(label: String, selected: bool, width: int) -> Button:
	var button := HoverButton.new()
	button.text = label
	button.toggle_mode = true
	button.button_pressed = selected
	button.custom_minimum_size = Vector2(width, 39)
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	Paper.style_button(button, Color("fffdf2"), 17, 9)
	for state in ["normal", "hover", "pressed"]:
		var box := button.get_theme_stylebox(state)
		box.content_margin_left = 7
		box.content_margin_right = 7
	button.add_theme_constant_override("h_separation", 4)
	button.get_theme_stylebox("pressed").bg_color = MINT
	button.get_theme_stylebox("hover").bg_color = Paper.GOLD
	var highlighted := button.get_theme_stylebox("pressed").duplicate() as StyleBoxFlat
	highlighted.bg_color = MINT.lightened(0.18)
	button.add_theme_stylebox_override("hover_pressed", highlighted)
	button.add_theme_color_override("font_hover_pressed_color", Paper.INK)
	button.icon = CHECK if selected else null
	button.toggled.connect(func(on: bool) -> void: button.icon = CHECK if on else null)
	return button
