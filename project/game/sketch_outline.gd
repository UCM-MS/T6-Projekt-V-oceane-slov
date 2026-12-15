@tool
extends Node2D
## Pencil outline of another polygon, drawn where this node is in the scene tree.
## Use it when other drawings lie on top of a polygon but its outline should stay
## visible, e.g. the seabed under strips of sand.

const SketchStyle = preload("res://sketch_style.gd")

var _changes := SketchStyle.RebuildQueue.new()

@export var source: Polygon2D:
	set(value):
		source = value
		_changes.request(self, _rebuild)
@export var mode: SketchStyle.Outline = SketchStyle.Outline.SURFACE:
	set(value):
		mode = value
		_changes.request(self, _rebuild)
@export_range(0.0, 1.0) var strength := 1.0:
	set(value):
		strength = value
		_changes.request(self, _rebuild)
@export var sketch_seed := 1:
	set(value):
		sketch_seed = value
		_changes.request(self, _rebuild)

var _sketch: Node2D
var _built_polygon := PackedVector2Array()


func _ready() -> void:
	set_process(Engine.is_editor_hint())
	_rebuild()


func _process(_delta: float) -> void:
	if source != null and source.polygon != _built_polygon:
		_rebuild()


func _rebuild() -> void:
	if is_instance_valid(_sketch):
		_sketch.queue_free()
	if source == null:
		return
	_built_polygon = source.polygon.duplicate()
	_sketch = Node2D.new()
	add_child(_sketch, false, Node.INTERNAL_MODE_FRONT)
	# Draw in the source's coordinates, wherever this node is.
	_sketch.transform = global_transform.affine_inverse() * source.global_transform
	SketchStyle.add_outline(_sketch, source.polygon, mode, sketch_seed, strength)
