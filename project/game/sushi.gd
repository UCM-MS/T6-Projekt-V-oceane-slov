extends Node2D
## A treat for a streak of correct answers. The shark just swims into it, there is no question.

const ART := preload("res://sprites/Sushi_Pickup.png")
const Paper = preload("res://menu/paper.gd")
const PaperScraps = preload("res://paper_scraps.gd")
const ART_SCALE := Vector2.ONE * 0.3
const EAT_DISTANCE := 42.0

var time := 0.0
var message := ""


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var caption := Label.new()
	caption.text = message
	caption.add_theme_font_size_override("font_size", 17)
	caption.add_theme_color_override("font_color", Paper.CREAM)
	caption.add_theme_color_override("font_outline_color", Paper.INK)
	caption.add_theme_constant_override("outline_size", 7)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.size = Vector2(240, 26)
	caption.position = Vector2(-120, -68)
	add_child(caption)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT) \
			.tween_property(self, "scale", Vector2.ONE, 0.4).from(Vector2.ONE * 0.1)


func is_reached(shark: Node2D) -> bool:
	return position.distance_to(shark.mouth.global_position) < EAT_DISTANCE \
			or position.distance_to(shark.global_position) < EAT_DISTANCE


func eat() -> void:
	var scraps := PaperScraps.new()
	scraps.position = position
	add_sibling(scraps)
	scraps.tear_texture(ART, ART_SCALE)
	queue_free()


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	for ring in 2:
		var phase := fmod(time * 0.4 + ring * 0.5, 1.0)
		draw_arc(Vector2.ZERO, 30.0 + phase * 26.0, 0.0, TAU, 48, Color(1.0, 0.86, 0.45, 0.8 * (1.0 - phase)), 3.0, true)
	draw_set_transform(Vector2(0, 4 * sin(time * 2.4)), 0.0, ART_SCALE)
	# The drawing sits low in its image; (150, 159) is its visual center.
	draw_texture(ART, Vector2(-150, -159))
