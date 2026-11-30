extends Node2D

const ENCOUNTER_DISTANCE := 68.0
const WordGroups = preload("res://word_groups.gd")
const START_SCENE := preload("res://start.tscn")
const Fish = preload("res://quiz_fish.gd")
const Crab = preload("res://quiz_crab.gd")
const Jellyfish = preload("res://quiz_jellyfish.gd")
const FISH_SCENE := preload("res://quiz_fish.tscn")
const FISH_SWIM_ANIMATIONS := [&"angelfish", &"butterflyfish", &"herring"]
const CREATURES_PER_SECTION := {
	FISH_SCENE: 2,
	preload("res://quiz_crab.tscn"): 1,
	preload("res://quiz_jellyfish.tscn"): 1,
}
const SPAWN_DISTANCE := 190.0

var active_creature: Fish
var resolving_answer := false
var answer_correct := false
var creatures: Array[Fish] = []

var question_pool: Array[Dictionary] = []
var current_question: Dictionary = {}

var question_index := 0
var score := 0
var bonus_points := 0
var pearls := 0
var mistakes: Dictionary[String, Dictionary] = {}

## A task of several questions (e.g. the captain's log); empty during normal swimming.
## Keys: title, item, count, needed, intro, answered, correct, used, on_finish, result.
var challenge := {}

@onready var shark = $Shark
@onready var quiz: CanvasLayer = $Quiz
@onready var question_label: Label = %Question
@onready var progress: Label = %Progress
@onready var answers: HBoxContainer = %Answers
@onready var hint_button: Button = %HintButton
@onready var hint_label: Label = %HintLabel
@onready var feedback: Label = %Feedback
@onready var continue_button: Button = %Continue


func _load_questions() -> bool:
	question_pool = WordGroups.load_questions()
	if question_pool.is_empty():
		push_error("Slovník neobsahuje otázky pre zvolené skupiny.")
		set_physics_process(false)
		progress.text = "Otázky sa nepodarilo načítať."
		return false
	return true


func _start_encounters(bounds: Rect2, section_count: int, seabed: PackedVector2Array,
		swim_floor: PackedVector2Array) -> void:
	if not _load_questions():
		return
	var section_width := bounds.size.x / section_count
	for section in range(section_count):
		var section_bounds := bounds
		section_bounds.position.x += section_width * section
		section_bounds.size.x = section_width
		for scene in CREATURES_PER_SECTION:
			for index in range(CREATURES_PER_SECTION[scene]):
				var creature := scene.instantiate() as Fish
				creature.swim_bounds = section_bounds
				creature.floor_profile = seabed if creature is Crab else swim_floor
				$Creatures.add_child(creature)
				if scene == FISH_SCENE:
					creature.play_swim_animation(FISH_SWIM_ANIMATIONS[(section + index) % FISH_SWIM_ANIMATIONS.size()])
				creatures.append(creature)
				_place_creature(creature)
	_update_progress()


func _place_creature(creature: Fish) -> void:
	var bounds := creature.swim_bounds
	var far_x := bounds.end.x if shark.position.x < bounds.get_center().x else bounds.position.x
	var far_position := Vector2(far_x, bounds.get_center().y)
	for attempt in range(24):
		var x := randf_range(bounds.position.x, bounds.end.x)
		var candidate := Vector2(x, randf_range(bounds.position.y, creature.swim_floor_y(x, bounds)))
		var distance: float = candidate.distance_to(shark.position)
		if creature is Crab:
			distance = absf(candidate.x - shark.position.x)
		if distance >= SPAWN_DISTANCE:
			far_position = candidate
			break
	if creature is Crab:
		creature.place_on_floor(far_position.x)
	else:
		creature.position = _keep_above_floor(creature, far_position)


func _keep_above_floor(creature: Fish, point: Vector2) -> Vector2:
	point.y = minf(point.y, creature.swim_floor_y(point.x, creature.swim_bounds))
	return point


func _update_progress() -> void:
	var accuracy := "—"
	if question_index > 0:
		accuracy = ("%.1f" % (100.0 * score / question_index)).replace(".", ",") + " %"
	progress.text = "Zodpovedané: %d   Body: %d   Úspešnosť: %s" % [question_index, score + bonus_points, accuracy]
	if pearls > 0:
		progress.text += "   Perly: %d" % pearls


func _physics_process(delta: float) -> void:
	for creature in creatures:
		creature.swim(delta, creature.swim_bounds)
		if not shark.airborne and shark.position.distance_squared_to(creature.position) <= ENCOUNTER_DISTANCE * ENCOUNTER_DISTANCE:
			var sight := PhysicsRayQueryParameters2D.create(shark.position, creature.position, 1)
			if not get_world_2d().direct_space_state.intersect_ray(sight).is_empty():
				continue
			active_creature = creature
			_open_question()
			break


func _open_question() -> void:
	set_physics_process(false)
	shark.pause_swimming()
	current_question = _pick_question()
	question_label.text = "Doplň i, í, y alebo ý.\n" + current_question["sentence"]
	if not challenge.is_empty():
		var heading := "%s – %s %d/%d" % [challenge["title"], challenge["item"],
				challenge["answered"] + 1, challenge["count"]]
		if challenge["answered"] == 0:
			heading += "\n" + challenge["intro"]
		question_label.text = heading + "\n\n" + question_label.text
	hint_label.text = current_question["hint"]
	hint_label.hide()
	hint_button.show()
	answers.show()
	feedback.hide()
	continue_button.hide()
	quiz.show()
	%AnswerI.grab_focus()


func _pick_question() -> Dictionary:
	if challenge.is_empty():
		return WordGroups.pick_question(question_pool)
	# Avoid asking the same word twice within one task.
	var question := WordGroups.pick_question(question_pool)
	for attempt in range(10):
		if not question["word"] in challenge["used"]:
			break
		question = WordGroups.pick_question(question_pool)
	challenge["used"].append(question["word"])
	return question


## Asks several questions in a row; on_finish(passed: bool) returns a message
## and whether the player can retry the task immediately.
func _start_challenge(config: Dictionary, on_finish: Callable) -> void:
	challenge = config.duplicate()
	challenge["on_finish"] = on_finish
	_restart_challenge()


func _restart_challenge() -> void:
	challenge["answered"] = 0
	challenge["correct"] = 0
	challenge["used"] = []
	challenge.erase("result")
	_open_question()


func _record_challenge_answer() -> void:
	challenge["answered"] += 1
	if answer_correct:
		challenge["correct"] += 1
	var remaining: int = challenge["count"] - challenge["answered"]
	var can_still_pass: bool = challenge["correct"] + remaining >= challenge["needed"]
	if remaining > 0 and can_still_pass:
		continue_button.text = "Ďalej"
		return
	var passed: bool = challenge["correct"] >= challenge["needed"]
	var result: Dictionary = challenge["on_finish"].call(passed)
	challenge["result"] = result
	feedback.text += "\n\n" + result["message"]
	continue_button.text = "Skúsiť znova" if result["retry"] else "Pokračovať v plávaní"


func _reveal_hint() -> void:
	hint_button.hide()
	hint_label.show()
	%AnswerI.grab_focus()


func _show_answer(letter: String) -> void:
	if resolving_answer or not answers.visible:
		return

	answers.hide()
	hint_button.hide()
	hint_label.hide()
	var entry := current_question
	answer_correct = letter == entry["answer"]
	var mastered := WordGroups.record_answer(entry["word"], answer_correct)
	if answer_correct:
		score += 1
		feedback.text = "Správne! %s (+1 bod)" % entry["word"]
	else:
		var words: Dictionary = mistakes.get_or_add(entry["consonant"], {})
		words[entry["word"]] = words.get(entry["word"], 0) + 1
		feedback.text = "Nesprávne. Správne slovo je %s." % entry["word"]

	feedback.text += "\n" + entry["explanation"]
	if mastered:
		feedback.text += "\nSlovo zvládnuté!"
	continue_button.text = "Pokračovať v plávaní"
	if not challenge.is_empty():
		_record_challenge_answer()
	question_index += 1
	_update_progress()
	feedback.show()
	continue_button.show()
	continue_button.grab_focus()


func _animate_bite(creature: Fish) -> void:
	var offset: Vector2 = creature.position - shark.position
	var art: Node2D = shark.visual
	var original_transform := creature.transform
	creature.set_process(false)
	if not offset.is_zero_approx():
		var start_side: float = shark.facing.side
		var start_tilt: float = shark.facing.tilt
		var side := signf(offset.x) if absf(offset.x) > 0.01 else signf(start_side)
		var tilt := atan2(offset.y, absf(offset.x)) * side
		var turn := create_tween()
		turn.tween_method(func(weight: float) -> void:
			shark.facing.side = lerpf(start_side, side, weight)
			shark.facing.tilt = lerpf(start_tilt, tilt, weight)
			art.transform = shark.facing.make_transform(Vector2.ZERO, false)
		, 0.0, 1.0, 0.2)
		await turn.finished
		shark.last_direction = offset

	var lunge := offset * 0.4
	var mouth := to_local(shark.mouth.global_position) + lunge
	var bite := create_tween().set_parallel()
	bite.tween_property(art, "position", lunge, 0.2)
	bite.tween_property(creature, "position", mouth, 0.2)
	bite.tween_property(creature, "scale", creature.scale * 0.12, 0.2)
	bite.chain().tween_callback(creature.hide)
	bite.chain().tween_property(art, "position", Vector2.ZERO, 0.18)
	await bite.finished
	creature.transform = original_transform
	creature.set_process(true)


func _animate_escape(creature: Fish) -> void:
	var bounds := creature.swim_bounds
	var away: Vector2 = shark.position.direction_to(creature.position)
	if away.is_zero_approx():
		away = Vector2.RIGHT
	var destination := (creature.position + away * 180.0).clamp(bounds.position, bounds.end)
	var toward_center_x := 180.0 if creature.position.x < bounds.get_center().x else -180.0
	var toward_center_y := 150.0 if creature.position.y < bounds.get_center().y else -150.0
	if creature is Crab:
		destination.x = clampf(creature.position.x + toward_center_x, bounds.position.x, bounds.end.x)
	elif creature is Jellyfish:
		destination.x = creature.position.x
		destination.y = clampf(creature.position.y + toward_center_y, bounds.position.y, bounds.end.y - 22.0)
	elif creature.position.distance_to(destination) < 40.0:
		destination.y = clampf(creature.position.y + toward_center_y, bounds.position.y, bounds.end.y)

	creature.facing_direction = destination - creature.position
	var escape := create_tween().set_parallel()
	if creature is Crab:
		escape.tween_method(creature.place_on_floor, creature.position.x, destination.x, 0.4)
	else:
		escape.tween_method(func(point: Vector2) -> void:
			creature.position = _keep_above_floor(creature, point)
		, creature.position, destination, 0.4)
	escape.tween_property(creature, "modulate:a", 0.0, 0.4)
	await escape.finished
	creature.hide()
	creature.modulate.a = 1.0


func _continue_swimming() -> void:
	if resolving_answer or not continue_button.is_visible_in_tree():
		return

	if not challenge.is_empty():
		if not challenge.has("result"):
			_open_question()
			return
		if challenge["result"]["retry"]:
			_restart_challenge()
			return
		challenge = {}
		quiz.hide()
		continue_button.hide()
		set_physics_process(true)
		shark.set_physics_process(true)
		return

	resolving_answer = true
	quiz.hide()
	continue_button.hide()
	if answer_correct:
		await _animate_bite(active_creature)
	else:
		await _animate_escape(active_creature)

	_finish_encounter(active_creature)
	active_creature = null
	resolving_answer = false
	set_physics_process(true)
	shark.set_physics_process(true)


func _finish_encounter(creature: Fish) -> void:
	_place_creature(creature)
	creature.show()


func _input(event: InputEvent) -> void:
	if quiz.visible and answers.visible and event is InputEventKey and event.pressed and not event.echo:
		var letter := String.chr(event.unicode).to_lower()
		if letter in ["i", "í", "y", "ý"]:
			get_viewport().set_input_as_handled()
			_show_answer(letter)


func _show_dive_summary(completed := false, last_answer_feedback := "") -> void:
	var menu = START_SCENE.instantiate()
	menu.set_dive_summary(score, question_index, mistakes)
	if completed:
		menu.set_expedition_result(pearls, bonus_points, last_answer_feedback)
	var tree := get_tree()
	if tree.change_scene_to_node(menu) == OK:
		tree.paused = false
	else:
		menu.free()
