extends Control
## Local view that follows the shark within the map boundaries.

const DiveGeometry = preload("res://dive_geometry.gd")
const TreasureQuest = preload("res://treasure_quest.gd")

const WORLD_WIDTH := 2400.0
const ARROW_MARGIN := 6.0
const BACKGROUND := Color(0.04, 0.17, 0.24, 0.85)
const ROCK := Color("cca675")
const CAVE := Color(0.08, 0.11, 0.13)
const SURFACE := Color(0.59, 0.87, 0.88, 0.8)
const SHARK := Color(0.6, 0.9, 1.0)
const WRECK := Color(0.85, 0.45, 0.25)
const CHEST := Color(1.0, 0.82, 0.3)
const DONE := Color(0.6, 0.6, 0.6, 0.7)

var world_bounds := Rect2()
## Drawn in order: {"polygon": PackedVector2Array, "cave": bool}.
var terrain: Array[Dictionary] = []
var shark: Node2D
var quest: TreasureQuest
var time := 0.0


func setup(bounds: Rect2, terrain_layers: Array[Dictionary], new_shark: Node2D,
		new_quest: TreasureQuest) -> void:
	world_bounds = bounds
	terrain = terrain_layers
	shark = new_shark
	quest = new_quest
	queue_redraw()


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	if shark == null or not world_bounds.has_area() or size.x <= 0.0 or size.y <= 0.0:
		return
	var area := Rect2(Vector2.ZERO, size)
	var map_scale := maxf(size.x / minf(WORLD_WIDTH, world_bounds.size.x),
			size.y / world_bounds.size.y)
	var view_size := size / map_scale
	var view_start := (shark.global_position - view_size * 0.5).clamp(
			world_bounds.position, world_bounds.end - view_size)
	var to_minimap := Transform2D(0.0, Vector2.ONE * map_scale, 0.0, -view_start * map_scale)
	var player := (to_minimap * shark.global_position).clamp(area.position, area.end)

	draw_rect(area, BACKGROUND)
	draw_set_transform_matrix(to_minimap)
	for layer in terrain:
		draw_colored_polygon(layer["polygon"], CAVE if layer["cave"] else ROCK)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var surface_y := (to_minimap * Vector2(0.0, DiveGeometry.SURFACE_Y)).y
	draw_line(Vector2(0.0, surface_y), Vector2(size.x, surface_y), SURFACE, 1.0)

	if quest.wreck != null:
		_draw_goal(area, player, to_minimap * quest.wreck.global_position, WRECK,
				quest.stage == TreasureQuest.Stage.FIND_WRECK)
		if quest.stage != TreasureQuest.Stage.FIND_WRECK:
			_draw_goal(area, player, to_minimap * quest.chest.global_position, CHEST,
					quest.stage == TreasureQuest.Stage.FIND_CHEST)

	draw_circle(player, 6.0, CAVE)
	draw_circle(player, 4.0, SHARK)
	draw_rect(area.grow(-0.5), Color("fff6d8"), false, 4.0)


func _draw_goal(area: Rect2, player: Vector2, point: Vector2, color: Color, active: bool) -> void:
	if not area.has_point(point):
		if active:
			_draw_direction(area, player, point, color)
		return
	if not active:
		color = DONE
	else:
		var phase := fmod(time * 0.8, 1.0)
		draw_arc(point, 4.0 + phase * 8.0, 0.0, TAU, 24, Color(color, 1.0 - phase), 1.5, true)
	var diamond := PackedVector2Array([point + Vector2(0, -4), point + Vector2(4, 0),
			point + Vector2(0, 4), point + Vector2(-4, 0)])
	draw_colored_polygon(diamond, color)


func _draw_direction(area: Rect2, player: Vector2, point: Vector2, color: Color) -> void:
	var offset := point - player
	# Find the first border hit by the ray from the player to the goal.
	var edge := Vector2(area.end.x if offset.x > 0.0 else area.position.x,
			area.end.y if offset.y > 0.0 else area.position.y)
	var hit_x := (edge.x - player.x) / offset.x if offset.x != 0.0 else INF
	var hit_y := (edge.y - player.y) / offset.y if offset.y != 0.0 else INF
	var border_point := player + offset * minf(hit_x, hit_y)
	var inset := area.grow(-ARROW_MARGIN)
	var tip := border_point.clamp(inset.position, inset.end)
	var direction := offset.normalized()
	var base_center := tip - direction * 11.0
	var side := direction.orthogonal() * 5.0
	draw_colored_polygon(PackedVector2Array([tip, base_center + side, base_center - side]), color)
