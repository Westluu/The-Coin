extends Node2D
## The player's giant hand. Follows the mouse and floats above the floor,
## with a shadow on the ground marking the exact spot it will hit.
## Left click slams it down.

signal smashed(point: Vector2, hit_radius: float)

## 0 = sticks to the mouse exactly. Higher = lags behind a little, feels heavier.
@export_range(0.0, 30.0) var follow_lag := 0.0
## How far above its shadow the hand floats, in pixels.
@export var hover_height := 40.0
@export var hand_radius := 34.0
## How far from the shadow's centre a hit still counts.
@export var hit_radius := 30.0
## How long the slam down-and-back takes, in seconds.
@export var slam_time := 0.12
@export var hand_color := Color(1.0, 0.82, 0.62)
@export var outline_color := Color(0.35, 0.22, 0.15)
@export var shadow_color := Color(0, 0, 0, 0.3)

var _slam_left := 0.0


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	global_position = get_global_mouse_position()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_slam_left = slam_time
		smashed.emit(global_position, hit_radius)


func _process(delta: float) -> void:
	var target := get_global_mouse_position()
	if follow_lag <= 0.0:
		global_position = target
	else:
		# Frame-rate independent smoothing.
		global_position = global_position.lerp(target, 1.0 - exp(-delta * (30.0 / follow_lag) * 2.0))
	_slam_left = maxf(_slam_left - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	# Shadow on the floor: this is where the hand is "really" pointing.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, hand_radius, shadow_color)
	draw_set_transform(Vector2.ZERO)

	# During a slam the hand drops onto its shadow, then lifts back up.
	var lift := 1.0
	if _slam_left > 0.0:
		lift = absf(1.0 - 2.0 * (_slam_left / slam_time))

	# Placeholder hand: a palm and four fingers, floating above the shadow.
	var palm := Vector2(0, -hover_height * lift)
	for i in 4:
		var finger := palm + Vector2(-21 + i * 14, -hand_radius * 0.9)
		draw_circle(finger, 10.0, outline_color)
		draw_circle(finger, 8.0, hand_color)
	draw_circle(palm, hand_radius, outline_color)
	draw_circle(palm, hand_radius - 3.0, hand_color)
