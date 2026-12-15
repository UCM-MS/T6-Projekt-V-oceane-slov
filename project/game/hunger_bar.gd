extends Control
## How full the shark is. It empties only when the shark has not eaten for a while;
## hazards (pufferfish spikes, torpedoes) take a bite out of it at once.

signal starved

const FULL := preload("res://sprites/HungerBar_Base.png")
const EMPTY := preload("res://sprites/HungerBar_Empty.png")
## The part of the drawing that fills up, in pixels of the texture.
const FILL := Rect2(163, 40, 755, 94)

const MAX := 100.0
## Seconds after a meal before the shark starts getting hungry again.
const GRACE := 3.0
const DRAIN_PER_SECOND := 0.8
const LOW := 30.0

## The scanned paper is gray; brighten it so the colors stay clear.
const PAPER_BRIGHTNESS := 1.4
const GOOD := Color("7fdc8f")
const WARNING := Color("ffce52")
const CRITICAL := Color("ff7959")

var food := MAX
var shown := MAX
var since_meal := 0.0
var flash := 0.0
var flash_color := Color.WHITE
var time := 0.0


func feed(amount: float) -> void:
	food = minf(MAX, food + amount)
	since_meal = 0.0
	_flash(Color.WHITE)


func hurt(amount: float) -> void:
	_flash(CRITICAL)
	_lose(amount)


## Called only while the shark swims, so reading a question never makes it hungry.
func advance(delta: float) -> void:
	since_meal += delta
	if since_meal > GRACE:
		_lose(DRAIN_PER_SECOND * delta)


func _lose(amount: float) -> void:
	if food <= 0.0:
		return
	food = maxf(0.0, food - amount)
	if food <= 0.0:
		starved.emit()


func _flash(color: Color) -> void:
	flash = 1.0
	flash_color = color


func _process(delta: float) -> void:
	time += delta
	shown = move_toward(shown, food, delta * 60.0)
	flash = move_toward(flash, 0.0, delta * 2.5)
	queue_redraw()


func _draw() -> void:
	var ratio := size.x / EMPTY.get_width()
	var shake := sin(time * 55.0) * 4.0 * flash if flash_color == CRITICAL else 0.0
	draw_set_transform(Vector2(shake, 0.0), 0.0, Vector2.ONE * ratio)
	draw_texture(EMPTY, Vector2.ZERO)

	var color := GOOD
	if food < LOW:
		color = CRITICAL.lerp(WARNING, 0.5 + 0.5 * sin(time * 7.0))
	elif food < 60.0:
		color = WARNING
	var part := Rect2(FILL.position, Vector2(FILL.size.x * shown / MAX, FILL.size.y))
	color = color.lerp(flash_color, flash * 0.7) * PAPER_BRIGHTNESS
	draw_texture_rect_region(FULL, part, part, Color(color, 1.0))
