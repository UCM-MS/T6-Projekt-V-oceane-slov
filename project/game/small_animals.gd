extends Node2D
## Seahorses next to the kelp and shrimps on the sand. They cannot be caught, they only
## make the sea livelier and get out of the way of the shark.

const DiveGeometry = preload("res://dive_geometry.gd")
const SeaFlora = preload("res://sea_flora.gd")
## [texture, the part of it with the drawing]
const SEAHORSE := [
	[preload("res://sprites/Seahorse_1.png"), Rect2(33, 9, 53, 95)],
	[preload("res://sprites/Seahorse_2.png"), Rect2(34, 12, 48, 87)],
]
const SHRIMP := [
	[preload("res://sprites/Shrimp_1.png"), Rect2(7, 45, 110, 68)],
	[preload("res://sprites/Shrimp_2.png"), Rect2(5, 37, 103, 73)],
]
const SEAHORSE_HEIGHT := 46.0
const SHRIMP_HEIGHT := 25.0
## A seahorse swims this far from the edge of the kelp and this high above the sand.
const KELP_DISTANCE := Vector2(28.0, 70.0)
const SEAHORSE_DEPTH := Vector2(65.0, 170.0)
const SEAHORSE_PAIR_CHANCE := 0.4
const SHRIMP_GROUP_SPACING := Vector2(420.0, 900.0)
const SHRIMP_MAX_SLOPE := 0.5
const SHRIMP_WALK := 22.0
## Among the plants nobody would see it.
const PROP_CLEARANCE := 48.0
const SCARE_DISTANCE := 95.0
const MAX_ESCAPE := 85.0
const ACTIVE_DISTANCE := 1200.0

class Animal extends Sprite2D:
	var home: Vector2
	var phase := 0.0
	var escape := 0.0
	## Which way it looks and swims: -1 left, 1 right.
	var side := 1.0

var seahorses: Array[Animal] = []
var shrimps: Array[Animal] = []
var flora: SeaFlora
var shark: Node2D
var elapsed := 0.0


func populate(width: float, player: Node2D, seabed_plants: SeaFlora) -> void:
	shark = player
	flora = seabed_plants
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for grove in flora.groves:
		var side := -1.0 if randf() < 0.5 else 1.0
		for index in 2 if randf() < SEAHORSE_PAIR_CHANCE else 1:
			_add_seahorse(grove, side if index == 0 else -side, width)
	var x := randf_range(150.0, 400.0)
	while x < width - 100.0:
		var before := shrimps.size()
		for index in randi_range(2, 4):
			_add_shrimp(x + index * randf_range(26.0, 40.0))
		x += randf_range(SHRIMP_GROUP_SPACING.x, SHRIMP_GROUP_SPACING.y) if shrimps.size() > before else 35.0


func _add_seahorse(grove: Vector2, side: float, width: float) -> void:
	var edge := grove.x if side < 0.0 else grove.y
	var x := edge + side * randf_range(KELP_DISTANCE.x, KELP_DISTANCE.y)
	if x < 40.0 or x > width - 40.0 or _in_kelp(x, 22.0):
		return
	var animal := _add_animal(Vector2(x, _seahorse_y(x, randf_range(SEAHORSE_DEPTH.x, SEAHORSE_DEPTH.y))))
	animal.side = side
	seahorses.append(animal)


func _add_shrimp(x: float) -> void:
	if _in_kelp(x, 10.0) or flora.prop_spots.any(
			func(prop: Vector2) -> bool: return absf(prop.x - x) < PROP_CLEARANCE):
		return
	# It needs firm ground everywhere it can walk or jump.
	for shift: float in [-MAX_ESCAPE, -SHRIMP_WALK, 0.0, SHRIMP_WALK, MAX_ESCAPE]:
		if not flora.is_solid(x + shift) or absf(flora.slope(x + shift)) > SHRIMP_MAX_SLOPE:
			return
	shrimps.append(_add_animal(Vector2(x, 0.0)))


func _in_kelp(x: float, margin: float) -> bool:
	return flora.groves.any(func(grove: Vector2) -> bool:
		return x > grove.x - margin and x < grove.y + margin)


func _add_animal(home: Vector2) -> Animal:
	var animal := Animal.new()
	animal.home = home
	animal.phase = randf_range(0.0, TAU)
	animal.region_enabled = true
	add_child(animal)
	return animal


func advance(delta: float) -> void:
	elapsed += delta
	for animal in seahorses:
		if _is_near(animal):
			_update_seahorse(animal, delta)
	for animal in shrimps:
		if _is_near(animal):
			_update_shrimp(animal, delta)


## The rest is off the screen, even when the camera stops at the edge of the map.
func _is_near(animal: Animal) -> bool:
	return absf(animal.home.x - shark.position.x) < ACTIVE_DISTANCE


func _update_seahorse(animal: Animal, delta: float) -> void:
	var time := elapsed + animal.phase
	_update_escape(animal, delta, 70.0)
	var x := animal.home.x + animal.escape + sin(time * 0.5) * 9.0
	var y := animal.home.y + sin(time * 1.3) * 7.0
	animal.position = Vector2(x, minf(y, _seahorse_y(x, SEAHORSE_HEIGHT * 0.5 + 12.0)))
	animal.rotation = sin(time * 1.3 + 0.8) * 0.07
	# Both drawings look to the left.
	animal.flip_h = animal.side > 0.0
	_show_frame(animal, SEAHORSE[int(time * 2.5) % 2], SEAHORSE_HEIGHT)


func _update_shrimp(animal: Animal, delta: float) -> void:
	var time := elapsed * 0.6 + animal.phase
	var before := animal.escape
	_update_escape(animal, delta, 190.0)
	var jumping := absf(animal.escape - before) > 1.0
	var x := animal.home.x + animal.escape + sin(time) * SHRIMP_WALK
	var hop := absf(sin(elapsed * 9.0 + animal.phase)) * 16.0 if jumping else 0.0
	animal.position = Vector2(x, flora.floor_y(x) - SHRIMP_HEIGHT * 0.5 + 2.0 - hop)
	animal.rotation = atan(flora.slope(x))
	if jumping:
		animal.side = signf(animal.escape - before)
	elif absf(cos(time)) > 0.15:
		animal.side = signf(cos(time))
	# Both drawings look to the right.
	animal.flip_h = animal.side < 0.0
	_show_frame(animal, SHRIMP[int(elapsed * (9.0 if jumping else 4.0) + animal.phase) % 2], SHRIMP_HEIGHT)


## Moves away from the shark, and slowly back home once it is gone.
func _update_escape(animal: Animal, delta: float, speed: float) -> void:
	var away := animal.position - shark.position
	if away.length() < SCARE_DISTANCE:
		var target := MAX_ESCAPE if away.x >= 0.0 else -MAX_ESCAPE
		animal.escape = move_toward(animal.escape, target, delta * speed)
	else:
		animal.escape = move_toward(animal.escape, 0.0, delta * 18.0)


func _show_frame(animal: Animal, art: Array, height: float) -> void:
	animal.texture = art[0]
	animal.region_rect = art[1]
	animal.scale = Vector2.ONE * height / art[1].size.y


func _seahorse_y(x: float, above_floor: float) -> float:
	# On a slope the higher side counts, so it never swims into the ground.
	var ground := minf(flora.floor_y(x), minf(flora.floor_y(x - 34.0), flora.floor_y(x + 34.0)))
	return maxf(ground - above_floor, DiveGeometry.SURFACE_Y + 70.0)
