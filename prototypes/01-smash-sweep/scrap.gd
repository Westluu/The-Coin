extends Node2D
## One piece of scrap. Flies up out of broken junk, falls, bounces and
## slides to a stop on the floor. Uses a fake "height" so it can arc up
## toward the camera in a top-down 2D view.

@export var gravity := 1800.0
@export var bounce := 0.35        ## How much upward speed is kept on each bounce.
@export var floor_friction := 6.0 ## How quickly it stops sliding once on the floor.

var velocity := Vector2.ZERO  # Across the floor.
var height := 0.0             # Above the floor.
var vertical_speed := 0.0
var spin := 0.0
var color := Color(0.6, 0.62, 0.66)
var piece_size := 8.0
var _points: PackedVector2Array


func _ready() -> void:
	add_to_group("scrap")
	# A random jagged shard shape.
	for i in 5:
		var angle := TAU * i / 5.0 + randf_range(-0.3, 0.3)
		_points.append(Vector2.from_angle(angle) * piece_size * randf_range(0.6, 1.2))


func _process(delta: float) -> void:
	vertical_speed -= gravity * delta
	height += vertical_speed * delta
	if height <= 0.0:
		height = 0.0
		if vertical_speed < -120.0:
			vertical_speed = -vertical_speed * bounce
			velocity *= 0.7
		else:
			vertical_speed = 0.0
	if height == 0.0 and vertical_speed == 0.0:
		velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-floor_friction * delta))
		spin = lerp(spin, 0.0, 1.0 - exp(-floor_friction * delta))
	position += velocity * delta
	rotation += spin * delta
	if velocity.length() > 1.0 or height > 0.0:
		queue_redraw()


func _draw() -> void:
	# Shadow stays on the floor, the shard is drawn "height" pixels above it.
	draw_set_transform(Vector2.ZERO, -rotation, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, piece_size * 0.8, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2(0, -height).rotated(-rotation), 0.0, Vector2.ONE)
	draw_colored_polygon(_points, color)
