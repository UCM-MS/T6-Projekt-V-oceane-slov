extends "res://large_map.gd"

# A fixed strip keeps the coral between the menu and the chest.
func _ready() -> void:
	var column := 0
	for scene in [KELP_BED, SHALLOW_TILES[0], SHALLOW_TILES[1], KELP_BED]:
		var tile := scene.instantiate() as Node2D
		column += _append_floor_tile(tile, Vector2i(column, 0), 1, column == 2)
	seabed = floor_profile.duplicate()
	seabed.append(Vector2(column * CELL_SIZE, 850))
	seabed.append(Vector2(0, 850))
	var random := RandomNumberGenerator.new()
	random.seed = 62
	_build_ground(random)


func floor_height(screen_x: float) -> float:
	var local_x := (screen_x - position.x) / scale.x
	return position.y + DiveGeometry.floor_y(floor_profile, local_x) * scale.y


func _draw() -> void:
	# The menu camera is below the water surface.
	pass
