extends "res://water.gd"

const Collection = preload("res://shark_collection.gd")
const DiveGeometry = preload("res://dive_geometry.gd")
const LargeMap = preload("res://large_map.gd")
const GameSettings = preload("res://game_settings.gd")
const TreasureQuest = preload("res://treasure_quest.gd")
const Minimap = preload("res://minimap.gd")

@onready var map: LargeMap = $World/LargeMap
@onready var quest: TreasureQuest = $World/TreasureQuest
@onready var objective: Label = $HUD/TopPanel/Margin/Row/Guidance/Message
@onready var minimap: Minimap = $HUD/Minimap/Map


func _ready() -> void:
	_style_dive()
	map.show_tile_boundaries = GameSettings.show_tile_boundaries()
	map.generate(randi())
	var map_end := map.world_bounds.end
	shark.swim_bounds = Rect2(28.0, DiveGeometry.SURFACE_Y, map_end.x - 56.0,
			map_end.y - DiveGeometry.SURFACE_Y)
	var camera: Camera2D = $Shark/Camera2D
	camera.limit_right = roundi(map_end.x)
	camera.limit_bottom = roundi(map_end.y)

	var creature_bounds := Rect2(48.0, 108.0, map_end.x - 96.0, map_end.y - 108.0)
	var section_count := ceili(creature_bounds.size.x / 960.0)
	if not _start_encounters(creature_bounds, section_count, map.floor_profile, map.swim_floor_profile):
		return
	for creature in creatures:
		if creature is Crab:
			creature.swim_bounds = map.crab_walk_bounds(creature.swim_bounds)
			if not creature.swim_bounds.has_point(creature.position):
				_place_creature(creature)

	var spots := map.pick_quest_spots()
	quest.place_sites(spots["wreck"], spots["chest"])
	var terrain: Array[Dictionary] = [{"polygon": map.seabed, "cave": false}]
	for cave in map.caves:
		terrain.append({"polygon": cave.interior, "cave": true})
		terrain.append({"polygon": cave.roof, "cave": false})
	minimap.setup(map.world_bounds, terrain, shark, quest)
	$World/LargeMap/Bubbles.setup(_floor_height, DiveGeometry.SURFACE_Y, map_end.x)
	$World/OceanLife.populate(map_end.x, shark, _floor_height)
	_update_objective()


func _floor_height(x: float) -> float:
	return DiveGeometry.floor_y(map.swim_floor_profile, x)


func _physics_process(delta: float) -> void:
	var site := quest.current_site()
	if site != null and not shark.airborne:
		var point := site.interact_point()
		var distance := TreasureQuest.TRIGGER_DISTANCE
		if shark.position.distance_squared_to(point) <= distance * distance and _can_see(point):
			_start_challenge(quest.current_challenge(), _on_challenge_finished)
			return
	$World/OceanLife.advance(delta)
	super(delta)


func _can_see(point: Vector2) -> bool:
	var sight := PhysicsRayQueryParameters2D.create(shark.position, point, 1)
	return get_world_2d().direct_space_state.intersect_ray(sight).is_empty()


func _on_challenge_finished(passed: bool) -> Dictionary:
	var opening_chest := quest.stage == TreasureQuest.Stage.FIND_CHEST
	var result := quest.finish(passed)
	if result.get("relocate", false):
		var spots := map.pick_quest_spots(quest.wreck.position, quest.chest.position)
		quest.place_sites(spots["wreck"], spots["chest"])
	if passed and opening_chest:
		bonus_points += TreasureQuest.REWARD_POINTS
		if Collection.earn_pearl() == OK:
			pearls += 1
		else:
			result["message"] = "Perlu sa nepodarilo uložiť."
		result["open"] = Callable(quest.chest, "open")
		result["completed"] = true
	_update_objective()
	return result


func _update_objective() -> void:
	objective.visible = quest.wreck != null
	objective.text = quest.objective_text()
