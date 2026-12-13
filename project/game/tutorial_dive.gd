extends "res://water.gd"

const DiveGeometry = preload("res://dive_geometry.gd")
const LEVEL_SIZE := Vector2(960.0, 540.0)
const WATER_SURFACE_Y := 88.0
const FISH_BOUNDS := Rect2(580.0, 185.0, 210.0, 140.0)
const WORKED_EXAMPLE := "Chcem [b]byť[/b] kapitánom.\n[font_size=21]Byť s y použijeme, keď hovoríme, kým niekto je.[/font_size]\n\nBudeme [b]biť[/b] do bubna.\n[font_size=21]Biť s i znamená udierať.[/font_size]"
const PRACTICE_QUESTION := {
	"id": "tutorial",
	"tutorial": true,
	"type": "fill_blank",
	"options": ["i", "í", "y", "ý"],
	"category": "tutorial",
	"question": "Môžem b_ť tvojím kamarátom?",
	"answer": "y",
	"hint": "Chceš, aby ste boli kamaráti.",
	"explanation": "Byť s y použijeme, keď hovoríme, kým niekto je.",
}

var example_seen := false

@onready var instruction: Label = $HUD/TopPanel/Margin/Row/Guidance/Instruction
@onready var start_dive: Button = $Navigation/StartDive


func _ready() -> void:
	shark.swim_bounds = Rect2(Vector2(28.0, WATER_SURFACE_Y),
			Vector2(LEVEL_SIZE.x - 56.0, LEVEL_SIZE.y - WATER_SURFACE_Y - 28.0))
	question_pool = [PRACTICE_QUESTION]

	var fish := FISH_SCENE.instantiate() as Fish
	fish.position = FISH_BOUNDS.get_center()
	fish.swim_bounds = FISH_BOUNDS
	$Creatures.add_child(fish)
	fish.play_swim_animation(&"angelfish")
	creatures.append(fish)


func _draw() -> void:
	DiveGeometry.draw_water_surface(self, LEVEL_SIZE.x, WATER_SURFACE_Y)


func _open_question() -> void:
	if example_seen:
		super()
		return
	_prepare_quiz()
	quiz.open_example("Tutoriál", WORKED_EXAMPLE)


func _continue_swimming() -> void:
	if not example_seen and quiz.visible:
		example_seen = true
		_open_question()
		return
	super()


func _finish_encounter(creature: Fish) -> void:
	if not answer_correct:
		super(creature)
		return

	creatures.erase(creature)
	creature.queue_free()
	instruction.text = "Tutoriál splnený!"
	start_dive.show()
	if WordGroups.load_questions().is_empty():
		start_dive.text = "Späť do menu"
	start_dive.grab_focus()


func _on_start_dive_pressed() -> void:
	var next := "res://start.tscn" if WordGroups.load_questions().is_empty() else "res://large_dive.tscn"
	get_tree().change_scene_to_file(next)
