extends Node2D

const DiveGeometry = preload("res://dive_geometry.gd")
const SwimFacing = preload("res://swim_facing.gd")

var floor_profile := PackedVector2Array()
var swim_bounds: Rect2
var floor_clearance := 24.0
var escape_message := "Ryba ušla. Pozri si správny tvar."
var facing := SwimFacing.new(-1.0)
var facing_direction := Vector2.LEFT
var turns_to_motion := true

var velocity := Vector2(
	randf_range(24.0, 42.0) * (-1.0 if randf() < 0.5 else 1.0),
	randf_range(7.0, 14.0) * (-1.0 if randf() < 0.5 else 1.0)
)
var course_phase := randf_range(0.0, TAU)

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var movement_audio := get_node_or_null("MovementAudio") as AudioStreamPlayer2D


func _process(delta: float) -> void:
	if turns_to_motion:
		face_direction(facing_direction, delta)

func play_swim_animation(animation: StringName) -> void:
	sprite.play(animation)


func update_movement_audio(listener_position: Vector2, previous_position: Vector2) -> void:
	if movement_audio == null:
		return
	var in_range := global_position.distance_to(listener_position) < movement_audio.max_distance
	if position != previous_position and in_range:
		if not movement_audio.playing:
			movement_audio.play()
	else:
		stop_movement_audio()


func stop_movement_audio() -> void:
	if movement_audio != null and movement_audio.playing:
		movement_audio.stop()


func touches_mouth(mouth_position: Vector2) -> bool:
	if is_zero_approx(sprite.global_transform.determinant()):
		return false

	var frame := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var hitbox := Rect2(sprite.offset, frame.get_size())
	if sprite.centered:
		hitbox.position -= hitbox.size * 0.5
	return hitbox.has_point(sprite.to_local(mouth_position))


func swim(delta: float, bounds: Rect2) -> void:
	course_phase += delta * 0.7
	velocity = velocity.rotated(sin(course_phase) * 0.3 * delta)
	_move_swimmer(delta, bounds)

func _move_swimmer(delta: float, bounds: Rect2) -> void:
	var next_position := position + velocity * delta
	if next_position.x <= bounds.position.x or next_position.x >= bounds.end.x:
		velocity.x = -velocity.x
	var floor_limit := swim_floor_y(clampf(next_position.x, bounds.position.x, bounds.end.x), bounds)
	if next_position.y <= bounds.position.y or next_position.y >= floor_limit:
		velocity.y = -velocity.y

	position = next_position.clamp(bounds.position, Vector2(bounds.end.x, floor_limit))
	facing_direction = velocity

func face_direction(direction: Vector2, delta: float) -> void:
	transform = facing.update(direction, delta, position, true)


func swim_floor_y(x: float, bounds: Rect2) -> float:
	return clampf(DiveGeometry.floor_y(floor_profile, x) - floor_clearance, bounds.position.y, bounds.end.y)
