@tool
extends Node2D
## Pencil outline of another polygon, drawn where this node is in the scene tree.
## Use it when other drawings lie on top of a polygon but its outline should stay
## visible, e.g. the seabed under strips of sand.

const SketchStyle = preload("res://sketch_style.gd")

@export var source: Polygon2D:
	set(value):
		source = value
		_queue_rebuild()
@export var mode: SketchStyle.Outline = SketchStyle.Outline.SURFACE:
	set(value):
		mode = value
		_queue_rebuild()
@export_range(0.0, 1.0) var strength := 1.0:
	set(value):
		strength = value
		_queue_rebuild()
@export var sketch_seed := 1:
	set(value):
		sketch_seed = value
		_queue_rebuild()

var _sketch: Node2D
var _built_polygon := PackedVector2Array()
var _rebuild_queued := false


func _ready() -> void:
	_rebuild()


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() and source != null and source.polygon != _built_polygon:
		_rebuild()
	elif not Engine.is_editor_hint():
		set_process(false)


func _queue_rebuild() -> void:
	if not is_inside_tree() or _rebuild_queued:
		return
	_rebuild_queued = true
	_rebuild.call_deferred()


func _rebuild() -> void:
	_rebuild_queued = false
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
