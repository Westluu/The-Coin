extends Node2D
## The player's giant hand. Follows the mouse and floats above the floor,
## with a shadow on the ground marking the exact spot it will hit.

## 0 = sticks to the mouse exactly. Higher = lags behind a little, feels heavier.
@export_range(0.0, 30.0) var follow_lag := 0.0
## How far above its shadow the hand floats, in pixels.
@export var hover_height := 40.0
@export var hand_radius := 34.0
@export var hand_color := Color(1.0, 0.82, 0.62)
@export var outline_color := Color(0.35, 0.22, 0.15)
@export var shadow_color := Color(0, 0, 0, 0.3)


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	global_position = get_global_mouse_position()


func _process(delta: float) -> void:
	var target := get_global_mouse_position()
	if follow_lag <= 0.0:
		global_position = target
	else:
		# Frame-rate independent smoothing.
		global_position = global_position.lerp(target, 1.0 - exp(-delta * (30.0 / follow_lag) * 2.0))
	queue_redraw()


func _draw() -> void:
	# Shadow on the floor: this is where the hand is "really" pointing.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, hand_radius, shadow_color)
	draw_set_transform(Vector2.ZERO)

	# Placeholder hand: a palm and four fingers, floating above the shadow.
	var palm := Vector2(0, -hover_height)
	for i in 4:
		var finger := palm + Vector2(-21 + i * 14, -hand_radius * 0.9)
		draw_circle(finger, 10.0, outline_color)
		draw_circle(finger, 8.0, hand_color)
	draw_circle(palm, hand_radius, outline_color)
	draw_circle(palm, hand_radius - 3.0, hand_color)
