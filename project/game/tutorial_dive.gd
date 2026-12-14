extends "res://water.gd"

const DiveGeometry = preload("res://dive_geometry.gd")
const LEVEL_SIZE := Vector2(960.0, 540.0)
const WATER_SURFACE_Y := 88.0
const FISH_BOUNDS := Rect2(580.0, 185.0, 210.0, 140.0)
const WORKED_EXAMPLE := "Chcem [color=#a63e27][b]byť[/b][/color] kapitánom.\n[font_size=21]Byť s y použijeme, keď hovoríme, kým niekto je.[/font_size]\n\nBudeme [color=#087161][b]biť[/b][/color] do bubna.\n[font_size=21]Biť s i znamená udierať.[/font_size]"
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
	_style_tutorial()
	var bed := $World/Seabed
	DiveGeometry.add_terrain_collision($World/Terrain, bed.transform * bed.seabed)
	$Bubbles.setup(bed.floor_height, WATER_SURFACE_Y)

	var fish := FISH_SCENE.instantiate() as Fish
	fish.position = FISH_BOUNDS.get_center()
	fish.swim_bounds = FISH_BOUNDS
	$Creatures.add_child(fish)
	fish.play_swim_animation(&"angelfish")
	creatures.append(fish)


func _draw() -> void:
	DiveGeometry.draw_water_surface(self, LEVEL_SIZE.x, WATER_SURFACE_Y)


func _open_question() -> void:
	_prepare_quiz()
	if example_seen:
		current_question = PRACTICE_QUESTION
		quiz.open_question(current_question, "Tutoriál", "",
				"Klikni na správne písmeno alebo ho napíš na klávesnici.")
		return
	quiz.open_example("Tutoriál", WORKED_EXAMPLE)
	quiz.instruction.text = "Ahoj, kamarát!"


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


func _style_tutorial() -> void:
	_style_dive()
	var top := $HUD/TopPanel as PanelContainer
	top.offset_top = 22
	top.offset_left = 132
	top.offset_right = -132
	for label: Label in instruction.get_parent().get_children():
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instruction.add_theme_font_size_override("font_size", 19)
	Paper.style_button(start_dive, Paper.CORAL, 18)

	var card := $Quiz/Shade/Card as Panel
	card.offset_left = -212
	card.offset_right = 428
	Paper.add_portrait(card, Vector2(-133, 271))
