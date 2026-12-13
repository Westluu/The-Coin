extends Node2D
## Test robot vacuum, for Q2: does sweeping by hand make you want this?
## Drives to the nearest scrap on the floor, sucks it up, and when its bag
## is full (or the floor is clear) drives to the mint room doorway to empty it.
## Deliberately slower than a good sweep by hand: automation gives the
## average, your hands give the best.

const Layout := preload("res://layout.gd")
const Art := preload("res://art.gd")

@export var speed := 220.0            ## Driving speed, pixels per second.
@export var suck_radius := 80.0       ## Scrap within this distance gets pulled in.
@export var capacity := 30            ## Pieces it holds before it must empty its bag.
@export var radius := 30.0

enum State { SEEK, EMPTY }

var bag := 0
var _state := State.SEEK
var _heading := Vector2.RIGHT


func _process(delta: float) -> void:
	var door := Vector2(Layout.JUNKYARD.end.x - radius, 0)
	var target := door
	if _state == State.SEEK:
		var nearest := _nearest_scrap()
		if nearest:
			target = nearest.global_position
		elif bag > 0:
			_state = State.EMPTY
	if _state == State.EMPTY or (_state == State.SEEK and bag == 0 and target == door):
		target = door

	var to_target := target - global_position
	if to_target.length() > 4.0:
		_heading = _heading.lerp(to_target.normalized(), 1.0 - exp(-8.0 * delta)).normalized()
		global_position += _heading * minf(speed * delta, to_target.length())

	if _state == State.SEEK:
		_suck(delta)
		if bag >= capacity:
			_state = State.EMPTY
	elif global_position.distance_to(door) < 12.0:
		_empty()
	queue_redraw()


func _nearest_scrap() -> Node2D:
	var best: Node2D = null
	var best_distance := INF
	for piece in get_tree().get_nodes_in_group("scrap"):
		if piece.height > 6.0 or piece.in_mint:
			continue
		var d := global_position.distance_squared_to(piece.global_position)
		if d < best_distance:
			best_distance = d
			best = piece
	return best


func _suck(delta: float) -> void:
	for piece in get_tree().get_nodes_in_group("scrap"):
		if bag >= capacity or piece.height > 6.0 or piece.in_mint:
			continue
		var offset: Vector2 = global_position - piece.global_position
		var d := offset.length()
		if d < radius * 0.6:
			piece._collected = true
			piece.queue_free()
			bag += 1
		elif d < suck_radius:
			piece.velocity = piece.velocity.lerp(offset.normalized() * 400.0, 1.0 - exp(-10.0 * delta))
			piece.queue_redraw()


func _empty() -> void:
	get_tree().call_group("main", "on_vacuum_emptied", bag)
	bag = 0
	_state = State.SEEK


func _draw() -> void:
	Art.shadow(self, radius * 2.6)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_arc(Vector2.ZERO, suck_radius, 0.0, TAU, 32, Color(0.99, 0.94, 0.84, 0.2), Art.TEXEL)
	draw_set_transform(Vector2.ZERO)
	Art.draw(self, "vacuum", Vector2(0, 14), _heading.x < 0.0)
	# How full its bag is.
	if bag > 0:
		var w := roundf(40.0 * bag / capacity / Art.TEXEL) * Art.TEXEL
		draw_rect(Rect2(-22.5, -72.5, 45, 7.5), Art.OUTLINE)
		draw_rect(Rect2(-20, -70, w, 2.5), Color8(255, 220, 120) if _state == State.SEEK else Color8(240, 110, 40))
