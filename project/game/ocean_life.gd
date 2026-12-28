extends Node2D

## The shark ate something without a question, or ran into a hazard.
signal fed(amount: float)
signal hurt(amount: float)

const PaperScraps = preload("res://paper_scraps.gd")
const DiveGeometry = preload("res://dive_geometry.gd")
const OUTLINE := preload("res://creature_outline.gdshader")
const TORPEDO := preload("res://sprites/Torpedo.png")
const PUFFER := [
	preload("res://sprites/Pufferfish_Shrunk_1.png"),
	preload("res://sprites/Pufferfish_Shrunk_2.png"),
	preload("res://sprites/Pufferfish_Inflating.png"),
	preload("res://sprites/Pufferfish_Sphere.png"),
]
const SUB := [preload("res://sprites/Submarine_1.png"), preload("res://sprites/Submarine_2.png")]
const FISH := [preload("res://sprites/Herring_1.png"), preload("res://sprites/Herring_2.png")]

## A pufferfish stays inflated this long, then it has to rest and is safe to eat.
const PUFF_TIME := 2.2
const REST_TIME := 2.5
const PUFFER_RESPAWN := 20.0
const PUFFER_FOOD := 12.0
const SPIKE_BITE_DAMAGE := 20.0
const SPIKE_TOUCH_DAMAGE := 10.0

const TORPEDO_SPEED := 185.0
const TORPEDO_DAMAGE := 20.0
const TORPEDO_LIFETIME := 5.0
const TORPEDO_RANGE := Vector2(190.0, 520.0)
const RELOAD_TIME := 2.6

class Puffer extends Sprite2D:
	var home: Vector2
	var inflation := 0.0
	var puffed := 0.0
	var rest := 0.0
	var eaten := 0.0

class Torpedo extends Sprite2D:
	var velocity: Vector2
	var age := 0.0

class School:
	var home: Vector2
	var formation: Array[Vector2] = []
	var offsets: Array[Vector2] = []

var puffers: Array[Puffer] = []
var schools: Array[School] = []
var torpedoes: Array[Torpedo] = []
var reload := 0.0
var submarine: Sprite2D
var shark: CharacterBody2D
var elapsed := 0.0
var next_pass := 4.0
var direction := -1.0
var map_width: float


func populate(width: float, player: CharacterBody2D, floor_height: Callable) -> void:
	shark = player
	map_width = width
	submarine = Sprite2D.new()
	add_child(submarine)
	submarine.hide()
	submarine.scale = Vector2.ONE * 0.43
	var outline := ShaderMaterial.new()
	outline.shader = OUTLINE
	outline.set_shader_parameter("flip_h", true)
	# Keep the hazards in open water, clear of cave entrances and quest sites.
	for x in range(680, int(width) - 160, 1150):
		var fish := Puffer.new()
		var depth := minf(350, floor_height.call(x) - 85)
		fish.home = Vector2(x, randf_range(205, maxf(205, depth)))
		fish.position = fish.home
		fish.flip_h = true
		fish.texture = PUFFER[0]
		fish.scale = Vector2.ONE * 0.29
		fish.material = outline
		add_child(fish)
		puffers.append(fish)
	for x in range(400, int(width) - 180, 850):
		var school := School.new()
		school.home = Vector2(x + randf_range(-70, 70), randf_range(170, 225))
		for i in randi_range(7, 11):
			var row := i % 3
			var x_offset := floorf(i / 3.0) * 34 - 54 + 14 * (row % 2)
			school.formation.append(Vector2(x_offset, (row - 1) * 17 + randf_range(-4, 4)))
			school.offsets.append(Vector2.ZERO)
		schools.append(school)


func advance(delta: float) -> void:
	elapsed += delta
	for fish in puffers:
		_update_puffer(fish, delta)
	_update_submarine(delta)
	_update_torpedoes(delta)
	_update_schools(delta)
	queue_redraw()


func _update_puffer(fish: Puffer, delta: float) -> void:
	if fish.eaten > 0:
		fish.eaten -= delta
		# Do not pop back into view right in front of the shark.
		if fish.eaten <= 0 and shark.position.distance_to(fish.home) < 620:
			fish.eaten = 1.0
		fish.visible = fish.eaten <= 0
		return
	var phase := elapsed + fish.home.x
	fish.position = fish.home + Vector2(32 * sin(phase * 0.6), 13 * cos(phase))
	var away := shark.position - fish.position
	fish.rest = maxf(0, fish.rest - delta)
	var alert := away.length() < 146 and fish.rest <= 0
	fish.puffed = fish.puffed + delta if alert else 0.0
	if fish.puffed > PUFF_TIME:
		fish.puffed = 0.0
		fish.rest = REST_TIME
	fish.inflation = move_toward(fish.inflation, 1.0 if alert else 0.0, delta * 3.5)
	var frame := int(phase * 4) % 2
	if fish.inflation > 0.1:
		frame = 3 if fish.inflation > 0.78 else 2
	fish.texture = PUFFER[frame]
	fish.scale = Vector2.ONE * (0.29 + fish.inflation * 0.13)
	if shark.airborne:
		return
	var spiky := fish.inflation > 0.5
	var push := away if away.length() > 1 else Vector2.UP
	if shark.mouth.global_position.distance_to(fish.global_position) < 30 + 16 * fish.inflation:
		if spiky:
			# The spikes hurt and the fish stays alive.
			if shark.bump(push):
				fish.rest = REST_TIME
				hurt.emit(SPIKE_BITE_DAMAGE)
		# It deflates after a sting, so it must not be swallowed by the same collision.
		elif shark.bump_cooldown <= 0.0:
			_eat_puffer(fish)
			fed.emit(PUFFER_FOOD)
	elif spiky and away.length() < 60 and shark.bump(push):
		fish.rest = REST_TIME
		hurt.emit(SPIKE_TOUCH_DAMAGE)


func _eat_puffer(fish: Puffer) -> void:
	_tear(fish)
	fish.hide()
	fish.eaten = PUFFER_RESPAWN
	fish.inflation = 0.0
	fish.puffed = 0.0
	fish.rest = 0.0


func _tear(sprite: Sprite2D) -> void:
	var scraps := PaperScraps.new()
	scraps.position = sprite.position
	scraps.rotation = sprite.rotation
	add_child(scraps)
	var mirror := Vector2(-1 if sprite.flip_h else 1, -1 if sprite.flip_v else 1)
	scraps.tear_texture(sprite.texture, sprite.scale * mirror)


func _update_submarine(delta: float) -> void:
	if not submarine.visible:
		next_pass -= delta
		if next_pass > 0:
			return
		direction = -1.0 if shark.position.x < map_width * 0.5 else 1.0
		submarine.position.x = shark.position.x - direction * 1080
		submarine.flip_h = direction < 0
		submarine.show()
	submarine.position.x += direction * delta * 118
	submarine.position.y = 136 + sin(elapsed * 1.6) * 9
	submarine.texture = SUB[int(elapsed * 6) % 2]
	var away := shark.position - submarine.position
	if (away / Vector2(87, 55)).length_squared() < 1:
		shark.bump(Vector2(away.x * 0.35, 56 if away.y >= 0 else -56))
	if (absf(away.x) > 1250 or submarine.position.x < -90
			or submarine.position.x > map_width + 90):
		submarine.hide()
		next_pass = randf_range(15, 28)
		return
	reload = maxf(0.0, reload - delta)
	# Fires only forwards and from a distance that leaves time to swim away.
	var ahead := away.x * direction > absf(away.y) * 0.4
	if (reload <= 0 and ahead and not shark.airborne
			and away.length() > TORPEDO_RANGE.x and away.length() < TORPEDO_RANGE.y):
		_fire_torpedo()
		reload = RELOAD_TIME


func _fire_torpedo() -> void:
	var torpedo := Torpedo.new()
	torpedo.texture = TORPEDO
	torpedo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	torpedo.scale = Vector2.ONE * 0.28
	torpedo.position = submarine.position + Vector2(direction * 62, 8)
	torpedo.velocity = torpedo.position.direction_to(shark.position) * TORPEDO_SPEED
	torpedo.rotation = torpedo.velocity.angle()
	torpedo.flip_v = torpedo.velocity.x < 0
	add_child(torpedo)
	torpedoes.append(torpedo)


func _update_torpedoes(delta: float) -> void:
	for torpedo: Torpedo in torpedoes.duplicate():
		var next := torpedo.position + torpedo.velocity * delta
		torpedo.age += delta
		var done := torpedo.age > TORPEDO_LIFETIME or next.y < DiveGeometry.SURFACE_Y
		if not done and not shark.airborne and next.distance_to(shark.position) < 42:
			done = true
			if shark.bump(torpedo.velocity):
				hurt.emit(TORPEDO_DAMAGE)
		done = done or _hits_terrain(torpedo.position, next)
		torpedo.position = next
		if done:
			_tear(torpedo)
			torpedoes.erase(torpedo)
			torpedo.queue_free()


func _hits_terrain(from: Vector2, to: Vector2) -> bool:
	var path := PhysicsRayQueryParameters2D.create(to_global(from), to_global(to), 1)
	return not get_world_2d().direct_space_state.intersect_ray(path).is_empty()


func _center(school: School) -> Vector2:
	var phase := elapsed * 0.48 + school.home.x
	return school.home + Vector2(160 * sin(phase), 16 * sin(phase * 2))


func _update_schools(delta: float) -> void:
	for school in schools:
		var center := _center(school)
		for i in school.offsets.size():
			var away := center + school.formation[i] - shark.position
			var target := away.normalized() * 80 if away.length() < 105 else Vector2.ZERO
			target.y = clampf(target.y, -48, 48)
			var speed := 240 if target != Vector2.ZERO else 42
			school.offsets[i] = school.offsets[i].move_toward(target, delta * speed)


func _draw() -> void:
	var view := (get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(180)
	for school in schools:
		var center := _center(school)
		if not view.has_point(center):
			continue
		for i in school.offsets.size():
			var point := center + school.formation[i] + school.offsets[i]
			point.y += sin(elapsed * 3 + i) * 3
			var heading := cos(elapsed * 0.48 + school.home.x)
			if absf(school.offsets[i].x) > 5:
				heading = school.offsets[i].x
			var size := Vector2(26 + i % 4 * 3, 21)
			draw_set_transform(point, 0, Vector2(-1 if heading < 0 else 1, 1))
			draw_texture_rect(FISH[(int(elapsed * 4) + i) % 2], Rect2(-size / 2, size), false, Color(1, 1, 1, 0.72))
