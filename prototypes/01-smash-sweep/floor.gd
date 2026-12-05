extends Node2D
## Placeholder junkyard floor: a flat grey yard with a grid, so you can
## see the hand move across it. Drawn in code, nothing here is kept.

@export var size := Vector2(1600, 900)
@export var grid_step := 80.0
@export var floor_color := Color(0.42, 0.40, 0.37)
@export var grid_color := Color(0.36, 0.34, 0.31)
@export var fence_color := Color(0.25, 0.23, 0.21)
@export var fence_width := 24.0


func _draw() -> void:
	var rect := Rect2(-size / 2.0, size)
	draw_rect(rect, floor_color)

	var x := rect.position.x + grid_step
	while x < rect.end.x:
		draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), grid_color, 2.0)
		x += grid_step
	var y := rect.position.y + grid_step
	while y < rect.end.y:
		draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), grid_color, 2.0)
		y += grid_step

	# Fence around the yard. The back (top) fence is thicker, a cheap hint
	# that we're looking down at an angle.
	draw_rect(Rect2(rect.position, Vector2(size.x, fence_width * 2.0)), fence_color)
	draw_rect(Rect2(rect.position, Vector2(fence_width, size.y)), fence_color)
	draw_rect(Rect2(Vector2(rect.end.x - fence_width, rect.position.y), Vector2(fence_width, size.y)), fence_color)
	draw_rect(Rect2(Vector2(rect.position.x, rect.end.y - fence_width), Vector2(size.x, fence_width)), fence_color)
