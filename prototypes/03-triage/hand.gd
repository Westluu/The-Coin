extends Node2D
## The player's giant hand. Follows the mouse and floats above the floor,
## with a shadow on the ground marking the exact spot it will hit.
## Left button: click to slam it down; hold and swipe fast to smash everything
## in its path. Right button (or B to keep it equipped): the hand holds a
## broom, which never smashes and pushes scrap along in front of it.

signal smashed(point: Vector2, hit_radius: float)
signal swiped(from: Vector2, to: Vector2, hit_radius: float)
signal released(point: Vector2)

## 0 = sticks to the mouse exactly. Higher = lags behind a little, feels heavier.
@export_range(0.0, 30.0) var follow_lag := 0.0
## How far above its shadow the hand floats, in pixels.
@export var hover_height := 40.0
@export var hand_radius := 34.0
## How far from the shadow's centre a hit still counts.
@export var hit_radius := 30.0
## How long the slam down-and-back takes, in seconds.
@export var slam_time := 0.12
## While the button is held, moving faster than this (pixels per second) counts as a smashing swipe.
@export var swipe_speed := 1300.0
@export var hand_color := Color(1.0, 0.82, 0.62)
@export var outline_color := Color(0.35, 0.22, 0.15)
@export var shadow_color := Color(0, 0, 0, 0.3)

## In the mint room the hand holds a net instead of smashing.
var net_mode := false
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
			if broom_equipped and not net_mode:
				return  # The broom never smashes.
			if not net_mode:
				_slam_left = slam_time
			smashed.emit(global_position, hit_radius)
		else:
			released.emit(global_position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		_right_held = event.pressed


## The room the hand is allowed in (the one on screen). Empty = anywhere.
static var bounds := Rect2()


func _process(delta: float) -> void:
	var target := get_global_mouse_position()
	if bounds.has_area():
		target = target.clamp(bounds.position, bounds.end)
	if follow_lag <= 0.0:
		global_position = target
	else:
		# Frame-rate independent smoothing.
		global_position = global_position.lerp(target, 1.0 - exp(-delta * (30.0 / follow_lag) * 2.0))

	var ticks := Time.get_ticks_usec()
	var real_delta := (ticks - _last_ticks) / 1_000_000.0
	if real_delta > 0.0:
		velocity = (global_position - _last_position) / real_delta
		if held and not broom_equipped and velocity.length() >= swipe_speed:
			swiped.emit(_last_position, global_position, hit_radius)
	_last_position = global_position
	_last_ticks = ticks

	broom = not net_mode and (_right_held or (broom_equipped and held))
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
	return not net_mode and (_right_held or broom_equipped)


func _draw() -> void:
	if net_mode:
		_draw_net()
		return
	if has_broom():
		_draw_broom()
		return
	# Shadow on the floor: this is where the hand is "really" pointing.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, hand_radius, shadow_color)
	draw_set_transform(Vector2.ZERO)

	# Held down, the hand hugs the floor. During a slam it drops onto its
	# shadow, then lifts back up.
	var lift := 0.35 if held else 1.0
	if _slam_left > 0.0:
		lift = minf(lift, absf(1.0 - 2.0 * (_slam_left / slam_time)))

	# Placeholder hand: a palm and four fingers, floating above the shadow.
	# Swiping fast leans the hand into the swing.
	var palm := Vector2(0, -hover_height * lift)
	var lean := clampf(velocity.x / 4000.0, -0.5, 0.5) if held else 0.0
	draw_set_transform(palm, lean, Vector2.ONE)
	for i in 4:
		var finger := Vector2(-21 + i * 14, -hand_radius * 0.9)
		draw_circle(finger, 10.0, outline_color)
		draw_circle(finger, 8.0, hand_color)
	draw_circle(Vector2.ZERO, hand_radius, outline_color)
	draw_circle(Vector2.ZERO, hand_radius - 3.0, hand_color)


func _draw_net() -> void:
	# A scoop net: a hoop on the floor with mesh, and the scrap caught in it.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, net_radius, Color(0, 0, 0, 0.15))
	var lift := 0.0 if held else -30.0
	draw_set_transform(Vector2(0, lift), 0.0, Vector2(1.0, 0.5))
	for i in range(-3, 4):
		var x := i * net_radius / 4.0
		var y := sqrt(maxf(net_radius * net_radius - x * x, 0.0))
		draw_line(Vector2(x, -y), Vector2(x, y), Color(1, 1, 1, 0.25), 2.0)
		draw_line(Vector2(-y, x), Vector2(y, x), Color(1, 1, 1, 0.25), 2.0)
	draw_arc(Vector2.ZERO, net_radius, 0.0, TAU, 40, Color(0.85, 0.6, 0.3), 6.0)
	var fill := float(net_count) / net_capacity
	if net_count > 0:
		draw_circle(Vector2.ZERO, net_radius * 0.75 * sqrt(fill), Color(0.6, 0.63, 0.68))
	draw_set_transform(Vector2.ZERO)
	# Handle back toward the player.
	draw_line(Vector2(0, lift + net_radius * 0.5), Vector2(30, lift + net_radius * 0.5 + 70), Color(0.55, 0.35, 0.2), 8.0)
	if net_count > 0:
		draw_string(ThemeDB.fallback_font, Vector2(-40, lift - net_radius * 0.5 - 10), "%d/%d" % [net_count, net_capacity],
			HORIZONTAL_ALIGNMENT_CENTER, 80, 24, Color.WHITE)


func _draw_broom() -> void:
	# A wide push broom. The head lies on the floor across the direction of
	# travel; the bristles stick out the front and bend back as it moves.
	var lift := Vector2(0, 0.0 if broom else -26.0)
	var side := broom_dir.orthogonal() * broom_width * 0.5
	var squash := Vector2.ONE
	var a := -side
	var b := side
	if not broom:
		draw_line(a, b, Color(0, 0, 0, 0.25), 18.0)
	var front := broom_dir * 32.0 * squash
	var bend := _bristle_bend * squash if broom else Vector2.ZERO
	for i in 17:
		var t := i / 16.0
		var root := a.lerp(b, t) + lift
		draw_line(root, root + front + bend, Color(0.93, 0.78, 0.4), 5.0)
	draw_line(a + lift, b + lift, Color(0.35, 0.22, 0.15), 16.0)
	draw_line(a + lift, b + lift, Color(0.62, 0.4, 0.24), 11.0)
	# The handle leans back toward the player, with the hand on its end.
	var grip := lift + Vector2(26, -78) - broom_dir * 18.0 * squash
	draw_line(lift, grip, Color(0.35, 0.22, 0.15), 11.0)
	draw_line(lift, grip, Color(0.72, 0.5, 0.3), 7.0)
	draw_circle(grip, 20.0, outline_color)
	draw_circle(grip, 17.0, hand_color)
