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
var _shining := false
var _twinkle := randf() * TAU

const Art := preload("res://art.gd")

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
	else:
		# A twinkle now and then.
		var shining := sin(_twinkle) > 0.96
		if shining != _shining:
			_shining = shining
			queue_redraw()


func _height() -> float:
	if _landed:
		return rest_height
	return lerpf(160.0, rest_height, _t) + 240.0 * 4.0 * _t * (1.0 - _t)


func _draw() -> void:
	var h := _height()
	if not _landed:
		Art.shadow(self, 26.0, Vector2.ZERO, 0.7)
	Art.draw_centered(self, "coin", Vector2(0, -h))
	if _landed and sin(_twinkle) > 0.96:
		var p := Art.snap(Vector2(5, -h - 5))
		draw_rect(Rect2(p - Vector2(6.25, 1.25), Vector2(12.5, 2.5)), Color.WHITE)
		draw_rect(Rect2(p - Vector2(1.25, 6.25), Vector2(2.5, 12.5)), Color.WHITE)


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
