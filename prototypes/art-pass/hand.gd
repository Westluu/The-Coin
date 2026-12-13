extends Node2D
## The player's giant hand, holding a mallet. Follows the mouse and floats
## above the floor, with a shadow on the ground marking the exact spot it will hit.
## Left button: click to slam it down; hold and swipe fast to smash everything
## in its path. Right button (or B to keep it equipped): the hand holds a
## broom, which never smashes and pushes scrap along in front of it.

signal smashed(point: Vector2, hit_radius: float)
signal swiped(from: Vector2, to: Vector2, hit_radius: float)
signal released(point: Vector2)

const Art := preload("res://art.gd")

## 0 = sticks to the mouse exactly. Higher = lags behind a little, feels heavier.
@export_range(0.0, 30.0) var follow_lag := 0.0
## How far above its shadow the hand floats, in pixels.
@export var hover_height := 40.0
@export var hand_radius := 34.0
## How far from the shadow's centre a hit still counts.
@export var hit_radius := 30.0
## How big the mallet is drawn. Grows with the BIG MALLET upgrade.
var mallet_zoom := 1.0
## True during the boss fight: the hand only points (it leads Bubbles).
var pointer_only := false
## How long the slam down-and-back takes, in seconds.
@export var slam_time := 0.12
## While the button is held, moving faster than this (pixels per second) counts as a smashing swipe.
@export var swipe_speed := 1300.0

## In the mint room the hand holds a net instead of smashing.
var net_mode := false
## True while the hand is carrying Bubbles' tank: it puts the mallet away.
var carrying := false
## Scrap currently in the net.
var net_count := 0
@export var net_radius := 70.0
@export var net_capacity := 25

## How wide the broom head is, in pixels.
@export var broom_width := 200.0
## True while the broom is out and pressed to the floor (sweeping).
var broom := false
## B toggles this: the broom stays in the hand and the left button sweeps.
var broom_equipped := false
## The way the broom is facing (the way it was last pushed).
var broom_dir := Vector2.RIGHT
var _right_held := false
var _bristle_bend := Vector2.ZERO

## True while the left button is held down.
var held := false
## How fast the hand is moving, in pixels per second. Measured in real time,
## so it stays correct during hit-stop.
var velocity := Vector2.ZERO
var _slam_left := 0.0
var _last_position := Vector2.ZERO
var _last_ticks := 0


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	global_position = get_global_mouse_position()
	_last_position = global_position
	_last_ticks = Time.get_ticks_usec()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		held = event.pressed
		if event.pressed:
			if broom_equipped and not net_mode and not pointer_only:
				return  # The broom never smashes.
			if not net_mode and not pointer_only:
				_slam_left = slam_time
			smashed.emit(global_position, hit_radius)
		else:
			released.emit(global_position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		_right_held = event.pressed


## The room the hand is allowed in (the one on screen). Empty = anywhere.
static var bounds := Rect2()
## Set to put the hand somewhere without the mouse (for scripted screenshots).
static var pretend_mouse := Vector2.INF


func _process(delta: float) -> void:
	var target := get_global_mouse_position() if pretend_mouse == Vector2.INF else pretend_mouse
	if bounds.has_area():
		target = target.clamp(bounds.position, bounds.end)
	if follow_lag <= 0.0:
		global_position = target
	else:
		# Frame-rate independent smoothing.
		global_position = global_position.lerp(target, 1.0 - exp(-delta * (30.0 / follow_lag) * 2.0))

	var ticks := Time.get_ticks_usec()
	var real_delta := (ticks - _last_ticks) / 1_000_000.0
	if pretend_mouse != Vector2.INF:
		real_delta = delta   # Scripted runs aren't played in real time.
	if real_delta > 0.0:
		velocity = (global_position - _last_position) / real_delta
		if held and not broom_equipped and velocity.length() >= swipe_speed:
			swiped.emit(_last_position, global_position, hit_radius)
	_last_position = global_position
	_last_ticks = ticks

	broom = not net_mode and not pointer_only and (_right_held or (broom_equipped and held))
	if velocity.length() > 80.0:
		# The head turns to face the way it is pushed.
		var turn := 1.0 - exp(-18.0 * delta)
		broom_dir = broom_dir.slerp(velocity.normalized(), turn).normalized()
	_bristle_bend = _bristle_bend.lerp(-velocity * 0.02, 1.0 - exp(-14.0 * delta)).limit_length(22.0)

	_slam_left = maxf(_slam_left - delta, 0.0)
	queue_redraw()


func is_swiping() -> bool:
	return held and not broom_equipped and velocity.length() >= swipe_speed


## True when the broom is in the hand, sweeping or not.
func has_broom() -> bool:
	return not net_mode and not pointer_only and (_right_held or broom_equipped)


func _draw() -> void:
	if net_mode:
		_draw_net()
		return
	if has_broom():
		_draw_broom()
		return
	# Shadow on the floor: this is where the hand is "really" pointing.
	Art.shadow(self, hand_radius * 2.4)

	if carrying:
		Art.draw_centered(self, "hand_open", Vector2(-14, -50))
		return
	# The mallet is held up while the hand hovers, and comes down flat on its
	# shadow for a slam or while the button is held.
	if held or _slam_left > 0.0:
		Art.draw(self, "mallet_down", Vector2(0, 16), false, Vector2.ONE * mallet_zoom)
	else:
		Art.draw_centered(self, "mallet_up", Vector2(8, -52.0 * mallet_zoom - hover_height), 0.0, Color.WHITE, false, mallet_zoom)


func _draw_net() -> void:
	# A scoop net: a hoop on the floor with mesh, and the scrap caught in it.
	var rim := Color8(196, 104, 44)
	var mesh := Color(0.99, 0.94, 0.84, 0.35)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, net_radius, Color(Art.SHADOW, 0.18))
	var lift := 0.0 if held else -30.0
	draw_set_transform(Vector2(0, lift), 0.0, Vector2(1.0, 0.5))
	for i in range(-3, 4):
		var x := i * net_radius / 4.0
		var y := sqrt(maxf(net_radius * net_radius - x * x, 0.0))
		draw_line(Vector2(x, -y), Vector2(x, y), mesh, Art.TEXEL)
		draw_line(Vector2(-y, x), Vector2(y, x), mesh, Art.TEXEL)
	draw_arc(Vector2.ZERO, net_radius, 0.0, TAU, 40, Art.OUTLINE, 12.5)
	draw_arc(Vector2.ZERO, net_radius, 0.0, TAU, 40, rim, 7.5)
	draw_set_transform(Vector2.ZERO)
	# The scrap caught in it.
	var fill := float(net_count) / net_capacity
	for i in ceili(fill * 14.0):
		var at := Vector2(lift * 0.0 + sin(i * 2.4) * net_radius * 0.55 * sqrt((i + 1) / 14.0), lift + cos(i * 2.4) * net_radius * 0.27 * sqrt((i + 1) / 14.0))
		Art.draw_centered(self, "chunk_%d" % (i % 4), at, i * 1.3, Color(0.9, 0.87, 0.84))
	# Handle back toward the player, with the glove on its end.
	var from := Vector2(0, lift + net_radius * 0.5)
	var grip := from + Vector2(38, 78)
	draw_line(from, grip, Art.OUTLINE, 12.5)
	draw_line(from, grip, rim, 7.5)
	Art.draw_centered(self, "hand_fist", grip + Vector2(6, 4))
	if net_count > 0:
		Art.text(self, Vector2(0, lift - net_radius * 0.5 - 14), "%d/%d" % [net_count, net_capacity])


func _draw_broom() -> void:
	# A wide push broom. The head lies on the floor across the direction of
	# travel; the bristles stick out the front and bend back as it moves.
	var lift := Vector2(0, 0.0 if broom else -26.0)
	var side := broom_dir.orthogonal() * broom_width * 0.5
	var a := -side + lift
	var b := side + lift
	if not broom:
		draw_line(-side, side, Color(Art.SHADOW, 0.25), 22.5)
	var front := broom_dir * 36.0 + (_bristle_bend.limit_length(12.0) if broom else Vector2.ZERO)
	# The bristles: one band of straw with a dark edge, and darker strands.
	var band := PackedVector2Array([a, b, b + front, a + front])
	draw_colored_polygon(band, Color8(244, 206, 120))
	for i in 10:
		var root := a.lerp(b, (i + 0.5) / 10.0)
		draw_line(root, root + front, Color8(226, 170, 80), Art.TEXEL)
	draw_polyline(band + PackedVector2Array([a]), Art.OUTLINE, Art.TEXEL)
	# The wooden head.
	draw_line(a - broom_dir * 5.0, b - broom_dir * 5.0, Art.OUTLINE, 20.0)
	draw_line(a - broom_dir * 5.0, b - broom_dir * 5.0, Color8(196, 104, 44), 15.0)
	draw_line(a - broom_dir * 8.75, b - broom_dir * 8.75, Color8(226, 140, 66), 5.0)
	# The handle leans back toward the player, with the glove on its end.
	var grip := lift + Vector2(30, -88) - broom_dir * 18.0
	var foot := lift - broom_dir * 5.0
	draw_line(foot, grip, Art.OUTLINE, 12.5)
	draw_line(foot, grip, Color8(226, 140, 66), 7.5)
	Art.draw_centered(self, "hand_fist", grip + Vector2(4, -6))
