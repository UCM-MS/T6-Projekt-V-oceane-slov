@tool
extends Polygon2D
## A polygon drawn in colored pencil: textured fill, wobbly graphite outline and,
## for big pieces of ground, inner layers colored in with darker pencils.
## Color tints the fill (white keeps the pencil colors of the texture).

const SketchStyle = preload("res://sketch_style.gd")

var _changes := SketchStyle.RebuildQueue.new()

@export var fill: SketchStyle.Fill = SketchStyle.Fill.PENCIL:
	set(value):
		fill = value
		_changes.request(self, _rebuild)
@export var outline: SketchStyle.Outline = SketchStyle.Outline.CLOSED:
	set(value):
		outline = value
		_changes.request(self, _rebuild)
@export_range(0.0, 1.0) var outline_strength := 1.0:
	set(value):
		outline_strength = value
		_changes.request(self, _rebuild)
## Inner layers of earth (see SketchStyle.GROUND_STRATA), for the main seabed.
@export var strata := false:
	set(value):
		strata = value
		_changes.request(self, _rebuild)
## Changes the shape of the wobble; 0 picks one from the node name.
@export var sketch_seed := 0:
	set(value):
		sketch_seed = value
		_changes.request(self, _rebuild)

var _sketch: Node2D
var _built_polygon := PackedVector2Array()


func _ready() -> void:
	set_process(Engine.is_editor_hint())
	_rebuild()


func _process(_delta: float) -> void:
	# In the editor, follow changes of the polygon itself.
	if polygon != _built_polygon:
		_rebuild()


func _rebuild() -> void:
	if is_instance_valid(_sketch):
		_sketch.queue_free()
	_built_polygon = polygon.duplicate()
	if fill == SketchStyle.Fill.NONE:
		texture = null
	else:
		SketchStyle.apply_fill(self, fill)
	if polygon.size() < 3:
		return
	# Internal, so it is never saved into the scene, even when edited in the editor.
	_sketch = Node2D.new()
	add_child(_sketch, false, Node.INTERNAL_MODE_FRONT)
	var used_seed := sketch_seed if sketch_seed != 0 else absi(hash(String(name))) % 100000
	if strata:
		SketchStyle.add_strata(_sketch, polygon, used_seed)
	SketchStyle.add_outline(_sketch, polygon, outline, used_seed, outline_strength)
	if not Engine.is_editor_hint():
		# Pencil texture in world coordinates, so it continues across neighboring tiles
		# (also mirrored ones). Not in the editor, where it would be saved into the scene.
		uv = global_transform * polygon
		for part in _sketch.get_children():
			if part is Polygon2D:
				part.uv = global_transform * (part as Polygon2D).polygon
