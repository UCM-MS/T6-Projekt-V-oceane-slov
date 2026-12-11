extends RefCounted

const GameSettings = preload("res://game_settings.gd")

const GROUPS: Array[String] = ["b", "m", "p", "r", "s", "v", "z"]
const DIFFICULTIES: Array[String] = ["easy", "medium", "hard"]
const WORDS_PATH := "res://selected_words.json"
const PRACTICE_CHANCE := 0.35
const REQUIRED_CORRECT := 2

static var selected: Array[String] = GROUPS.duplicate()
static var selected_difficulties: Array[String] = DIFFICULTIES.duplicate()
static var correct_needed: Dictionary[String, int] = {}


static func load_selection() -> void:
	selected = _load_valid_selection("consonants", GROUPS)
	selected_difficulties = _load_valid_selection("difficulties", DIFFICULTIES)


static func _load_valid_selection(key: String, allowed: Array[String]) -> Array[String]:
	var saved: Variant = GameSettings.get_value("quiz", key, [])
	if not saved is Array:
		return allowed.duplicate()

	var valid: Array[String] = []
	for value in allowed:
		if value in saved:
			valid.append(value)
	return allowed.duplicate() if valid.is_empty() else valid


static func save_selection() -> Error:
	var error := GameSettings.set_value("quiz", "consonants", selected)
	if error != OK:
		return error
	return GameSettings.set_value("quiz", "difficulties", selected_difficulties)


static func load_questions() -> Array[Dictionary]:
	var database: Variant = JSON.parse_string(FileAccess.get_file_as_string(WORDS_PATH))
	var result: Array[Dictionary] = []
	if database is Dictionary:
		for consonant in selected:
			for entry: Dictionary in database.get(consonant, []):
				if entry.get("difficulty", "") not in selected_difficulties:
					continue
				entry["consonant"] = consonant
				result.append(entry)
	return result


static func pick_question(pool: Array[Dictionary]) -> Dictionary:
	if not correct_needed.is_empty() and randf() < PRACTICE_CHANCE:
		var practice := pool.filter(func(entry: Dictionary) -> bool:
			return correct_needed.has(entry["word"])
		)
		if not practice.is_empty():
			return practice.pick_random()
	return pool.pick_random()


static func record_answer(word: String, correct: bool) -> bool:
	if not correct:
		correct_needed[word] = REQUIRED_CORRECT
	elif correct_needed.has(word):
		correct_needed[word] -= 1
		if correct_needed[word] == 0:
			correct_needed.erase(word)
			return true
	return false
