extends Node2D
## Seaweed, corals, rocks and shells on the seabed. Only decoration, nothing here collides.
## It is drawn behind the sand, so every plant looks rooted in the ground.

const DiveGeometry = preload("res://dive_geometry.gd")

## [texture, the part of it with the drawing]
const KELP := [
	[preload("res://sprites/Kelp_1.png"), Rect2(86, 21, 152, 736)],
	[preload("res://sprites/Kelp_2.png"), Rect2(26, 24, 224, 733)],
]
## [texture, the part of it with the drawing, smallest and largest height in the game, how often]
const PROPS := [
	[preload("res://sprites/Red_Algae.png"), Rect2(46, 29, 234, 259), Vector2(85, 130), 4.0],
	[preload("res://sprites/Japanese_Kelp.png"), Rect2(56, 76, 184, 218), Vector2(75, 110), 4.0],
	[preload("res://sprites/Coral_1.png"), Rect2(20, 34, 92, 77), Vector2(48, 66), 2.0],
	[preload("res://sprites/Coral_2.png"), Rect2(18, 8, 84, 102), Vector2(60, 84), 3.0],
	[preload("res://sprites/Anemone_1.png"), Rect2(16, 14, 87, 90), Vector2(42, 58), 2.0],
	[preload("res://sprites/Anemone_2.png"), Rect2(2, 20, 104, 95), Vector2(42, 58), 2.0],
	[preload("res://sprites/Barnacle_Floor_1.png"), Rect2(7, 46, 99, 68), Vector2(32, 42), 1.0],
	[preload("res://sprites/Barnacle_Floor_2.png"), Rect2(19, 47, 84, 68), Vector2(34, 44), 1.0],
	[preload("res://sprites/Rock_1.png"), Rect2(29, 56, 81, 57), Vector2(34, 52), 1.0],
	[preload("res://sprites/Rock_2.png"), Rect2(19, 45, 85, 63), Vector2(38, 58), 1.0],
	[preload("res://sprites/Rock_3.png"), Rect2(10, 19, 97, 91), Vector2(52, 74), 1.0],
	[preload("res://sprites/Rock_4.png"), Rect2(27, 67, 73, 39), Vector2(24, 34), 1.0],
	[preload("res://sprites/Rock_5.png"), Rect2(25, 60, 68, 48), Vector2(30, 44), 1.0],
	[preload("res://sprites/Rock_6.png"), Rect2(4, 37, 81, 69), Vector2(42, 62), 1.0],
	[preload("res://sprites/Clam.png"), Rect2(11, 59, 90, 49), Vector2(22, 28), 0.7],
	[preload("res://sprites/Oyster.png"), Rect2(17, 58, 78, 51), Vector2(22, 28), 0.7],
	[preload("res://sprites/Scallop.png"), Rect2(17, 56, 85, 50), Vector2(20, 26), 0.7],
	[preload("res://sprites/Snail_Shell.png"), Rect2(12, 55, 93, 56), Vector2(22, 28), 0.7],
	[preload("res://sprites/Starfish_1.png"), Rect2(7, 45, 100, 67), Vector2(24, 32), 0.7],
	[preload("res://sprites/Starfish_2.png"), Rect2(11, 53, 80, 62), Vector2(24, 32), 0.7],
	[preload("res://sprites/Urchin_1.png"), Rect2(12, 23, 100, 76), Vector2(32, 44), 0.7],
	[preload("res://sprites/Urchin_2.png"), Rect2(28, 62, 78, 48), Vector2(24, 32), 0.7],
]
const WALL_BARNACLES := [
	[preload("res://sprites/Barnacle_Wall_1.png"), Rect2(18, 23, 86, 86)],
	[preload("res://sprites/Barnacle_Wall_2.png"), Rect2(17, 39, 78, 58)],
]
const WALL_MIN_SLOPE := 1.7
const WALL_SPACING := Vector2(70.0, 150.0)
const WALL_SIZE := Vector2(30.0, 44.0)

## Kelp grows in big groups: their width, the space between stalks and between groups.
const GROVE_WIDTH := Vector2(240.0, 340.0)
const STALK_SPACING := Vector2(18.0, 32.0)
const GROVE_GAP := 45.0
const MIN_STALKS := 6
const MAX_STALK_GAP := 70.0
const KELP_HEIGHT := Vector2(170.0, 330.0)
## Leave open water above the kelp for swimming.
const KELP_MAX_DEPTH_SHARE := 0.72
const KELP_MAX_SLOPE := 1.2
const PROP_SPACING := Vector2(70.0, 190.0)
const PROP_MAX_SLOPE := 0.7
## Small things stay away from the places where a wreck or a chest can lie.
const QUEST_CLEARANCE := 80.0
## How deep the bottom of a drawing is stuck in the sand.
const ROOT_DEPTH := 7.0

var random := RandomNumberGenerator.new()
var floor_profile: PackedVector2Array
## Polygons of solid ground. Above a cave entrance there is none, so nothing grows there.
var solids: Array[PackedVector2Array] = []
## The left and right end of every group of kelp.
var groves: Array[Vector2] = []
var prop_spots: Array[Vector2] = []


func prepare(plant_seed: int, profile: PackedVector2Array, ground: Array[PackedVector2Array]) -> void:
	random.seed = plant_seed
	floor_profile = profile
	solids = ground
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## One group around every KelpSpot marker of the map tiles.
func grow_kelp(centers: Array[Vector2]) -> void:
	var taken := -INF
	centers.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	for center in centers:
		var half := random.randf_range(GROVE_WIDTH.x, GROVE_WIDTH.y) * 0.5
		var best: Array[float] = []
		# Move aside a little when a cliff or a cave entrance is in the way.
		for shift: float in [0.0, -50.0, 50.0, -100.0, 100.0]:
			var spots := _find_stalk_spots(maxf(center.x + shift - half, taken), center.x + shift + half)
			if spots.size() > best.size():
				best = spots
			if best.size() >= MIN_STALKS:
				break
		if best.size() < MIN_STALKS:
			continue
		_grow_grove(best)
		groves.append(Vector2(best[0], best[-1]))
		taken = best[-1] + GROVE_GAP


## The longest row of places for stalks that no cliff or cave entrance splits in two.
func _find_stalk_spots(from: float, to: float) -> Array[float]:
	var longest: Array[float] = []
	var row: Array[float] = []
	var x := from
	while x < to:
		if is_solid(x) and absf(slope(x)) <= KELP_MAX_SLOPE:
			if not row.is_empty() and x - row[-1] > MAX_STALK_GAP:
				row = []
			row.append(x)
			if row.size() > longest.size():
				longest = row
		x += random.randf_range(STALK_SPACING.x, STALK_SPACING.y)
	return longest


func _grow_grove(spots: Array[float]) -> void:
	for index in spots.size():
		# The tallest stalks are in the middle of the group.
		var middle := sin(PI * index / (spots.size() - 1))
		var height := lerpf(KELP_HEIGHT.x, KELP_HEIGHT.y, middle) * random.randf_range(0.75, 1.0)
		var ground_y := floor_y(spots[index])
		height = minf(height, (ground_y - DiveGeometry.SURFACE_Y) * KELP_MAX_DEPTH_SHARE)
		var kelp: Array = KELP[random.randi_range(0, KELP.size() - 1)]
		_add_sprite(kelp, Vector2(spots[index], ground_y), height, random.randf_range(-0.06, 0.06))


func scatter_props(width: float, quest_spots: Array[Vector2]) -> void:
	var weights := PackedFloat32Array(PROPS.map(func(prop: Array) -> float: return prop[3]))
	var previous := -1
	var x := random.randf_range(40.0, 120.0)
	while x < width - 40.0:
		var spot := Vector2(x, floor_y(x))
		var tilt := slope(x)
		if (is_solid(x) and absf(tilt) <= PROP_MAX_SLOPE and quest_spots.all(
				func(quest: Vector2) -> bool: return quest.distance_to(spot) > QUEST_CLEARANCE)):
			var index := random.rand_weighted(weights)
			if index == previous:
				index = (index + 1) % PROPS.size()
			previous = index
			var prop: Array = PROPS[index]
			prop_spots.append(spot)
			_add_sprite(prop, spot, random.randf_range(prop[2].x, prop[2].y), atan(tilt))
		x += random.randf_range(PROP_SPACING.x, PROP_SPACING.y)


## Barnacles sit on the front of steep rock, so they need a parent in front of the ground.
func cover_walls(parent: Node2D) -> void:
	for index in floor_profile.size() - 1:
		var from := floor_profile[index]
		var to := floor_profile[index + 1]
		if absf(to.y - from.y) < absf(to.x - from.x) * WALL_MIN_SLOPE:
			continue
		var length := from.distance_to(to)
		var direction := from.direction_to(to)
		var along := random.randf_range(20.0, 60.0)
		while along < length - 15.0:
			var size := random.randf_range(WALL_SIZE.x, WALL_SIZE.y)
			# The floor goes from left to right, so the rock is on its right-hand side.
			var spot := from + direction * along + direction.orthogonal() * -size * 0.55
			if _is_rock(spot, size * 0.45):
				var art: Array = WALL_BARNACLES[random.randi_range(0, WALL_BARNACLES.size() - 1)]
				var sprite := Sprite2D.new()
				sprite.texture = art[0]
				sprite.region_enabled = true
				sprite.region_rect = art[1]
				sprite.scale = Vector2.ONE * size / art[1].size.x
				sprite.position = spot
				sprite.rotation = random.randf_range(-0.5, 0.5)
				sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				parent.add_child(sprite)
			along += random.randf_range(WALL_SPACING.x, WALL_SPACING.y)


func decorate_cave(ceiling: PackedVector2Array, interior: PackedVector2Array) -> void:
	# Anemones, floor barnacles, rocks, shells and starfish from the seabed palette.
	var props := PROPS.slice(4, 20)
	var x := ceiling[0].x + random.randf_range(45.0, 90.0)
	while x < ceiling[-1].x - 35.0:
		var bottom := floor_y(x)
		var clearance := bottom - DiveGeometry.floor_y(ceiling, x)
		var tilt := slope(x)
		if clearance > 100.0 and absf(tilt) <= PROP_MAX_SLOPE:
			var prop: Array = props[random.randi_range(0, props.size() - 1)]
			var height := random.randf_range(prop[2].x, prop[2].y)
			_add_cave_sprite(prop, Vector2(x, bottom), minf(height, clearance * 0.3), atan(tilt), interior)
		elif clearance > 65.0 and absf(tilt) >= WALL_MIN_SLOPE:
			_add_barnacles(Vector2(x, bottom), Vector2(1.0, tilt).normalized(), interior)
		x += random.randf_range(85.0, 165.0)

	var along := random.randf_range(50.0, 100.0)
	for index in range(1, ceiling.size()):
		var start := ceiling[index - 1]
		var length := start.distance_to(ceiling[index])
		var direction := start.direction_to(ceiling[index])
		while along < length:
			var spot := start + direction * along
			if floor_y(spot.x) - spot.y > 80.0:
				_add_barnacles(spot, -direction, interior)
			along += random.randf_range(160.0, 290.0)
		along -= length


func _add_barnacles(spot: Vector2, direction: Vector2, interior: PackedVector2Array) -> void:
	for index in random.randi_range(2, 3):
		var art: Array = WALL_BARNACLES[random.randi_range(0, WALL_BARNACLES.size() - 1)]
		_add_cave_sprite(art, spot, random.randf_range(18.0, 28.0), direction.angle(), interior)
		spot += direction * random.randf_range(21.0, 27.0)


func _add_cave_sprite(art: Array, spot: Vector2, height: float, tilt: float,
		interior: PackedVector2Array) -> void:
	# A cluster can run past a corner. Keep its roots on rock and its tips in water.
	var up := Vector2.UP.rotated(tilt)
	var root := spot - up * ROOT_DEPTH
	if Geometry2D.is_point_in_polygon(root, interior) or not Geometry2D.is_point_in_polygon(root + up * 12.0, interior):
		return
	if not Geometry2D.is_point_in_polygon(root + up * height, interior):
		return
	_add_sprite(art, root, height, tilt, false)


func _is_rock(point: Vector2, radius: float) -> bool:
	for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		if not solids.any(func(solid: PackedVector2Array) -> bool:
				return Geometry2D.is_point_in_polygon(point + side * radius, solid)):
			return false
	return true


func _add_sprite(art: Array, spot: Vector2, height: float, tilt: float, embed := true) -> void:
	var region: Rect2 = art[1]
	var sprite := Sprite2D.new()
	sprite.texture = art[0]
	sprite.region_enabled = true
	sprite.region_rect = region
	sprite.centered = false
	# The origin is the middle of the bottom edge, where the drawing touches the ground.
	sprite.offset = Vector2(-region.size.x * 0.5, -region.size.y)
	sprite.scale = Vector2.ONE * height / region.size.y
	sprite.flip_h = random.randf() < 0.5
	sprite.position = spot + Vector2.DOWN * ROOT_DEPTH if embed else spot
	sprite.rotation = tilt
	add_child(sprite)


func floor_y(x: float) -> float:
	return DiveGeometry.floor_y(floor_profile, x)


func slope(x: float) -> float:
	return (floor_y(x + 12.0) - floor_y(x - 12.0)) / 24.0


func is_solid(x: float) -> bool:
	for side: float in [-14.0, 0.0, 14.0]:
		var point := Vector2(x + side, floor_y(x + side) + 4.0)
		if not solids.any(func(solid: PackedVector2Array) -> bool:
				return Geometry2D.is_point_in_polygon(point, solid)):
			return false
	return true
