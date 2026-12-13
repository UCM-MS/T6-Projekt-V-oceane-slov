extends Control

const Paper = preload("res://menu/paper.gd")
const WordGroups = preload("res://word_groups.gd")
const GameSettings = preload("res://game_settings.gd")
const WordDatabase = preload("res://word_database.gd")

var last_pearls := 0
var summary_correct := 0
var summary_answered := -1
var summary_mistakes: Dictionary[String, Dictionary] = {}
var summary_reward := ""
var summary_feedback := ""

@onready var settings: PanelContainer = $Settings
@onready var groups: GridContainer = %Groups
@onready var difficulties: HBoxContainer = %Difficulties
@onready var done: Button = %Done
@onready var summary_details: RichTextLabel = %SummaryDetails
@onready var fullscreen_button: CheckButton = %Fullscreen


func _ready() -> void:
	var fullscreen := get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	if GameSettings.fullscreen_enabled is bool and GameSettings.fullscreen_enabled != fullscreen:
		fullscreen = GameSettings.fullscreen_enabled
		_set_fullscreen(fullscreen)
	fullscreen_button.set_pressed_no_signal(fullscreen)

	Paper.style_button(%Sound, Paper.CREAM, 18, 24)
	Paper.style_button(%Shop, Paper.GOLD, 21)
	%Shop.get_theme_stylebox("disabled").content_margin_right = 14
	%Count.text = str(last_pearls)
	%Sound.pressed.connect(_toggle_sound)
	_update_sound_icon()
	WordGroups.load_selection()
	$DictionaryManager.closed.connect(_on_dictionary_closed)
	var boundaries: CheckButton = %TileBoundaries
	boundaries.set_pressed_no_signal(GameSettings.show_tile_boundaries())
	_rebuild_groups()

	_rebuild_difficulties()
	_update_selection_hint()
	_update_dive_button()

	if summary_answered >= 0:
		_show_dive_summary()
	else:
		$Menu/DiveButton.grab_focus()


func _toggle_sound() -> void:
	AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
	_update_sound_icon()


func _update_sound_icon() -> void:
	var muted := AudioServer.is_bus_mute(0)
	%Sound.icon = preload("res://menu/silent.svg") if muted else preload("res://menu/sound.svg")
	%Sound.tooltip_text = "Zapnúť zvuk" if muted else "Stíšiť zvuk"


func _rebuild_difficulties() -> void:
	for child in difficulties.get_children():
		difficulties.remove_child(child)
		child.queue_free()
	for difficulty in WordGroups.available_difficulties():
		var checkbox := CheckBox.new()
		checkbox.text = difficulty.capitalize()
		checkbox.button_pressed = difficulty in WordGroups.selected_difficulties
		checkbox.toggled.connect(_on_difficulty_toggled.bind(difficulty))
		difficulties.add_child(checkbox)


func _rebuild_groups() -> void:
	for child in groups.get_children():
		groups.remove_child(child)
		child.queue_free()
	for category in WordDatabase.available_categories():
		var checkbox := CheckBox.new()
		checkbox.text = category["name"]
		checkbox.tooltip_text = category["name"]
		checkbox.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		checkbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		checkbox.custom_minimum_size.x = 150
		checkbox.button_pressed = category["id"] in WordGroups.selected
		checkbox.toggled.connect(_on_group_toggled.bind(category["id"]))
		groups.add_child(checkbox)


func _update_dive_button() -> void:
	var no_questions := WordGroups.load_questions().is_empty()
	$Menu/DiveButton.disabled = no_questions
	$Menu/DiveButton.tooltip_text = "Vyber dostupné kategórie a obtiažnosti v nastaveniach." if no_questions else ""
	%SummaryReplay.disabled = no_questions


func _on_dictionary_pressed() -> void:
	$Branding.hide()
	$Menu.hide()
	settings.hide()
	$DictionaryManager.open()


func _on_dictionary_closed() -> void:
	_rebuild_difficulties()
	WordGroups.refresh_selection()
	_rebuild_groups()
	_update_selection_hint()
	_update_dive_button()
	settings.show()
	%DictionaryButton.grab_focus()


func set_dive_summary(correct: int, answered: int, mistakes: Dictionary[String, Dictionary]) -> void:
	summary_correct = correct
	summary_answered = answered
	summary_mistakes = mistakes


func set_expedition_result(pearls: int, bonus_points: int, last_answer_feedback: String) -> void:
	last_pearls = pearls
	summary_reward = "Odmena · Perly %d · Bonusové body +%d" % [pearls, bonus_points]
	summary_feedback = last_answer_feedback


func _show_dive_summary() -> void:
	var completed := not summary_reward.is_empty()
	if completed:
		%SummaryHeading.text = "Výprava splnená"
		%SummaryReward.text = summary_reward
		%SummaryReward.show()
		%SummarySubtitle.show()
		%SummaryReplay.show()
		%SummaryDone.text = "Späť do hlavného menu"

	if summary_answered == 0:
		summary_details.add_text("V tomto ponore si ešte neodpovedal na žiadnu otázku.")
	else:
		summary_details.add_text("%d z %d odpovedí správne.\n\n" % [summary_correct, summary_answered])
		if not summary_feedback.is_empty():
			summary_details.add_text(summary_feedback + "\n\n")
		if summary_mistakes.is_empty():
			summary_details.add_text("Všetky odpovede boli správne.")
		else:
			_show_mistake_groups()

	$Branding.hide()
	$Menu.hide()
	$Summary.show()
	var action: Button = %SummaryReplay if completed else %SummaryDone
	action.grab_focus()


func _show_mistake_groups() -> void:
	summary_details.add_text("Otázky na precvičenie\n\n")
	var labels := {}
	for entry in WordGroups.load_questions():
		labels[entry.id] = entry.question.replace("_", entry.answer) if entry.type == "fill_blank" else entry.question + " → " + entry.answer
	for consonant: String in summary_mistakes:
		var words := PackedStringArray()
		var mistakes_count := 0
		for word: String in summary_mistakes[consonant]:
			var count: int = summary_mistakes[consonant][word]
			mistakes_count += count
			var label: String = labels.get(word, word)
			words.append("%s (%d×)" % [label, count] if count > 1 else label)

		summary_details.push_bold()
		summary_details.add_text("%s · %d× nesprávne\n" % [WordGroups.category_name(consonant), mistakes_count])
		summary_details.pop()
		summary_details.add_text("\n".join(words) + "\n\n")


func _on_summary_done_pressed() -> void:
	$Summary.hide()
	$Branding.show()
	$Menu.show()
	$Menu/DiveButton.grab_focus()


func _on_dive_pressed() -> void:
	if WordGroups.load_questions().is_empty():
		_on_settings_pressed()
		return
	get_tree().change_scene_to_file("res://large_dive.tscn")


func _on_tutorial_pressed() -> void:
	get_tree().change_scene_to_file("res://tutorial_dive.tscn")


func _on_tile_boundaries_toggled(enabled: bool) -> void:
	%MenuHint.visible = GameSettings.save_tile_boundaries(enabled) != OK


func _on_settings_pressed() -> void:
	WordGroups.refresh_selection()
	_rebuild_groups()
	_update_selection_hint()
	$Branding.hide()
	$Menu.hide()
	settings.show()
	fullscreen_button.grab_focus()


func _on_fullscreen_toggled(enabled: bool) -> void:
	_set_fullscreen(enabled)
	%DisplaySaveHint.visible = GameSettings.save_fullscreen(enabled) != OK


func _set_fullscreen(enabled: bool) -> void:
	get_window().mode = Window.MODE_FULLSCREEN if enabled else Window.MODE_WINDOWED


func _on_group_toggled(enabled: bool, consonant: String) -> void:
	if enabled:
		WordGroups.selected.append(consonant)
	else:
		WordGroups.selected.erase(consonant)
	_update_selection_hint()


func _on_difficulty_toggled(enabled: bool, difficulty: String) -> void:
	if enabled:
		WordGroups.selected_difficulties.append(difficulty)
	else:
		WordGroups.selected_difficulties.erase(difficulty)
	_update_selection_hint()


func _update_selection_hint() -> void:
	var message := ""
	var no_categories := WordGroups.category_ids().is_empty()
	if no_categories:
		message = "Importuj databázu s aktívnymi otázkami."
	elif WordGroups.selected.is_empty():
		message = "Vyber aspoň jednu kategóriu."
	elif WordGroups.selected_difficulties.is_empty():
		message = "Vyber aspoň jednu obtiažnosť."
	elif WordGroups.load_questions().is_empty():
		message = "Pre tento výber nie sú dostupné otázky. Zmeň výber."
	%SelectionHint.text = message
	%SelectionHint.visible = not message.is_empty()
	done.disabled = not message.is_empty() and not no_categories


func _on_done_pressed() -> void:
	_update_selection_hint()
	if done.disabled:
		return
	if WordGroups.save_selection() != OK:
		%SelectionHint.text = "Výber sa nepodarilo uložiť. Skús to znova."
		%SelectionHint.show()
		return

	%SelectionHint.hide()
	_update_dive_button()
	settings.hide()
	$Branding.show()
	$Menu.show()
	$Menu/SettingsButton.grab_focus()
