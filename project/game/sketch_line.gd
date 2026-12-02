@tool
extends Line2D
## A plant stalk or a rim drawn in colored pencil, with a thin graphite contour behind it.
## Default color tints the pencil stroke.

const SketchStyle = preload("res://sketch_style.gd")

@export var contour := true:
	set(value):
		contour = value
		_queue_rebuild()

var _contour_line: Line2D
var _built_points := PackedVector2Array()
var _rebuild_queued := false


func _ready() -> void:
	_rebuild()


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() and (points != _built_points or (_contour_line != null
			and not is_equal_approx(_contour_line.width, width + 3.0))):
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
	SketchStyle.style_line(self, SketchStyle.COLOR_LINE)
	if is_instance_valid(_contour_line):
		_contour_line.queue_free()
	_contour_line = null
	_built_points = points.duplicate()
	if not contour or points.size() < 2:
		return
	var used_seed := absi(hash(String(name))) % 100000
	_contour_line = SketchStyle.make_line(SketchStyle.wobble(points, closed, 1.2, used_seed),
			closed, width + 3.0, Color(1, 1, 1, 0.9))
	_contour_line.show_behind_parent = true
	add_child(_contour_line, false, Node.INTERNAL_MODE_FRONT)
