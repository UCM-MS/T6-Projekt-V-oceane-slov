extends Control

const SettingsSheet = preload("res://menu/settings_sheet.gd")
const Paper = preload("res://menu/paper.gd")
const WordGroups = preload("res://word_groups.gd")
const GameSettings = preload("res://game_settings.gd")
const WordDatabase = preload("res://word_database.gd")

const Collection = preload("res://shark_collection.gd")
var summary_correct := 0
var summary_answered := -1
var summary_mistakes: Dictionary[String, Dictionary] = {}
var summary_reward := ""
var summary_feedback := ""

@onready var settings: SettingsSheet = $Settings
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
	for state in ["normal", "hover", "pressed"]:
		%Shop.get_theme_stylebox(state).content_margin_right = 14
	$ShopSheet.balance_changed.connect(_refresh_balance)
	%Shop.pressed.connect(_toggle_shop.bind(true))
	%ShopBack.pressed.connect(_toggle_shop.bind(false))
	_refresh_balance()
	%Sound.pressed.connect(_toggle_sound)
	$Menu/QuitButton.pressed.connect(get_tree().quit)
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


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if $ShopSheet.visible:
		_toggle_shop(false)
	elif $Summary.visible:
		_on_summary_done_pressed()
	elif settings.visible:
		_on_done_pressed()
	else:
		return
	get_viewport().set_input_as_handled()


func _refresh_balance() -> void:
	%Count.text = str(Collection.pearls)


func _toggle_shop(open: bool) -> void:
	$ShopSheet.visible = open
	$Menu.visible = not open
	%Shop.visible = not open
	if open:
		$ShopSheet.select_skin(Collection.selected)
	else:
		%Shop.grab_focus()


func _toggle_sound() -> void:
	AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
	_update_sound_icon()


func _update_sound_icon() -> void:
	var muted := AudioServer.is_bus_mute(0)
	%Sound.icon = preload("res://menu/silent.svg") if muted else preload("res://menu/sound.svg")
	%Sound.tooltip_text = "Zapnúť zvuk" if muted else "Stíšiť zvuk"


func _rebuild_difficulties() -> void:
	_clear_choices(difficulties)
	for difficulty in WordGroups.available_difficulties():
		var button := settings.choice(difficulty.capitalize(), difficulty in WordGroups.selected_difficulties, 142)
		button.toggled.connect(_on_difficulty_toggled.bind(difficulty))
		difficulties.add_child(button)


func _clear_choices(container: Container) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _rebuild_groups() -> void:
	_clear_choices(groups)
	var categories := WordDatabase.available_categories()
	var short_names := categories.all(func(item: Dictionary) -> bool:
		return item.name.begins_with("Po ") and item.name.length() == 4
	)
	var width := 59 if short_names else 230
	groups.columns = 7 if short_names else 2
	if not short_names and categories.any(func(item: Dictionary) -> bool:
		return item.name.length() > 19
	):
		groups.columns = 1
		width = 450
	for category in categories:
		var label: String = category.name.trim_prefix("Po ") if short_names else category.name
		var button := settings.choice(label, category.id in WordGroups.selected, width)
		button.tooltip_text = category.name
		button.accessibility_name = category.name
		button.toggled.connect(_on_group_toggled.bind(category.id))
		groups.add_child(button)


func _update_dive_button() -> void:
	var no_questions := WordGroups.load_questions().is_empty()
	$Menu/DiveButton.disabled = no_questions
	$Menu/DiveButton.tooltip_text = "Vyber dostupné kategórie a obtiažnosti v nastaveniach." if no_questions else ""
	%SummaryReplay.disabled = no_questions


func _on_dictionary_pressed() -> void:
	settings.hide()
	$DictionaryManager.open()


func _on_dictionary_closed() -> void:
	WordGroups.refresh_selection()
	_rebuild_difficulties()
	_rebuild_groups()
	_update_selection_hint()
	_update_dive_button()
	_show_settings()
	%DictionaryButton.grab_focus()


func set_dive_summary(correct: int, answered: int, mistakes: Dictionary[String, Dictionary]) -> void:
	summary_correct = correct
	summary_answered = answered
	summary_mistakes = mistakes


func set_expedition_result(pearls: int, bonus_points: int, last_answer_feedback: String) -> void:
	summary_reward = "Odmena · Perly %d · Bonusové body +%d" % [pearls, bonus_points]
	if pearls == 0:
		summary_reward = "Perlu sa nepodarilo uložiť."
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

	Paper.style_panel($Summary)
	Paper.add_portrait($Summary, Vector2(-142, 204))
	Paper.style_button(%SummaryReplay, Paper.GOLD, 18)
	Paper.style_button(%SummaryDone, Paper.CORAL, 18)
	%SummaryReward.add_theme_color_override("font_color", Color("116856"))
	$Menu.hide()
	%Shop.hide()
	%Pearls.hide()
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
	%Shop.show()
	%Pearls.show()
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
	_show_settings()
	fullscreen_button.grab_focus()


func _show_settings() -> void:
	$Menu.hide()
	$Branding.show()
	%Shop.hide()
	%Pearls.hide()
	settings.show()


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
	%Shop.show()
	%Pearls.show()
	$Branding.show()
	$Menu.show()
	$Menu/SettingsButton.grab_focus()
