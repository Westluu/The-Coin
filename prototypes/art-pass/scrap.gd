extends Node2D
## One piece of scrap. Flies up out of broken junk, falls, bounces and
## slides to a stop on the floor. Uses a fake "height" so it can arc up
## toward the camera in a top-down 2D view.

@export var gravity := 1800.0
@export var bounce := 0.35        ## How much upward speed is kept on each bounce.
@export var floor_friction := 3.5 ## How quickly it stops sliding once on the floor.

const Layout := preload("res://layout.gd")
const Art := preload("res://art.gd")

## Which room it's in: false = junkyard, true = mint room. Scrap that slides
## through the doorway is handed to main, which moves it into the mint room
## (or straight into the hopper, depending on the loading mode).
var in_mint := false

var velocity := Vector2.ZERO  # Across the floor.
var height := 0.0             # Above the floor.
var vertical_speed := 0.0
var spin := 0.0
var color := Color(0.6, 0.62, 0.66)
var piece_size := 8.0
var _picture := "scrap_0"
var _collected := false


func _ready() -> void:
	add_to_group("scrap")
	# Small pieces are shards, big ones are chunks of the thing that broke.
	if piece_size > 14.0:
		_picture = "chunk_%d" % (randi() % 4)
	else:
		_picture = "scrap_%d" % clampi(int((piece_size - 6.0) / 6.0 * 8.0 + randf_range(-1.0, 1.0)), 0, 7)


func _process(delta: float) -> void:
	if _collected:
		return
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
	var room := Layout.MINT if in_mint else Layout.JUNKYARD
	var in_door := absf(position.y) < Layout.DOOR_HALF
	if not in_mint and in_door and position.x > room.end.x + Layout.FENCE * 0.5:
		get_tree().call_group("main", "on_scrap_through_door", self)
		if _collected:
			return
		room = Layout.MINT
	if position.x < room.position.x or position.x > room.end.x:
		if not (not in_mint and in_door):
			velocity.x = -velocity.x * 0.5
	if position.y < room.position.y or position.y > room.end.y:
		velocity.y = -velocity.y * 0.5
	var limit := room
	if not in_mint and in_door:
		limit.end.x += Layout.FENCE  # Let it through the doorway.
	position = position.clamp(limit.position, limit.end)
	if velocity.length() > 1.0 or height > 0.0:
		queue_redraw()


func _draw() -> void:
	# Shadow stays on the floor, the shard is drawn "height" pixels above it.
	if height > 4.0:
		draw_set_transform(Vector2.ZERO, -rotation, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, piece_size * 0.8, Color(Art.SHADOW, 0.25))
	var t := Art.tex(_picture)
	draw_set_transform(Vector2(0, -height).rotated(-rotation), 0.0, Vector2(Art.TEXEL, Art.TEXEL))
	draw_texture(t, -(t.get_size() * 0.5).floor(), color)
