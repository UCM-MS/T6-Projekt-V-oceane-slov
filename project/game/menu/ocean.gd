extends Control

const CUTOUT = preload("res://menu/cutout.gdshader")
const BUTTERFLY := [preload("res://sprites/Butterflyfish_1.png"), preload("res://sprites/Butterflyfish_2.png")]
const ANGEL := [preload("res://sprites/Angelfish_1.png"), preload("res://sprites/Angelfish_2.png")]
const JELLY := [preload("res://sprites/Jellyfish_1.png"), preload("res://sprites/Jellyfish_2.png")]
const CRAB := [preload("res://sprites/FiddlerCrab_1.png"), preload("res://sprites/FiddlerCrab_2.png")]
const HERRING := [preload("res://sprites/Herring_1.png"), preload("res://sprites/Herring_2.png")]
const SHARK := [preload("res://sprites/WhTipReef_Swim_1.png"),
	preload("res://sprites/WhTipReef_Swim_2.png"), preload("res://sprites/WhTipReef_Swim_3.png")]
const SHARK_LAP_SECONDS := 14.0
const SHARK_NEAR_WIDTH := 300.0
const SHARK_FAR_WIDTH := 226.0

var cutout_material := ShaderMaterial.new()
var school: Array[Sprite2D] = []
var offsets: Array[Vector2] = []
var elapsed := 0.0
var shark: Sprite2D
var butterfly: Sprite2D
var angel: Sprite2D
var jelly: Sprite2D
var crab: Sprite2D


func _ready() -> void:
	cutout_material.shader = CUTOUT
	$Bubbles.draw.connect(_draw_bubbles)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 10:
		var fish := Sprite2D.new()
		fish.texture = HERRING[i % 2]
		fish.modulate.a = 0.58
		fish.scale = Vector2.ONE * rng.randf_range(26, 42) / fish.texture.get_width()
		offsets.append(Vector2((i % 5) * 39 + rng.randf_range(-6, 6),
				(i / 5) * 24 + rng.randf_range(-9, 9)))
		school.append(fish)
		add_child(fish)

	butterfly = _cutout(BUTTERFLY[0], 96)
	jelly = _cutout(JELLY[0], 69)
	angel = _cutout(ANGEL[0], 106)
	crab = _cutout(CRAB[0], 106)
	shark = _cutout(SHARK[0], SHARK_NEAR_WIDTH)
	_process(0.0)


func _cutout(texture: Texture2D, width: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.scale = Vector2.ONE * width / texture.get_width()
	sprite.material = cutout_material
	add_child(sprite)
	return sprite


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	elapsed += delta
	# Turn together above the shark, with a slight delay along the school.
	for i in school.size():
		var fish := school[i]
		var phase := elapsed * 0.32 - 1.1 - offsets[i].x * 0.0007
		fish.position = offsets[i] + Vector2(590 + 87 * cos(phase),
				77 + 9 * sin(phase * 2.0) + 4 * sin(elapsed * 1.6 + i))
		fish.flip_h = sin(phase) > 0.0
		fish.texture = HERRING[int(elapsed * 3.5 + i * 0.7) % 2]
	_circle_shark()

	_cross_screen(butterfly, 547, 46)
	butterfly.position.y = 126 + 14 * sin(elapsed * 0.9)
	butterfly.texture = BUTTERFLY[int(elapsed * 4.0) % 2]
	_cross_screen(angel, 714, -58)
	angel.position.y = 349 + 13 * cos(elapsed * 1.2)
	angel.texture = ANGEL[int(elapsed * 3.5) % 2]
	_cross_screen(jelly, 840, -19)
	jelly.position.y = 157 + 29 * sin(elapsed * 0.55) - 6 * sin(elapsed * 3.0)
	jelly.texture = JELLY[int(elapsed * 3.0 / PI) % 2]

	_cross_screen(crab, 525, 32)
	crab.position.y = $Seabed.floor_height(crab.position.x) - 47
	crab.texture = CRAB[int(elapsed * 5.0) % 2]


func _circle_shark() -> void:
	var phase := elapsed * TAU / SHARK_LAP_SECONDS
	var side := sin(phase)
	var depth := cos(phase)
	shark.position = Vector2(716 + 96 * side, 224 + 41 * depth)
	shark.texture = SHARK[int(elapsed * 3.0) % SHARK.size()]

	# Foreshorten the paper cutout as it turns, keeping the dorsal fin upright.
	var width := lerpf(SHARK_FAR_WIDTH, SHARK_NEAR_WIDTH, (depth + 1.0) * 0.5)
	var turn := smoothstep(0.0, 0.48, absf(depth))
	shark.scale = Vector2(lerpf(0.58, 1.0, turn), 1.0) * width / shark.texture.get_width()
	shark.flip_h = depth < 0.0
	shark.rotation = -0.22 * side * clampf(depth * 5.0, -1.0, 1.0)


# Turn beyond the frame so the direction change is invisible.
func _cross_screen(sprite: Sprite2D, start_x: float, speed: float) -> void:
	const MARGIN := 56.0
	var span := size.x + 2.0 * MARGIN
	var distance := fposmod(start_x + MARGIN + elapsed * speed, 2.0 * span)
	sprite.position.x = minf(distance, 2.0 * span - distance) - MARGIN
	sprite.flip_h = (distance >= span) != (speed < 0.0)


func _draw_bubbles() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 62
	for i in 42:
		var point := Vector2(rng.randf_range(0, 960), rng.randf_range(10, 380))
		$Bubbles.draw_arc(point, rng.randf_range(1, 6), 0, TAU, 18, Color(0.87, 1, 0.97, 0.47), 1.2, true)
