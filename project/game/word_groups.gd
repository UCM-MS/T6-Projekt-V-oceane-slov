extends RefCounted

const GameSettings = preload("res://game_settings.gd")
const WordDatabase = preload("res://word_database.gd")

const PRACTICE_CHANCE := 0.35
const REQUIRED_CORRECT := 2

static var selected: Array[String] = []
static var selected_difficulties: Array[String] = WordDatabase.DIFFICULTIES.duplicate()
static var correct_needed: Dictionary[String, int] = {}


static func load_selection() -> void:
	selected = _load_valid_selection("consonants", category_ids())
	selected_difficulties = _load_valid_selection("difficulties", WordDatabase.available_difficulties())
	if not has_questions():
		select_all()


static func select_all() -> void:
	selected = category_ids()
	selected_difficulties = WordDatabase.available_difficulties()


static func category_ids() -> Array[String]:
	var result: Array[String] = []
	for category in WordDatabase.available_categories():
		result.append(category["id"])
	return result


static func refresh_selection() -> void:
	var available := category_ids()
	selected = selected.filter(func(id: String) -> bool: return id in available)
	if selected.is_empty():
		selected = available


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


static func has_questions() -> bool:
	# V menu stačí prvá zhoda. Celú sadu načítame až pri ponore.
	return not WordDatabase.questions_for(selected, selected_difficulties, 1).is_empty()


static func load_questions() -> Array[Dictionary]:
	return WordDatabase.questions_for(selected, selected_difficulties)


static func pick_question(pool: Array[Dictionary]) -> Dictionary:
	if not correct_needed.is_empty() and randf() < PRACTICE_CHANCE:
		var practice := pool.filter(func(entry: Dictionary) -> bool:
			return correct_needed.has(entry["id"])
		)
		if not practice.is_empty():
			return practice.pick_random()
	return pool.pick_random()


static func record_answer(question_id: String, correct: bool) -> bool:
	if not correct:
		correct_needed[question_id] = REQUIRED_CORRECT
	elif correct_needed.has(question_id):
		correct_needed[question_id] -= 1
		if correct_needed[question_id] == 0:
			correct_needed.erase(question_id)
			return true
	return false
