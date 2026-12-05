extends Node2D
## One coin. Flies from the mint machine's die in an arc and lands on the
## coin pile. Grade is kept (always 1, plain tin) in case grades come back
## from somewhere other than stamp timing.

var grade := 1
var start := Vector2.ZERO
var target := Vector2.ZERO
## How high it sits once landed, so the pile builds up.
var rest_height := 0.0
var flight_time := 0.6
var delay := 0.0
## Taken from the pile (by a thief or a repair): it disappears when it lands.
var vanish := false

var _t := 0.0
var _landed := false
var _twinkle := randf() * TAU

signal landed(coin: Node2D)


func _ready() -> void:
	add_to_group("coins")
	position = start
	visible = delay <= 0.0


func _process(delta: float) -> void:
	if delay > 0.0:
		delay -= delta
		visible = delay <= 0.0
		return
	_twinkle += delta * 3.0
	if not _landed:
		_t = minf(_t + delta / flight_time, 1.0)
		position = start.lerp(target, _t)
		if _t >= 1.0:
			if vanish:
				queue_free()
				return
			_landed = true
			landed.emit(self)
		queue_redraw()
	elif grade == 2:
		queue_redraw()


func _height() -> float:
	if _landed:
		return rest_height
	return lerpf(160.0, rest_height, _t) + 240.0 * 4.0 * _t * (1.0 - _t)


func _draw() -> void:
	var h := _height()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 12.0, Color(0, 0, 0, 0.2))
	var face: Color
	match grade:
		0: face = Color(0.42, 0.42, 0.38)
		1: face = Color(0.76, 0.78, 0.82)
		_: face = Color(0.97, 0.97, 1.0)
	draw_set_transform(Vector2(0, -h), 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2(0, 4), 13.0, face.darkened(0.35))  # Rim/edge.
	draw_circle(Vector2.ZERO, 13.0, face)
	draw_circle(Vector2.ZERO, 8.0, face.darkened(0.12))      # Stamped face.
	if grade == 0:
		draw_circle(Vector2(4, -2), 4.0, face.darkened(0.4))  # Dent.
	draw_set_transform(Vector2.ZERO)
	if grade == 2 and _landed and sin(_twinkle) > 0.85:
		var p := Vector2(5, -h - 4)
		draw_line(p - Vector2(7, 0), p + Vector2(7, 0), Color.WHITE, 2.0)
		draw_line(p - Vector2(0, 7), p + Vector2(0, 7), Color.WHITE, 2.0)


## Send this coin flying off the pile to a point, where it disappears.
func fly_away(to: Vector2) -> void:
	vanish = true
	remove_from_group("coins")
	start = position
	target = to
	_t = 0.0
	_landed = false
	flight_time = 0.35
	rest_height = 40.0
