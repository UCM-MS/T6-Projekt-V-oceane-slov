extends Button

var zoom: Tween


func _ready() -> void:
	resized.connect(_center_pivot)
	_center_pivot()
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))
	visibility_changed.connect(reset_hover)


func _center_pivot() -> void:
	pivot_offset = size * 0.5


func reset_hover() -> void:
	if zoom:
		zoom.kill()
	scale = Vector2.ONE


func _set_hover(hovered: bool) -> void:
	if zoom:
		zoom.kill()
	if not is_visible_in_tree() or disabled:
		scale = Vector2.ONE
		return
	var target := minf(1.05, 1.0 + 14.0 / maxf(size.x, 1)) if hovered else 1.0
	zoom = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	zoom.tween_property(self, "scale", Vector2.ONE * target, 0.13)
