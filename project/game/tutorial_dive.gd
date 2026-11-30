extends "res://water.gd"

const DiveGeometry = preload("res://dive_geometry.gd")
const LEVEL_SIZE := Vector2(960.0, 540.0)
const FISH_BOUNDS := Rect2(580.0, 185.0, 210.0, 140.0)

@onready var instruction: Label = $HUD/Instruction
@onready var start_dive: Button = $Navigation/StartDive


func _ready() -> void:
	shark.swim_bounds = Rect2(Vector2(28.0, DiveGeometry.SURFACE_Y),
			Vector2(LEVEL_SIZE.x - 56.0, LEVEL_SIZE.y - DiveGeometry.SURFACE_Y - 28.0))
	if not _load_questions():
		progress.show()
		return
	# Keep the same exercise available after a wrong answer so the player can apply the feedback.
	question_pool = [WordGroups.pick_question(question_pool)]

	var fish := FISH_SCENE.instantiate() as Fish
	fish.position = FISH_BOUNDS.get_center()
	fish.swim_bounds = FISH_BOUNDS
	$Creatures.add_child(fish)
	fish.play_swim_animation(&"angelfish")
	creatures.append(fish)


func _draw() -> void:
	DiveGeometry.draw_water_surface(self, LEVEL_SIZE.x)


func _finish_encounter(creature: Fish) -> void:
	if not answer_correct:
		super(creature)
		return

	creatures.erase(creature)
	creature.queue_free()
	instruction.text = "Tutoriál splnený!"
	start_dive.show()
	start_dive.grab_focus()


func _on_start_dive_pressed() -> void:
	get_tree().change_scene_to_file("res://large_dive.tscn")
