extends Node2D
## Placeholder junkyard floor: a flat grey yard with a grid, so you can
## see the hand move across it. Drawn in code, nothing here is kept.

@export var size := Vector2(1600, 900)
@export var grid_step := 80.0
@export var floor_color := Color(0.42, 0.40, 0.37)
@export var grid_color := Color(0.36, 0.34, 0.31)
@export var fence_color := Color(0.25, 0.23, 0.21)
@export var fence_width := 24.0
## Half the height of the doorway into the mint room, in the right fence.
@export var door_half_height := 110.0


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
	# Right fence, with a doorway into the mint room in the middle.
	var fx := rect.end.x - fence_width
	draw_rect(Rect2(Vector2(fx, rect.position.y), Vector2(fence_width, size.y / 2.0 - door_half_height)), fence_color)
	draw_rect(Rect2(Vector2(fx, door_half_height), Vector2(fence_width, size.y / 2.0 - door_half_height)), fence_color)
	draw_rect(Rect2(Vector2(fx, -door_half_height), Vector2(fence_width + 60.0, door_half_height * 2.0)), Color(0.12, 0.1, 0.09))
	# Arrows on the floor pointing into the doorway.
	for i in 3:
		var tip := Vector2(fx - 30.0 - i * 70.0, 0)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-34, -30), tip + Vector2(-34, 30)]), Color(0.9, 0.75, 0.3, 0.35))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(fx - 220.0, -door_half_height - 16.0), "MINT ROOM →", HORIZONTAL_ALIGNMENT_RIGHT, 200, 26, Color(0.95, 0.8, 0.35, 0.8))
	draw_rect(Rect2(Vector2(rect.position.x, rect.end.y - fence_width), Vector2(size.x, fence_width)), fence_color)
