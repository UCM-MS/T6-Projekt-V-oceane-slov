extends Node2D

const LIFETIME := 0.83

class Scrap:
	var paper: Polygon2D
	var velocity: Vector2
	var spin: float

var scraps: Array[Scrap] = []
var age := 0.0


# Cut the current animation frame along a shared irregular grid.
func tear(sprite: AnimatedSprite2D) -> void:
	var frame := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	tear_texture(frame, sprite.scale * Vector2(-1 if sprite.flip_h else 1, 1))


func tear_texture(frame: Texture2D, scale_factor: Vector2) -> void:
	var atlas := frame as AtlasTexture
	var size := frame.get_size()
	var grid: Array[Vector2] = []
	for row in 4:
		for col in 5:
			var point := Vector2(col / 4.0, row / 3.0)
			if col > 0 and col < 4:
				point.x += randf_range(-0.09, 0.09)
			if row > 0 and row < 3:
				point.y += randf_range(-0.12, 0.12)
			grid.append(point * size)
	for row in 3:
		for col in 4:
			var i := row * 5 + col
			var center := (grid[i] + grid[i + 6]) * 0.5
			var piece := Scrap.new()
			var paper := Polygon2D.new()
			piece.paper = paper
			paper.texture = atlas.atlas if atlas else frame
			var uv := PackedVector2Array()
			var points := PackedVector2Array()
			for index in [i, i + 1, i + 6, i + 5]:
				uv.append(grid[index] + (atlas.region.position if atlas else Vector2.ZERO))
				points.append((grid[index] - center) * scale_factor)
			paper.polygon = points
			paper.uv = uv
			var offset := (center - size / 2) * scale_factor
			paper.position = offset * 0.45
			piece.velocity = offset.normalized().rotated(randf_range(-0.45, 0.45)) * randf_range(70, 145)
			piece.velocity.y -= 38
			piece.spin = randf_range(-7, 7)
			add_child(paper)
			scraps.append(piece)


func _process(delta: float) -> void:
	age += delta
	if age >= LIFETIME:
		queue_free()
		return
	modulate.a = 1.0 - smoothstep(0.38, LIFETIME, age)
	for piece in scraps:
		piece.velocity = piece.velocity.lerp(Vector2(0, 42), 1.0 - exp(-delta * 2.4))
		piece.paper.position += piece.velocity * delta
		piece.paper.rotation += piece.spin * delta
		piece.paper.scale.x = cos(piece.spin * age)
