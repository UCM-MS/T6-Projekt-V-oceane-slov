extends SceneTree

const Collection = preload("res://shark_collection.gd")
const Dive = preload("res://large_dive.tscn")
const Tutorial = preload("res://tutorial_dive.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Use an empty disposable profile. Never overwrite an existing collection.
	var profile := OS.get_user_data_dir().replace("\\", "/")
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or not profile.begins_with(args[0].replace("\\", "/") + "/") \
			or FileAccess.file_exists(Collection.SAVE):
		push_error("Pass a fresh, isolated profile directory after --.")
		quit(1)
		return

	for id: String in Collection.SKINS:
		var price: int = Collection.SKINS[id].price
		if price > 0:
			assert(Collection.equip(id) == ERR_UNAVAILABLE)
			assert(id not in Collection.owned)
		for i in price:
			assert(Collection.earn_pearl() == OK)
		assert(Collection.equip(id) == OK)
		assert(Collection.pearls == 0)
		var tutorial := Tutorial.instantiate()
		root.add_child(tutorial)
		var frames: SpriteFrames = tutorial.shark.swim_sprite.sprite_frames
		assert(frames.get_frame_count(&"swim") == 3)
		assert(frames.get_frame_texture(&"swim", 0) == Collection.SKINS[id].frames[0])
		tutorial.free()

	for id: String in Collection.SKINS:
		assert(Collection.equip(id) == OK)
		assert(Collection.selected == id and Collection.pearls == 0)

	for map_seed in 20:
		var dive := Dive.instantiate()
		var map := dive.get_node("World/LargeMap")
		map.get_parent().remove_child(map)
		dive.free()
		root.add_child(map)
		map.generate(map_seed)
		var first: Dictionary = map.pick_quest_spots()
		var retry: Dictionary = map.pick_quest_spots(first.wreck.position, first.chest.position)
		assert(first.chest.position != retry.chest.position)
		for spot in map.spawn_points[map.SPAWN_CHEST]:
			var target: Vector2 = spot.position + Vector2.UP * 26
			assert(map.caves.any(func(cave): return Geometry2D.is_point_in_polygon(target, cave.interior)))
		map.free()
	print("PASS: shark collection and cave chests")
	quit()
