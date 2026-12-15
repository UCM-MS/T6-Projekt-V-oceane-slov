extends SceneTree

const Database = preload("res://word_database.gd")
const WordGroups = preload("res://word_groups.gd")
const Settings = preload("res://game_settings.gd")

var failures: Array[String] = []
var checks := 0
var screenshots := false


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


func total() -> int:
	var result := 0
	for category in Database.categories():
		result += category["questions"].size()
	return result


func snapshot() -> String:
	return JSON.stringify(Database.export_document())


func picture(name: String) -> void:
	if screenshots:
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://" + name + ".png")


func _run() -> void:
	var test_root := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("test-root="):
			test_root = argument.trim_prefix("test-root=").replace("\\", "/").trim_suffix("/")
		screenshots = screenshots or argument == "screenshots"
	var user_dir := OS.get_user_data_dir().replace("\\", "/")
	if test_root.is_empty() or not user_dir.begins_with(test_root + "/"):
		push_error("Use an isolated APPDATA directory and pass -- test-root=<that directory>.")
		quit(1)
		return
	print("Isolated test data: ", user_dir)
	root.gui_embed_subwindows = true
	for path in [Database.USER_PATH, Database.USER_PATH + ".bak", Database.USER_PATH + ".tmp", Settings.SETTINGS_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	Database._loaded = false
	Database._categories.clear()
	Database.load_warning = ""
	var bundled := Database.read_import(Database.BUNDLED_PATH)
	check(bundled["ok"], "Bundled dictionary validates")
	if not bundled["ok"]:
		print(bundled)
		quit(1)
		return
	check(Database.categories().size() == 7 and total() == 251, "All original words load")
	WordGroups.load_selection()
	check(WordGroups.load_questions().size() == 251, "Default pool includes all words")

	var original := snapshot()
	var sample_question := WordGroups.load_questions()[0]
	sample_question.options[0] = "changed"
	check(snapshot() == original, "Game questions are independent of stored questions")

	var groups := WordGroups.category_ids()
	var combinations := 0
	for consonants in range(1, 1 << groups.size()):
		WordGroups.selected.clear()
		for i in groups.size():
			if consonants & (1 << i):
				WordGroups.selected.append(groups[i])
		for difficulties in range(1, 8):
			WordGroups.selected_difficulties.clear()
			for i in Database.DIFFICULTIES.size():
				if difficulties & (1 << i):
					WordGroups.selected_difficulties.append(Database.DIFFICULTIES[i])
			var expected := 0
			for category in bundled["categories"]:
				if category["id"] in WordGroups.selected:
					for entry: Dictionary in category["questions"]:
						if entry["difficulty"] in WordGroups.selected_difficulties:
							expected += 1
			check(WordGroups.load_questions().size() == expected, "Filtered pool matches database")
			check(WordGroups.has_questions() == (expected > 0), "Availability matches filtered pool")
			combinations += 1
	print("Validated filter combinations: ", combinations)
	WordGroups.load_selection()

	var card = load("res://quiz_card.tscn").instantiate()
	root.add_child(card)
	for entry in WordGroups.load_questions():
		card.open_question(entry, "", "", "")
		check(card.options.has(entry.answer), "Correct button")
		card.reveal_answer(entry.answer, entry.answer, entry.explanation, false)
	card.free()
	var menu = load("res://start.tscn").instantiate()
	root.add_child(menu)
	menu._on_dictionary_pressed()
	var manager = menu.get_node("DictionaryManager")
	await picture("transfer")
	check(manager.importer.access == FileDialog.ACCESS_FILESYSTEM, "Filesystem dialog")
	manager._export("user://original")
	check(Database.read_import("user://original.json").ok, "v2 export")
	var initial := snapshot()
	var sample := OS.get_cmdline_user_args()[1]
	manager._preview(sample)
	check(manager.confirm.visible and snapshot() == initial, "Review before replace")
	manager.confirm.hide()
	manager._apply()
	manager.close()
	check(total() == 3 and WordGroups.load_questions().size() == 3, "Imported pool")
	check(menu.groups.get_child_count() == 1, "Dynamic category")
	var group: Button = menu.groups.get_child(0)
	group.button_pressed = false
	check(WordGroups.selected.is_empty() and menu.done.disabled, "Empty selection after import")
	group.button_pressed = true
	check(WordGroups.has_questions() and not menu.done.disabled, "Restored category")
	var difficulty: Button = menu.difficulties.get_child(0)
	var level_count := WordGroups.selected_difficulties.size()
	difficulty.button_pressed = false
	check(WordGroups.selected_difficulties.size() == level_count - 1, "Difficulty after import")
	difficulty.button_pressed = true
	check(WordGroups.load_questions().size() == 3, "Restored difficulty")
	menu.free()
	var saved := snapshot()
	Database._loaded = false
	check(snapshot() == saved, "Persistence")
	if OS.get_cmdline_user_args().size() > 2 and OS.get_cmdline_user_args()[2].ends_with(".json"):
		var editor := Database.read_import(OS.get_cmdline_user_args()[2])
		check(editor.ok and editor.categories[0].questions[0].answer == "Severný ľadový oceán", "Browser export")
	var q: Dictionary = Database.categories()[0].questions[0]
	for change in [{"options": ["a","b","c"]}, {"options":["56","56","3","4"]}, {"answer":"invalid"}, {"id":""}, {"question":"W".repeat(420)}, {"options":["W".repeat(65),"56","3","4"]}, {"type":"fill_blank"}]:
		check(not Database.validate_question(q.merged(change,true)).ok, "Reject bad input")
	var duplicate := Database.categories()
	duplicate[0].questions.append(q)
	check(not Database.apply_import(duplicate).ok and snapshot() == saved, "Duplicate id")
	check(not Database.parse_json("{").ok, "Malformed input")
	var legacy := {"b":[{"word":"byť","sentence":"Chcem b_ť.","answer":"y","difficulty":"hard","hint":"Test","explanation":"Test"}]}
	check(Database.parse_json(JSON.stringify(legacy)).ok, "Legacy")
	check(Database.parse_json(JSON.stringify({"version":1,"categories":[{"name":"Po B","words":legacy.b}]})).ok, "v1")
	var dive = load("res://large_dive.tscn").instantiate()
	root.add_child(dive)
	dive.set_physics_process(false)
	dive.shark.set_physics_process(false)
	dive._start_challenge(dive.quest.current_challenge(), dive._on_challenge_finished)
	check(dive.current_question.id in ["m1","m2","m3"], "Quest")
	for entry in WordGroups.load_questions():
		dive.current_question = entry
		dive.quiz.open_question(entry,"","", "")
		await picture(entry.id)
		dive.quiz.options[entry.answer].pressed.emit()
		check(dive.answer_correct and not dive.quiz.accepts_answer, "Fresh choices")
	var long_q := WordGroups.load_questions()[0].duplicate(true)
	long_q.options = ["Severný ľadový oceán planéty","Tichý oceán","Indický oceán","Atlantický oceán"]
	long_q.answer = long_q.options[0]
	long_q.question = "Ktorý oceán je najmenší?"
	dive.current_question = long_q
	dive.quiz.open_question(long_q, "", "", "")
	await process_frame
	await process_frame
	await picture("long")
	check(dive.quiz.answers.size.y <= 136, "Fit two rows")
	dive.quiz.options["Tichý oceán"].pressed.emit()
	check(not dive.answer_correct and WordGroups.correct_needed.has(q.id), "Incorrect choice")
	paused = false
	dive.free()
	var tutorial = load("res://tutorial_dive.tscn").instantiate()
	root.add_child(tutorial)
	tutorial._open_question()
	tutorial._continue_swimming()
	check(tutorial.quiz.options.has("y"), "Fixed tutorial")
	paused = false
	tutorial.free()
	check(Database.apply_import(bundled.categories).ok, "Replace")
	var file := FileAccess.open(Database.USER_PATH, FileAccess.WRITE)
	file.store_string("bad")
	file.close()
	Database._loaded = false
	check(snapshot() == saved, "Backup recovery")
	print("Checks: %d; failures: %d" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
