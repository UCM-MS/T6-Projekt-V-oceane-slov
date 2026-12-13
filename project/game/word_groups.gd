extends RefCounted

const GameSettings = preload("res://game_settings.gd")
const WordDatabase = preload("res://word_database.gd")

const DIFFICULTIES: Array[String] = WordDatabase.DIFFICULTIES
const PRACTICE_CHANCE := 0.35
const REQUIRED_CORRECT := 2

static var selected: Array[String] = []
static var selected_difficulties: Array[String] = DIFFICULTIES.duplicate()
static var correct_needed: Dictionary[String, int] = {}


static func load_selection() -> void:
	selected = _load_valid_selection("consonants", category_ids())
	selected_difficulties = _load_valid_selection("difficulties", available_difficulties())
	if load_questions().is_empty():
		select_all()


static func available_difficulties() -> Array[String]:
	var used := {}
	for category in WordDatabase.categories():
		if category.enabled:
			for q: Dictionary in category.questions:
				used[q.difficulty] = true
	return DIFFICULTIES.filter(func(level: String) -> bool: return used.has(level))


static func select_all() -> void:
	selected = category_ids()
	selected_difficulties = available_difficulties()


static func category_ids() -> Array[String]:
	var result: Array[String] = []
	for category in WordDatabase.available_categories():
		result.append(category["id"])
	return result


static func category_name(id: String) -> String:
	var category := WordDatabase.category(id)
	return category["name"] if not category.is_empty() else id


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


static func load_questions() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for category in WordDatabase.categories():
		if not category["enabled"] or category["id"] not in selected:
			continue
		for entry: Dictionary in category["questions"]:
			if entry["difficulty"] not in selected_difficulties:
				continue
			entry["category"] = category["id"]
			result.append(entry)
	return result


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
