extends Node2D
## Placeholder floors: the junkyard on the left, the mint room on the right,
## a fence between them with a doorway. Drawn in code, nothing here is kept.

const Layout := preload("res://layout.gd")

@export var grid_step := 80.0
@export var yard_color := Color(0.42, 0.40, 0.37)
@export var yard_grid := Color(0.36, 0.34, 0.31)
@export var mint_color := Color(0.33, 0.36, 0.40)
@export var mint_grid := Color(0.29, 0.31, 0.35)
@export var fence_color := Color(0.25, 0.23, 0.21)

## Q5 comparison: when true, a chute runs from the doorway straight into the
## hopper. Main sets it when D is pressed.
var show_chute := false


func _draw() -> void:
	_draw_room(Layout.JUNKYARD, yard_color, yard_grid)
	_draw_room(Layout.MINT, mint_color, mint_grid)

	var f := Layout.FENCE
	var outer := Rect2(Layout.JUNKYARD.position - Vector2(f, f * 2.0), Vector2.ZERO).expand(Layout.MINT.end + Vector2(f, f))
	# Back fence is thicker, a cheap hint that we look down at an angle.
	draw_rect(Rect2(outer.position, Vector2(outer.size.x, f * 2.0)), fence_color)
	draw_rect(Rect2(Vector2(outer.position.x, outer.end.y - f), Vector2(outer.size.x, f)), fence_color)
	draw_rect(Rect2(outer.position, Vector2(f, outer.size.y)), fence_color)
	draw_rect(Rect2(Vector2(outer.end.x - f, outer.position.y), Vector2(f, outer.size.y)), fence_color)

	# Dividing fence with the doorway in the middle.
	var x := Layout.JUNKYARD.end.x
	var door := Layout.DOOR_HALF
	draw_rect(Rect2(Vector2(x, outer.position.y), Vector2(f, -door - outer.position.y)), fence_color)
	draw_rect(Rect2(Vector2(x, door), Vector2(f, outer.end.y - door)), fence_color)
	draw_rect(Rect2(Vector2(x, -door), Vector2(f, door * 2.0)), mint_color.darkened(0.2))

	# Arrows on the junkyard floor pointing into the doorway.
	for i in 3:
		var tip := Vector2(x - 30.0 - i * 70.0, 0)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-34, -30), tip + Vector2(-34, 30)]), Color(0.9, 0.75, 0.3, 0.35))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(Layout.MINT.position.x + 20, Layout.MINT.position.y + 40), "MINT ROOM", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(0.95, 0.8, 0.35, 0.7))
	draw_string(font, Vector2(Layout.JUNKYARD.position.x + 20, Layout.JUNKYARD.position.y + 40), "JUNKYARD", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(0.95, 0.8, 0.35, 0.5))

	if show_chute:
		var from := Vector2(Layout.MINT.position.x - 10, 0)
		var to: Vector2 = Layout.MACHINE + Vector2(-70, -200)
		draw_line(from, to, Color(0.2, 0.2, 0.22), 70.0)
		draw_line(from, to, Color(0.45, 0.45, 0.5), 54.0)
		var step := (to - from).normalized()
		for i in int(from.distance_to(to) / 40.0):
			var p := from + step * (20.0 + i * 40.0)
			draw_line(p - step.orthogonal() * 24.0, p + step.orthogonal() * 24.0, Color(0.3, 0.3, 0.34), 4.0)

	# Where coins pile up.
	draw_set_transform(Layout.COIN_PILE, 0.0, Vector2(1.0, 0.5))
	draw_circle(Layout.COIN_PILE * 0.0, 110.0, Color(0, 0, 0, 0.12))
	draw_set_transform(Vector2.ZERO)


func _draw_room(rect: Rect2, color: Color, grid: Color) -> void:
	draw_rect(rect, color)
	var x := rect.position.x + grid_step
	while x < rect.end.x:
		draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), grid, 2.0)
		x += grid_step
	var y := rect.position.y + grid_step
	while y < rect.end.y:
		draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), grid, 2.0)
		y += grid_step
