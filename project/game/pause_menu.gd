extends CanvasLayer

var previous_focus: Control

@onready var resume_button: Button = %ResumeButton


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if visible:
		_resume()
	else:
		open_pause()


func open_pause() -> void:
	previous_focus = get_viewport().gui_get_focus_owner()
	get_tree().paused = true
	show()
	resume_button.grab_focus()


func _resume() -> void:
	hide()
	get_tree().paused = false
	if is_instance_valid(previous_focus) and previous_focus.is_visible_in_tree():
		previous_focus.grab_focus()
	previous_focus = null


func _return_to_menu() -> void:
	var tree := get_tree()
	if tree.change_scene_to_file("res://start.tscn") == OK:
		tree.paused = false
