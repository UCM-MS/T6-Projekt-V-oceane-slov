extends RefCounted

const SURFACE_Y := 64.0
const SWIM_BOUNDS := Rect2(218.0, SURFACE_Y, 4542.0, 1028.0)
const SKY_TOP := -360.0


static func draw_water_surface(canvas: CanvasItem, width: float, surface_y: float = SURFACE_Y) -> void:
	canvas.draw_rect(Rect2(0.0, SKY_TOP, width, surface_y - SKY_TOP), Color(0.43, 0.68, 0.78))
	canvas.draw_rect(Rect2(0.0, surface_y, width, 42.0), Color(0.1, 0.38, 0.48))
	canvas.draw_line(Vector2(0.0, surface_y), Vector2(width, surface_y),
			Color(0.59, 0.87, 0.88), 3.0)


static func add_terrain_collision(terrain: StaticBody2D, polygon: PackedVector2Array) -> void:
	var collision := CollisionPolygon2D.new()
	collision.polygon = polygon
	terrain.add_child(collision)


static func floor_y(profile: PackedVector2Array, x: float) -> float:
	for index in range(profile.size() - 1):
		var left := profile[index]
		var right := profile[index + 1]
		if right.x > left.x and x >= left.x and x <= right.x:
			return lerpf(left.y, right.y, (x - left.x) / (right.x - left.x))
	return SWIM_BOUNDS.end.y
