extends CharacterBody2D

const Collection = preload("res://shark_collection.gd")
const SWIM_SPEED := 240.0
const SWIM_ACCELERATION := 800.0
const DiveGeometry = preload("res://dive_geometry.gd")
const JUMP_MIN_SPEED := 140.0
const AIR_GRAVITY := 700.0
const WaterSplash = preload("res://water_splash.gd")
const SwimFacing = preload("res://swim_facing.gd")
const CURSOR_HOLD_MS := 200
const CURSOR_DRAG_DISTANCE := 8.0

var swim_bounds := DiveGeometry.SWIM_BOUNDS
var airborne := false
var recoil := Vector2.ZERO
var bump_cooldown := 0.0
var entry_time := 0.0
var entry_duration := 0.0
var cursor_position := Vector2.ZERO
var swim_target := Vector2.ZERO
var has_swim_target := false
var following_cursor := false
var press_position := Vector2.ZERO
var press_time := 0
var cursor_dragged := false
var facing := SwimFacing.new()
var last_direction := Vector2.RIGHT

@onready var visual: Node2D = $Visual
@onready var mouth: Marker2D = $Visual/Mouth
@onready var swim_sprite: AnimatedSprite2D = $Visual/Sprite


func _ready() -> void:
	var frames := SpriteFrames.new()
	frames.add_animation(&"swim")
	frames.set_animation_speed(&"swim", 6.0)
	frames.add_animation(&"dead")
	frames.add_frame(&"dead", Collection.SKINS[Collection.selected].dead)
	for texture: Texture2D in Collection.SKINS[Collection.selected].frames:
		frames.add_frame(&"swim", texture)
	swim_sprite.sprite_frames = frames
	swim_sprite.animation = &"swim"
	swim_sprite.scale = Vector2.ONE * 102.0 / frames.get_frame_texture(&"swim", 0).get_width()


## Knocks the shark back. Returns false while it cannot be hit (in the air or just after a bump).
func bump(direction: Vector2) -> bool:
	if airborne or not is_physics_processing() or bump_cooldown > 0.0:
		return false
	cancel_mouse_swim()
	velocity = Vector2.ZERO
	recoil = direction.normalized() * 360.0
	bump_cooldown = 1.1
	return true


func flash_hurt() -> void:
	visual.modulate = Color(1.0, 0.45, 0.4)
	create_tween().tween_property(visual, "modulate", Color.WHITE, 0.6)


## The shark turns belly up and floats towards the surface.
func faint() -> void:
	pause_swimming()
	swim_sprite.play(&"dead")
	var drift := create_tween().set_trans(Tween.TRANS_SINE)
	drift.tween_property(self, "position:y", maxf(swim_bounds.position.y + 12.0, position.y - 34.0), 1.8)
	await drift.finished


func _physics_process(delta: float) -> void:
	bump_cooldown = maxf(0.0, bump_cooldown - delta)
	var previous_position := position
	if airborne:
		_move_in_air(delta)
	else:
		_move_in_water(delta)

	visual.transform = facing.update(last_direction, delta, Vector2.ZERO)
	var is_moving := not (position - previous_position).is_zero_approx()
	if is_moving and not swim_sprite.is_playing():
		swim_sprite.play()
	elif not is_moving and swim_sprite.is_playing():
		swim_sprite.stop()
	queue_redraw()


func _move_in_water(delta: float) -> void:
	if not recoil.is_zero_approx():
		# Use the same terrain collisions and surface limits as normal swimming.
		var target := (position + recoil * delta).clamp(swim_bounds.position, swim_bounds.end)
		move_and_collide(target - position)
		recoil = recoil.move_toward(Vector2.ZERO, 960.0 * delta)
		return
	var direction := Input.get_vector("swim_left", "swim_right", "swim_up", "swim_down")
	if direction != Vector2.ZERO:
		cancel_mouse_swim()
	else:
		if following_cursor:
			_set_swim_target(cursor_position)
		if has_swim_target:
			direction = position.direction_to(swim_target)

	var recovering := entry_time < entry_duration
	if recovering:
		entry_time = minf(entry_time + delta, entry_duration)
		var steering := entry_time / entry_duration
		velocity = velocity.move_toward(direction * SWIM_SPEED, SWIM_ACCELERATION * steering * steering * delta)
	elif direction == Vector2.ZERO:
		velocity = Vector2.ZERO
	else:
		velocity = velocity.move_toward(direction * SWIM_SPEED, SWIM_ACCELERATION * delta)

	var next_position := position + velocity * delta
	if has_swim_target and not recovering and position.distance_to(swim_target) <= velocity.length() * delta:
		next_position = swim_target

	var surface_y := swim_bounds.position.y
	if next_position.y <= surface_y and velocity.y <= -JUMP_MIN_SPEED:
		airborne = true
		has_swim_target = false
		next_position.y = surface_y
		_spawn_splash(next_position.x, 1.0)
	elif has_swim_target and next_position == swim_target and not following_cursor:
		cancel_mouse_swim()

	next_position = next_position.clamp(swim_bounds.position, swim_bounds.end)
	var previous_position := position
	var collision := move_and_collide(next_position - position)
	if collision != null:
		move_and_collide(collision.get_remainder().slide(collision.get_normal()))
		velocity = velocity.slide(collision.get_normal())
	var motion := position - previous_position
	if not motion.is_zero_approx():
		last_direction = motion


func _move_in_air(delta: float) -> void:
	velocity.y += AIR_GRAVITY * delta
	position += velocity * delta
	position.x = clampf(position.x, swim_bounds.position.x, swim_bounds.end.x)
	last_direction = velocity
	var surface_y := swim_bounds.position.y
	if position.y >= surface_y:
		position.y = surface_y
		airborne = false
		entry_time = 0.0
		entry_duration = clampf(velocity.y / 1000.0, 0.18, 0.38)
		_spawn_splash(position.x, 1.2)


func _spawn_splash(x: float, intensity: float) -> void:
	var splash := WaterSplash.new()
	splash.position = Vector2(x, swim_bounds.position.y)
	splash.strength = clampf(absf(velocity.y) / SWIM_SPEED, 0.6, 1.3) * intensity
	add_sibling(splash)


func _unhandled_input(event: InputEvent) -> void:
	if not is_physics_processing() or airborne:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		press_position = event.position
		press_time = Time.get_ticks_msec()
		cursor_dragged = false
		following_cursor = true
		_set_swim_target(event.position)
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not following_cursor:
		return
	if event is InputEventMouseMotion:
		cursor_dragged = cursor_dragged or press_position.distance_to(event.position) >= CURSOR_DRAG_DISTANCE
		_set_swim_target(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		var held := Time.get_ticks_msec() - press_time >= CURSOR_HOLD_MS
		if airborne or held or cursor_dragged or press_position.distance_to(event.position) >= CURSOR_DRAG_DISTANCE:
			cancel_mouse_swim()
		else:
			following_cursor = false
			_set_swim_target(event.position)


func _notification(what: int) -> void:
	if following_cursor and what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_PAUSED]:
		cancel_mouse_swim()


func _set_swim_target(screen_position: Vector2) -> void:
	cursor_position = screen_position
	if airborne:
		return
	var target := get_canvas_transform().affine_inverse() * screen_position
	swim_target = target.clamp(Vector2(swim_bounds.position.x, -120.0), swim_bounds.end)
	has_swim_target = true


func pause_swimming() -> void:
	recoil = Vector2.ZERO
	cancel_mouse_swim()
	set_physics_process(false)
	swim_sprite.pause()


func cancel_mouse_swim() -> void:
	following_cursor = false
	has_swim_target = false
	queue_redraw()


func _draw() -> void:
	if has_swim_target:
		draw_arc(to_local(swim_target), 10.0, 0.0, TAU, 24, Color(0.8, 0.95, 1.0), 2.0, true)
