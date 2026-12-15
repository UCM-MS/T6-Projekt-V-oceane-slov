extends RefCounted

## An explicit import overrides only the current package, never another class set.
const BUNDLED_PATH := "res://selected_words.json"
const USER_PATH := "user://word_database.json"
const MAX_FILE_BYTES := 5_000_000
const MAX_CATEGORIES := 100
const MAX_QUESTIONS := 10_000
const DIFFICULTIES: Array[String] = ["easy", "medium", "hard"]

static var _local_path := USER_PATH
static var _categories: Array[Dictionary] = []
static var _loaded := false
static var load_warning := ""


static func _failure(message: String) -> Dictionary:
	return {"ok": false, "error": message}


static func _key(text: String) -> String:
	return text.strip_edges().to_lower()


static func _new_id() -> String:
	return "category_" + Crypto.new().generate_random_bytes(12).hex_encode()


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var result: Dictionary
	_local_path = USER_PATH
	var fallback := BUNDLED_PATH
	if not OS.has_feature("editor"):
		var folder := OS.get_executable_path().get_base_dir()
		if OS.has_feature("macos"):
			folder = folder.path_join("../../..").simplify_path()
		var package := folder.path_join("questions.json")
		if FileAccess.file_exists(package):
			result = read_import(package)
			if result.ok:
				print("Loaded questions.json: ", result.categories.size(), " categories")
				fallback = package
				_local_path = "user://questions_" + FileAccess.get_sha256(package) + ".json"
			else:
				load_warning = "Pribalený questions.json je neplatný. " + result.error
				result = {}
	if FileAccess.file_exists(_local_path):
		result = read_import(_local_path)
		if not result["ok"]:
			load_warning = "Lokálnu databázu sa nepodarilo načítať. "
			if FileAccess.file_exists(_local_path + ".bak"):
				result = read_import(_local_path + ".bak")
			if result["ok"]:
				load_warning += "Používam poslednú zálohu."
			else:
				load_warning += "Používam predvolenú databázu."
	if result.is_empty() or not result["ok"]:
		result = read_import(fallback)
	if result["ok"]:
		_categories.assign(result["categories"])
	else:
		load_warning = "Databázu sa nepodarilo načítať: " + result["error"]


static func categories() -> Array[Dictionary]:
	ensure_loaded()
	return _categories.duplicate(true)


static func category_name(id: String) -> String:
	ensure_loaded()
	for item in _categories:
		if item.id == id:
			return item.name
	return id


static func available_difficulties() -> Array[String]:
	ensure_loaded()
	var used := {}
	for category in _categories:
		if category.enabled:
			for question: Dictionary in category.questions:
				used[question.difficulty] = true
	return DIFFICULTIES.filter(func(level: String) -> bool: return used.has(level))


static func questions_for(ids: Array[String], levels: Array[String], limit := 0) -> Array[Dictionary]:
	ensure_loaded()
	var result: Array[Dictionary] = []
	for category in _categories:
		if not category.enabled or category.id not in ids:
			continue
		for entry: Dictionary in category.questions:
			if entry.difficulty not in levels:
				continue
			# Hra pridáva kategóriu iba do kópie, aby sa nezmenil export JSON.
			var question := entry.duplicate(true)
			question.category = category.id
			result.append(question)
			if result.size() == limit:
				return result
	return result


static func available_categories() -> Array[Dictionary]:
	ensure_loaded()
	var result: Array[Dictionary] = []
	for item in _categories:
		if item["enabled"] and not item["questions"].is_empty():
			result.append({"id": item["id"], "name": item["name"]})
	return result


## Reserve space for the result mark. Use the same font and line breaks as the card.
static func answer_layout(options: Array) -> Dictionary:
	var font := ThemeDB.fallback_font
	for size in [36, 30, 26, 22, 20, 18]:
		var lines: Array[String] = []
		for option: String in options:
			var wrapped := option
			if font.get_string_size(option, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > 212:
				wrapped = ""
				if size <= 20:
					for i in option.length():
						if option[i] != " ":
							continue
						var first := option.left(i)
						var last := option.substr(i + 1)
						if maxf(font.get_string_size(first, 0, -1, size).x, font.get_string_size(last, 0, -1, size).x) <= 212:
							wrapped = first + "\n" + last
							break
			if wrapped.is_empty():
				break
			lines.append(wrapped)
		if lines.size() == 4:
			return {"size": size, "lines": lines}
	return {}


static func question_size(q: Dictionary) -> int:
	var font := ThemeDB.fallback_font
	var text: String = q["question"]
	for size in [32, 28, 24, 22, 20, 18]:
		var fits := true
		for variant: String in [text, text.replace("_", q["answer"])]:
			var measured := font.get_multiline_string_size(variant, HORIZONTAL_ALIGNMENT_LEFT, 570, size)
			if measured.y > 88 or measured.x > 585:
				fits = false
				break
		if fits:
			return size
	return 0


static func validate_question(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return _failure("Otázka musí byť objekt.")
	var q := {}
	var limits := {"id": 180, "question": 500, "hint": 1000, "explanation": 2000}
	for field: String in limits:
		var value: Variant = raw.get(field)
		if not value is String or value.strip_edges().is_empty() or value.length() > limits[field]:
			return _failure("Chýbajúci alebo príliš dlhý údaj: " + field)
		q[field] = value.strip_edges()
	if raw.get("type") not in ["fill_blank", "multiple_choice"] or raw.get("difficulty") not in DIFFICULTIES:
		return _failure("Neznámy typ alebo obtiažnosť otázky.")
	q["type"] = raw.type
	q["difficulty"] = raw.difficulty
	if q.question.count("_") != (1 if q.type == "fill_blank" else 0):
		return _failure("Iba doplňovačka musí obsahovať práve jeden znak _.")
	if not raw.get("options") is Array or raw.options.size() != 4:
		return _failure("Zadaj štyri odpovede.")
	q["options"] = []
	for choice: Variant in raw.options:
		if not choice is String or choice.length() > 80 or choice.strip_edges().is_empty() or choice.contains("\n") or choice.contains("\r") or choice.contains("\t"):
			return _failure("Neplatná odpoveď.")
		var option: String = choice.strip_edges()
		if option in q.options:
			return _failure("Odpovede sa opakujú.")
		q.options.append(option)
	if raw.get("answer") not in q.options:
		return _failure("Správna odpoveď musí byť jednou z možností.")
	q["answer"] = raw.answer
	if answer_layout(q.options).is_empty() or question_size(q) == 0:
		return _failure("Skráť otázku alebo odpovede, aby sa zmestili do okna.")
	return {"ok": true, "question": q}


static func parse_json(text: String) -> Dictionary:
	if text.to_utf8_buffer().size() > MAX_FILE_BYTES:
		return _failure("Súbor je príliš veľký. Maximum je 5 MB.")
	var parser := JSON.new()
	if parser.parse(text.trim_prefix("\ufeff")) != OK:
		return _failure("Neplatný JSON na riadku %d: %s" % [parser.get_error_line() + 1, parser.get_error_message()])
	return _validate_document(parser.data)


static func read_import(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _failure("Súbor sa nepodarilo otvoriť: " + error_string(FileAccess.get_open_error()))
	if file.get_length() > MAX_FILE_BYTES:
		return _failure("Súbor je príliš veľký. Maximum je 5 MB.")
	return parse_json(file.get_as_text())


static func _validate_document(data: Variant) -> Dictionary:
	if not data is Dictionary or data.is_empty():
		return _failure("JSON musí obsahovať objekt s kategóriami.")
	var incoming: Array = []
	var legacy: bool = data.get("version") != 2
	var field := "words" if legacy else "questions"
	var question_ids := {}
	if data.has("categories"):
		if (data.get("version") != 1 and data.get("version") != 2) or not data["categories"] is Array:
			return _failure("Nepodporovaný formát alebo verzia databázy.")
		incoming = data["categories"]
	else:
		# Compatibility with the original selected_words.json (b, m, p, ...).
		for key: String in data:
			incoming.append({"id": key, "name": "Po " + key.to_upper() if key.length() == 1 else key, "words": data[key]})
	if incoming.size() > MAX_CATEGORIES:
		return _failure("Databáza môže mať najviac %d kategórií." % MAX_CATEGORIES)
	var result: Array[Dictionary] = []
	var names := {}
	var ids := {}
	var question_count := 0
	for raw: Variant in incoming:
		if not raw is Dictionary or not raw.get("name") is String or not raw.get(field) is Array:
			return _failure("Každá kategória musí mať názov a zoznam otázok.")
		var name: String = raw["name"].strip_edges()
		if name.is_empty() or name.length() > 32 or names.has(_key(name)):
			return _failure("Názov kategórie musí byť jedinečný a mať 1 až 32 znakov.")
		names[_key(name)] = true
		var id: Variant = raw.get("id", _new_id())
		if not id is String or id.strip_edges().is_empty() or id.length() > 80 or ids.has(id):
			return _failure("Neplatný alebo opakovaný identifikátor kategórie.")
		ids[id] = true
		if not raw.get("enabled", true) is bool:
			return _failure("Viditeľnosť kategórie musí byť true alebo false.")
		var questions: Array[Dictionary] = []
		for entry: Variant in raw[field]:
			question_count += 1
			if question_count > MAX_QUESTIONS:
				return _failure("Najviac %d otázok." % MAX_QUESTIONS)
			if legacy:
				if not entry is Dictionary or not entry.get("word") is String or entry.word.strip_edges().is_empty():
					return _failure("Chýba pôvodné slovo.")
				entry = {"id": id + "_" + entry.word, "type": "fill_blank", "question": entry.get("sentence"),
					"options": ["i", "í", "y", "ý"], "answer": entry.get("answer"), "difficulty": entry.get("difficulty"),
					"hint": entry.get("hint"), "explanation": entry.get("explanation")}
			var checked := validate_question(entry)
			if not checked["ok"]:
				return _failure("%s · %d: %s" % [name, questions.size() + 1, checked["error"]])
			var q: Dictionary = checked["question"]
			if question_ids.has(q.id):
				return _failure("Opakované ID otázky: " + q.id)
			question_ids[q.id] = true
			questions.append(q)
		result.append({"id": id, "name": name, "enabled": raw.get("enabled", true), "questions": questions})
	return {"ok": true, "categories": result}


static func _write_json(path: String, data: Dictionary, backup := false) -> Dictionary:
	var text := JSON.stringify(data, "  ") + "\n"
	if text.to_utf8_buffer().size() > MAX_FILE_BYTES:
		return _failure("Databáza je príliš veľká na uloženie. Maximum je 5 MB.")
	var temporary := path + "." + _new_id() + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return _failure("Súbor sa nepodarilo uložiť: " + error_string(FileAccess.get_open_error()))
	file.store_string(text)
	file.flush()
	var error := file.get_error()
	file.close()
	if error == OK and backup and FileAccess.file_exists(path):
		# After recovery, keep the valid backup instead of replacing it with a corrupt primary.
		if read_import(path)["ok"] or not FileAccess.file_exists(path + ".bak"):
			error = DirAccess.copy_absolute(path, path + ".bak")
	if error == OK:
		error = DirAccess.rename_absolute(temporary, path)
	if error != OK:
		DirAccess.remove_absolute(temporary)
		return _failure("Súbor sa nepodarilo uložiť: " + error_string(error))
	return {"ok": true}


static func apply_import(next: Array[Dictionary]) -> Dictionary:
	var checked := _validate_document({"version": 2, "categories": next})
	if not checked["ok"]:
		return checked
	ensure_loaded()
	var saved := _write_json(_local_path, {"version": 2, "categories": checked["categories"]}, true)
	if saved["ok"]:
		_categories.assign(checked["categories"])
		load_warning = ""
	return saved


static func export_document() -> Dictionary:
	return {"version": 2, "categories": categories()}


static func export_file(path: String) -> Dictionary:
	ensure_loaded()
	var resolved := ProjectSettings.globalize_path(path).simplify_path().to_lower()
	for reserved in [_local_path, _local_path + ".bak", _local_path + ".tmp", BUNDLED_PATH]:
		if resolved == ProjectSettings.globalize_path(reserved).simplify_path().to_lower():
			return _failure("Vyber iný súbor než internú databázu hry.")
	return _write_json(path, export_document())
