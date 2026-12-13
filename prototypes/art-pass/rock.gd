extends Node2D
## A lump of junk thrown at Bubbles' tank. Flies in an arc to where the tank
## was when it was thrown. Smash it (aim the hand's shadow at the rock's
## shadow) to knock it away harmlessly.

signal landed(rock: Node2D)

const Art := preload("res://art.gd")

var start := Vector2.ZERO
var target := Vector2.ZERO
var flight_time := 1.1
var peak := 260.0
var knocked := false

var _t := 0.0
var _knock_velocity := Vector2.ZERO
var _knock_height := 0.0
var _knock_vspeed := 0.0
var _fade := 1.0


func _ready() -> void:
	add_to_group("rocks")
	position = start


## The rock's height above its shadow.
func height() -> float:
	if knocked:
		return _knock_height
	return lerpf(120.0, 60.0, _t) + peak * 4.0 * _t * (1.0 - _t)


func is_hit_by(point: Vector2, radius: float) -> bool:
	if knocked:
		return false
	return point.distance_to(global_position) < 55.0 + radius or point.distance_to(global_position + Vector2(0, -height())) < 45.0 + radius


func is_swiped_by(from: Vector2, to: Vector2, radius: float) -> bool:
	if knocked:
		return false
	var closest := Geometry2D.get_closest_point_to_segment(global_position, from, to)
	return closest.distance_to(global_position) < 55.0 + radius


func knock_away(from: Vector2) -> void:
	knocked = true
	_knock_height = height()
	_knock_velocity = (global_position - from).normalized() * 900.0 + Vector2(0, -200)
	_knock_vspeed = 600.0


func _process(delta: float) -> void:
	if knocked:
		_knock_vspeed -= 1800.0 * delta
		_knock_height = maxf(_knock_height + _knock_vspeed * delta, 0.0)
		position += _knock_velocity * delta
		_fade -= delta * 1.5
		if _fade <= 0.0:
			queue_free()
	else:
		_t = minf(_t + delta / flight_time, 1.0)
		position = start.lerp(target, _t)
		if _t >= 1.0:
			landed.emit(self)
			queue_free()
	queue_redraw()


func _draw() -> void:
	var h := height()
	Art.shadow(self, 52.0, Vector2.ZERO, _fade)
	# Tumbles in quarter turns, so the pixels stay square.
	var turn := floorf(_t * 10.0) * PI / 2.0
	Art.draw_centered(self, "rock", Vector2(0, -h), turn, Color(1, 1, 1, _fade))
