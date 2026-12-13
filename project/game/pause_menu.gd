extends CanvasLayer

const Paper = preload("res://menu/paper.gd")

var previous_focus: Control
var was_paused := false

@onready var resume_button: Button = %ResumeButton
@onready var pause_button: Button = $"../Navigation/PauseButton"
@onready var quiz: CanvasLayer = $"../Quiz"


func _ready() -> void:
	Paper.style_panel($Shade/Panel)
	Paper.style_button(resume_button, Paper.GOLD, 19)
	Paper.style_button($Shade/Panel/Margin/Content/MenuButton, Paper.CREAM, 18)


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if visible:
		_resume()
	else:
		open_pause()


func open_pause() -> void:
	if visible:
		return
	previous_focus = get_viewport().gui_get_focus_owner()
	was_paused = get_tree().paused
	pause_button.disabled = true
	quiz.process_mode = Node.PROCESS_MODE_DISABLED
	get_tree().paused = true
	show()
	resume_button.grab_focus()


func _resume() -> void:
	hide()
	get_tree().paused = was_paused
	quiz.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_button.disabled = false
	if is_instance_valid(previous_focus) and previous_focus.is_visible_in_tree():
		previous_focus.grab_focus()
	previous_focus = null
