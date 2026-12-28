extends "res://water.gd"

const Collection = preload("res://shark_collection.gd")
const DiveGeometry = preload("res://dive_geometry.gd")
const LargeMap = preload("res://large_map.gd")
const GameSettings = preload("res://game_settings.gd")
const TreasureQuest = preload("res://treasure_quest.gd")
const Minimap = preload("res://minimap.gd")
const HungerBar = preload("res://hunger_bar.gd")
## Food for a correctly answered creature.
const MEAL := 30.0
const Sushi = preload("res://sushi.gd")
const SUSHI_STREAK := 5
const SUSHI_FOOD := 100.0
## One extra crab for this many pixels of cave floor, but at least CAVE_MIN_CRABS per cave.
const CAVE_CRAB_SPACING := 260.0
const CAVE_MIN_CRABS := 2
const CRAB_SCENE := preload("res://quiz_crab.tscn")
## One sushi for every two tiles of a cave. It comes back after a while.
const CAVE_SUSHI_SPACING := 960.0
const CAVE_SUSHI_RESPAWN := 60.0
const SUSHI_RADIUS := 34.0

## A place in a cave that keeps getting new sushi.
class CaveSushi:
	var walks: Array[Vector2] = []
	var wait := 0.0
	var filled := false
	var treat: Sushi

var sushi_waiting := false
var sushi: Array[Sushi] = []
var cave_sushi: Array[CaveSushi] = []

@onready var map: LargeMap = $World/LargeMap
@onready var quest: TreasureQuest = $World/TreasureQuest
@onready var objective: Label = $HUD/TopPanel/Margin/Row/Guidance/Message
@onready var minimap: Minimap = $HUD/Minimap/Map
@onready var hunger: HungerBar = $HUD/HungerBar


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

	for cave in map.caves:
		_fill_cave(cave)

	var spots := map.pick_quest_spots()
	quest.place_sites(spots["wreck"], spots["chest"])
	var terrain: Array[Dictionary] = [{"polygon": map.seabed, "cave": false}]
	for cave in map.caves:
		terrain.append({"polygon": cave.interior, "cave": true})
		terrain.append({"polygon": cave.roof, "cave": false})
	minimap.setup(map.world_bounds, terrain, shark, quest)
	$World/LargeMap/Bubbles.setup(_floor_height, DiveGeometry.SURFACE_Y, map_end.x)
	$World/OceanLife.populate(map_end.x, shark, _floor_height)
	$World/SmallAnimals.populate(map_end.x, shark, map.flora)
	$World/OceanLife.fed.connect(_on_snack)
	$World/OceanLife.hurt.connect(_on_hurt)
	hunger.starved.connect(_on_starved)
	_update_objective()


func _fill_cave(cave: LargeMap.Cave) -> void:
	var walks := map.cave_walks(cave)
	if walks.is_empty():
		return
	var total := 0.0
	for walk in walks:
		total += walk.y - walk.x
	var crab_count := maxi(CAVE_MIN_CRABS, roundi(total / CAVE_CRAB_SPACING))
	for index in crab_count:
		# Spread the crabs evenly over all the walkable parts together.
		var along := total * (index + randf_range(0.25, 0.75)) / crab_count
		var walk := walks[0]
		for candidate in walks:
			walk = candidate
			if along <= walk.y - walk.x:
				break
			along -= walk.y - walk.x
		var crab := CRAB_SCENE.instantiate() as Crab
		crab.swim_bounds = Rect2(walk.x, 108.0, walk.y - walk.x, map.world_bounds.end.y - 108.0)
		crab.floor_profile = map.floor_profile
		$Creatures.add_child(crab)
		crab.place_on_floor(minf(walk.x + along, walk.y))
		creatures.append(crab)
	var length := cave.ceiling[-1].x - cave.ceiling[0].x
	for index in maxi(1, roundi(length / CAVE_SUSHI_SPACING)):
		var place := CaveSushi.new()
		place.walks = walks
		cave_sushi.append(place)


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
	_update_sushi()
	$World/OceanLife.advance(delta)
	$World/SmallAnimals.advance(delta)
	hunger.advance(delta)
	if hunger.food > 0.0:
		super(delta)


func _show_answer(choice: String) -> void:
	var answered := question_index
	super(choice)
	if question_index > answered and answer_correct and streak % SUSHI_STREAK == 0:
		sushi_waiting = true


func _update_sushi() -> void:
	if sushi_waiting:
		sushi_waiting = false
		_add_sushi(_sushi_spot(), "%d správne po sebe!" % streak)
	for place in cave_sushi:
		_update_cave_sushi(place)
	for treat: Sushi in sushi.duplicate():
		if not shark.airborne and treat.is_reached(shark):
			sushi.erase(treat)
			treat.eat()
			_on_snack(SUSHI_FOOD)


func _add_sushi(spot: Vector2, message := "") -> Sushi:
	var treat := Sushi.new()
	treat.message = message
	treat.position = spot
	$World.add_child(treat)
	sushi.append(treat)
	return treat


func _update_cave_sushi(place: CaveSushi) -> void:
	if is_instance_valid(place.treat):
		return
	if place.filled:
		place.filled = false
		place.wait = CAVE_SUSHI_RESPAWN
	place.wait -= get_physics_process_delta_time()
	if place.wait > 0.0:
		return
	var spot := _cave_sushi_spot(place.walks)
	# Never pop up in front of the shark.
	if spot == Vector2.INF or spot.distance_to(shark.position) < 620.0:
		place.wait = 1.0
		return
	place.treat = _add_sushi(spot)
	place.filled = true


## A free place above the cave floor, away from chests and other sushi.
func _cave_sushi_spot(walks: Array[Vector2]) -> Vector2:
	var shape := CircleShape2D.new()
	shape.radius = SUSHI_RADIUS
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = 1
	var taken: Array[Vector2] = []
	for chest in map.spawn_points[LargeMap.SPAWN_CHEST]:
		taken.append(chest["position"])
	for treat in sushi:
		taken.append(treat.position)
	for attempt in 30:
		var walk: Vector2 = walks.pick_random()
		var x := randf_range(walk.x, walk.y)
		var spot := Vector2(x, DiveGeometry.floor_y(map.floor_profile, x) - randf_range(48.0, 110.0))
		query.transform = Transform2D(0.0, spot)
		if (taken.all(func(other: Vector2) -> bool: return other.distance_to(spot) > 110.0)
				and get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()):
			return spot
	return Vector2.INF


## A visible place in open water close to the shark.
func _sushi_spot() -> Vector2:
	for attempt in 40:
		var side := 1.0 if randf() < 0.5 else -1.0
		var spot: Vector2 = shark.position + Vector2(side * randf_range(130, 260), randf_range(-110, 90))
		var area: Rect2 = shark.swim_bounds.grow(-40.0)
		# Seeing above and below the spot too keeps the art out of the rocks.
		if (area.has_point(spot) and _can_see(spot)
				and _can_see(spot + Vector2(0, 34)) and _can_see(spot - Vector2(0, 34))):
			return spot
	return shark.position


func _finish_encounter(creature: Fish) -> void:
	if answer_correct:
		hunger.feed(MEAL)
	super(creature)


func _on_snack(amount: float) -> void:
	_play_chomp()
	hunger.feed(amount)


func _on_hurt(amount: float) -> void:
	shark.flash_hurt()
	hunger.hurt(amount)


func _on_starved() -> void:
	set_physics_process(false)
	for creature in creatures:
		creature.stop_movement_audio()
	await shark.faint()
	_show_dive_summary(true)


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
