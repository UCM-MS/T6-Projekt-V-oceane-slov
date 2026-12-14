extends Node2D

var elapsed := 0.0
var surface_y := 0.0
var bubbles: Array[Vector4] = []


func setup(floor_height: Callable, surface: float, width := 960.0) -> void:
	bubbles.clear()
	surface_y = surface
	var rng := RandomNumberGenerator.new()
	rng.seed = 62
	for i in ceili(46 * width / 960.0):
		var x := rng.randf_range(0, width)
		bubbles.append(Vector4(x, floor_height.call(x), rng.randf_range(1, 6), rng.randf()))


func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()


func _draw() -> void:
	# Each bubble stores its x, starting depth, radius and initial phase.
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	for bubble in bubbles:
		if bubble.x < view.position.x - 12 or bubble.x > view.end.x + 12:
			continue
		var height := bubble.y - surface_y
		var rise := fposmod(bubble.w * height + elapsed * (9 + bubble.z * 2), height)
		var point := Vector2(bubble.x + 5 * sin(elapsed + bubble.x), bubble.y - rise)
		var tint := Color("defff878")
		tint.a *= smoothstep(0, 30, rise) * smoothstep(6, 40, height - rise)
		draw_arc(point, bubble.z, 0, TAU, 18, tint, 1.2, true)
