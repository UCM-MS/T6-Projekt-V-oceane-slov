extends CanvasLayer

signal answer_selected(choice: String)
signal continued

const Paper = preload("res://menu/paper.gd")
const Database = preload("res://word_database.gd")
const CORRECT_COLOR := Color(0.65, 0.96, 0.77)
const INCORRECT_COLOR := Color(1.0, 0.79, 0.68)
const GAP_COLOR := Color(0.55, 0.89, 1.0)

@export var correct_style: StyleBox
@export var incorrect_style: StyleBox

var accepts_answer := false
var answer_feedback := ""
var sentence := ""
var question_hint := ""
var question_intro := ""
var options: Dictionary[String, Button] = {}

@onready var context_label: Label = %Context
@onready var step_label: Label = %Step
@onready var instruction: Label = %Instruction
@onready var worked_example: RichTextLabel = %WorkedExample
@onready var question: RichTextLabel = %Question
@onready var answers: GridContainer = %Answers
@onready var feedback: RichTextLabel = %Feedback
@onready var hint_button: Button = %HintButton
@onready var next_button: Button = %NextButton


func _ready() -> void:
	Paper.style_panel($Shade/Card)
	Paper.style_button(next_button, Paper.GOLD, 18)
	Paper.style_button(hint_button, Paper.GOLD, 18)
	var note := StyleBoxFlat.new()
	note.bg_color = Color("dcf4e9")
	note.border_color = Color("72bda4")
	note.set_border_width_all(2)
	note.set_corner_radius_all(10)
	note.set_content_margin_all(10)
	feedback.add_theme_stylebox_override("normal", note)
	feedback.add_theme_color_override("default_color", Paper.INK)
	next_button.pressed.connect(continued.emit)
	for button: Button in answers.get_children():
		Paper.style_button(button, Paper.CREAM, 36)
		button.pressed.connect(func() -> void: answer_selected.emit(button.get_meta("choice")))

		var mark := Label.new()
		mark.name = "Mark"
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.add_theme_font_size_override("font_size", 24)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		button.add_child(mark)
		mark.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
		mark.offset_left = -44.0
		mark.offset_right = -12.0


func open_example(context: String, example: String) -> void:
	accepts_answer = false
	context_label.text = context
	step_label.text = ""
	worked_example.text = example
	_set_example_visible(true)
	hint_button.hide()
	show()
	show_next("Vyskúšať")


func open_question(entry: Dictionary, context: String, step: String, intro: String) -> void:
	sentence = entry["question"]
	question.add_theme_font_size_override("normal_font_size", Database.question_size(entry))
	question_hint = entry["hint"]
	question_intro = intro
	answer_feedback = ""
	context_label.text = context if not context.is_empty() else "Precvičovanie"
	step_label.text = step
	_set_example_visible(false)
	instruction.text = "Doplň chýbajúcu časť" if entry.type == "fill_blank" else "Vyber správnu odpoveď"
	_show_sentence("_", GAP_COLOR, Color(0.12, 0.30, 0.40))

	options.clear()
	var layout := Database.answer_layout(entry.options)
	for i in entry.options.size():
		var button := answers.get_child(i) as Button
		var choice: String = entry.options[i]
		options[choice] = button
		button.set_meta("choice", choice)
		button.text = layout.lines[i]
		button.add_theme_font_size_override("font_size", layout.size)
		button.disabled = false
		button.add_theme_stylebox_override("disabled", button.get_theme_stylebox("normal"))
		button.add_theme_color_override("font_disabled_color", Color("696959"))
		var mark: Label = button.get_node("Mark")
		mark.text = ""

	hint_button.set_pressed_no_signal(false)
	hint_button.text = "Nápoveda"
	hint_button.show()
	next_button.hide()
	accepts_answer = true
	show()
	_set_feedback("", question_intro)
	options[entry.options[0]].grab_focus()


func _set_example_visible(show_example: bool) -> void:
	instruction.text = "Pozri si príklad" if show_example else ""
	worked_example.visible = show_example
	question.visible = not show_example
	answers.visible = not show_example
	feedback.visible = not show_example


func reveal_answer(chosen: String, correct: String, explanation: String, mastered: bool) -> void:
	accepts_answer = false
	_show_sentence(correct, CORRECT_COLOR, Color(0.15, 0.31, 0.26))
	for letter in options:
		var button := options[letter]
		button.disabled = true
		button.reset_hover()
		if letter == correct:
			_mark_answer(button, "✓", CORRECT_COLOR, correct_style)
		elif letter == chosen:
			_mark_answer(button, "×", INCORRECT_COLOR, incorrect_style)

	var title := "Správne!" if chosen == correct else "Správne je %s." % correct
	if mastered:
		title += " Otázka zvládnutá!"
	answer_feedback = title + "\n" + explanation
	_set_feedback(title, explanation, Color("086346") if chosen == correct else Color("a33723"))
	hint_button.hide()


func show_next(action: String, message := "") -> void:
	if not message.is_empty():
		feedback.add_text("\n")
		feedback.push_bold()
		feedback.add_text(message)
		feedback.pop()
		_fit_feedback()
	next_button.text = action
	next_button.show()
	next_button.grab_focus()


func _show_sentence(letter: String, color: Color, background: Color) -> void:
	question.clear()
	var gap := sentence.find("_")
	if gap == -1:
		question.add_text(sentence)
		return
	question.add_text(sentence.left(gap))
	question.push_bgcolor(background)
	question.push_color(color)
	question.add_text(letter)
	question.pop()
	question.pop()
	question.add_text(sentence.substr(gap + 1))


func _mark_answer(button: Button, symbol: String, color: Color, style: StyleBox) -> void:
	button.add_theme_stylebox_override("disabled", style)
	button.add_theme_color_override("font_disabled_color", color)
	var mark: Label = button.get_node("Mark")
	mark.text = symbol
	mark.add_theme_color_override("font_color", color)


func _set_feedback(title: String, message: String, color := Color("125775")) -> void:
	feedback.visible = not title.is_empty() or not message.is_empty()
	feedback.clear()
	if not title.is_empty():
		feedback.push_bold()
		feedback.push_color(color)
		feedback.add_text(title)
		feedback.pop()
		feedback.pop()
		feedback.add_text("\n")
	feedback.add_text(message)
	_fit_feedback()


func _fit_feedback() -> void:
	# Leave more space for the explanation below short questions.
	answers.position.y = clampf(question.position.y + question.get_content_height() + 14, 142, 180)
	feedback.offset_top = answers.position.y + answers.size.y + 12
	if not feedback.visible:
		return
	var padding := feedback.get_theme_stylebox("normal").get_minimum_size().y
	for font_size in [18, 17, 16]:
		feedback.add_theme_font_size_override("normal_font_size", font_size)
		feedback.add_theme_font_size_override("bold_font_size", font_size)
		if feedback.get_content_height() + padding <= feedback.size.y:
			break
	feedback.scroll_to_line(0)


func _on_hint_toggled(enabled: bool) -> void:
	hint_button.text = "Skryť nápovedu" if enabled else "Nápoveda"
	if enabled:
		_set_feedback("Nápoveda", question_hint)
	else:
		_set_feedback("", question_intro)


func _input(event: InputEvent) -> void:
	if not visible or not accepts_answer or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.unicode == 0:
		return
	var letter := String.chr(event.unicode)
	if not options.has(letter):
		letter = letter.to_lower() if options.has(letter.to_lower()) else letter.to_upper()
	if options.has(letter):
		get_viewport().set_input_as_handled()
		answer_selected.emit(letter)
