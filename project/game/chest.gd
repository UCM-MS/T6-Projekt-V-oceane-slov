extends "res://quest_site.gd"

const OPEN := preload("res://sprites/Chest_Open.png")


func open() -> void:
	var animation := create_tween().set_trans(Tween.TRANS_SINE)
	animation.tween_property($Art, "scale:y", 0.24, 0.12)
	animation.tween_callback(func(): $Art.texture = OPEN)
	animation.tween_property($Art, "scale:y", 0.3, 0.2).set_trans(Tween.TRANS_BACK)
	animation.tween_callback($Pearl.show)
	animation.tween_property($Pearl, "position:y", -104.0, 0.65)
	animation.parallel().tween_property($Pearl, "scale", Vector2.ONE * 0.28, 0.45).from(Vector2.ZERO)
	animation.tween_interval(0.55)
	await animation.finished
