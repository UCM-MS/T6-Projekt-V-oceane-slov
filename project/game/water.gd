extends Node2D

const Paper = preload("res://menu/paper.gd")
const WordGroups = preload("res://word_groups.gd")
const QuizCard = preload("res://quiz_card.gd")
const START_SCENE := preload("res://start.tscn")
const PaperScraps = preload("res://paper_scraps.gd")
const Fish = preload("res://quiz_fish.gd")
const Crab = preload("res://quiz_crab.gd")
const Jellyfish = preload("res://quiz_jellyfish.gd")
const FISH_SCENE := preload("res://quiz_fish.tscn")
const FISH_SWIM_ANIMATIONS := [&"angelfish", &"butterflyfish", &"herring"]
const CHOMP_SOUNDS: Array[AudioStream] = [
	preload("res://audio/sfx/Chomp001.mp3"),
	preload("res://audio/sfx/Chomp002.mp3"),
	preload("res://audio/sfx/Chomp003.mp3"),
	preload("res://audio/sfx/Chomp004.mp3"),
	preload("res://audio/sfx/Chomp005.mp3"),
]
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
## Correct answers in a row.
var streak := 0
var bonus_points := 0
var pearls := 0
var mistakes: Dictionary[String, Dictionary] = {}

## A task of several questions (e.g. the captain's log); empty during normal swimming.
## Keys: title, count, needed, intro, answered, correct, used, on_finish, result.
var challenge := {}

@onready var shark = $Shark
@onready var quiz: QuizCard = $Quiz
@onready var hud: CanvasLayer = $HUD
@onready var progress: Label = %Progress
@onready var chomp: AudioStreamPlayer = $Chomp


func _style_dive() -> void:
	$Water/Fill.color = Color("49bab3")
	$DistantRidge/Silhouette.color = Color("328e97")
	$MiddleRidge/Silhouette.color = Color("24687b")
	$NearRidge/Silhouette.color = Color("17445a")
	Paper.style_panel($HUD/TopPanel)
	Paper.style_button($Navigation/PauseButton, Paper.CREAM, 18)


func _load_questions() -> bool:
	question_pool = WordGroups.load_questions()
	if question_pool.is_empty():
		set_physics_process(false)
		shark.set_physics_process(false)
		progress.text = "Žiadne otázky pre tento výber. Zmeň výber v nastaveniach."
		return false
	return true


func _start_encounters(bounds: Rect2, section_count: int, seabed: PackedVector2Array,
		swim_floor: PackedVector2Array) -> bool:
	if not _load_questions():
		return false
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
	return true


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


func _can_see(point: Vector2) -> bool:
	# Rybu aj cieľ výpravy musí od žraloka deliť iba voda.
	var sight := PhysicsRayQueryParameters2D.create(shark.global_position, point, 1)
	return get_world_2d().direct_space_state.intersect_ray(sight).is_empty()


func _physics_process(delta: float) -> void:
	var mouth_position: Vector2 = shark.mouth.global_position
	var shark_position: Vector2 = shark.global_position
	for creature in creatures:
		var previous_position := creature.position
		creature.swim(delta, creature.swim_bounds)
		creature.update_movement_audio(shark_position, previous_position)
		if shark.airborne or not creature.touches_mouth(mouth_position):
			continue
		if not _can_see(creature.global_position):
			continue
		active_creature = creature
		_open_question()
		break


func _prepare_quiz() -> void:
	set_physics_process(false)
	shark.pause_swimming()
	for creature in creatures:
		creature.stop_movement_audio()
	hud.hide()
	get_tree().paused = true


func _open_question() -> void:
	_prepare_quiz()
	current_question = _pick_question()
	var title := ""
	var step := ""
	var intro := ""
	if not challenge.is_empty():
		title = challenge["title"]
		step = "Otázka %d z %d" % [challenge["answered"] + 1, challenge["count"]]
		if challenge["answered"] == 0:
			intro = challenge["intro"]
	quiz.open_question(current_question, title, step, intro)


func _pick_question() -> Dictionary:
	if challenge.is_empty():
		return WordGroups.pick_question(question_pool)
	var unused := question_pool.filter(func(entry: Dictionary) -> bool:
		return not entry["id"] in challenge["used"]
	)
	var question := WordGroups.pick_question(unused if not unused.is_empty() else question_pool)
	challenge["used"].append(question["id"])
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
		quiz.show_next("Ďalšia otázka")
		return
	var passed: bool = challenge["correct"] >= challenge["needed"]
	var result: Dictionary = challenge["on_finish"].call(passed)
	challenge["result"] = result
	var action := "Plávať ďalej"
	if result.get("completed", false):
		action = "Otvoriť truhlu"
	elif result["retry"]:
		action = "Skúsiť znova"
	quiz.show_next(action, result["message"])


func _show_answer(choice: String) -> void:
	if resolving_answer or not quiz.visible or not quiz.accepts_answer:
		return

	var entry := current_question
	answer_correct = choice == entry["answer"]
	var mastered: bool = not entry.get("tutorial", false) and WordGroups.record_answer(entry["id"], answer_correct)
	if answer_correct:
		score += 1
		streak += 1
	else:
		streak = 0
		var missed: Dictionary = mistakes.get_or_add(entry["category"], {})
		missed[entry["id"]] = missed.get(entry["id"], 0) + 1

	quiz.reveal_answer(choice, entry["answer"], entry["explanation"], mastered)
	if challenge.is_empty():
		quiz.show_next("Plávať ďalej")
	else:
		_record_challenge_answer()
	question_index += 1
	_update_progress()


func _play_chomp() -> void:
	chomp.stream = CHOMP_SOUNDS.pick_random()
	chomp.play()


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
	bite.chain().tween_callback(func() -> void:
		creature.hide()
		var scraps := PaperScraps.new()
		scraps.position = mouth
		add_child(scraps)
		scraps.tear(creature.sprite)
		if creature.get_script() == Fish:
			_play_chomp()
	)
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
	escape.tween_method(func(point: Vector2) -> void:
		var previous_position := creature.position
		if creature is Crab:
			creature.place_on_floor(point.x)
		else:
			creature.position = _keep_above_floor(creature, point)
		creature.update_movement_audio(shark.global_position, previous_position)
	, creature.position, destination, 0.4)
	escape.tween_property(creature, "modulate:a", 0.0, 0.4)
	await escape.finished
	creature.stop_movement_audio()
	creature.hide()
	creature.modulate.a = 1.0


func _continue_swimming() -> void:
	if resolving_answer or not quiz.visible or quiz.accepts_answer:
		return

	if not challenge.is_empty():
		if not challenge.has("result"):
			_open_question()
			return
		if challenge["result"]["retry"]:
			_restart_challenge()
			return
		if challenge["result"].get("completed", false):
			resolving_answer = true
			_close_quiz()
			await challenge.result.open.call()
			_show_dive_summary()
			return
		challenge = {}
		_close_quiz()
		set_physics_process(true)
		shark.set_physics_process(true)
		return

	resolving_answer = true
	_close_quiz()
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


func _close_quiz() -> void:
	quiz.hide()
	hud.show()
	get_tree().paused = false


func _show_dive_summary(starved := false) -> void:
	var menu = START_SCENE.instantiate()
	menu.set_dive_summary(score, question_index, mistakes)
	if challenge.get("result", {}).get("completed", false):
		menu.set_expedition_result(pearls, bonus_points, quiz.answer_feedback)
	menu.summary_starved = starved
	var tree := get_tree()
	if tree.change_scene_to_node(menu) == OK:
		tree.paused = false
	else:
		menu.free()
