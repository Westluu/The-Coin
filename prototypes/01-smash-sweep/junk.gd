extends Node2D
## One piece of junk (a tin can for now). Takes hits, shakes, and bursts
## into scrap when its health runs out.

signal broken(junk: Node2D)

const Scrap := preload("res://scrap.gd")

@export var max_health := 3
@export var radius := 40.0            ## Hit area and drawn size.
@export var color := Color(0.55, 0.6, 0.68)
@export var shake_strength := 8.0     ## How far it jolts when hit.
@export var shake_time := 0.15
@export var scrap_count := 10
@export var scrap_speed := Vector2(150, 450)       ## Min/max sideways speed of scrap.
@export var scrap_launch := Vector2(350, 750)      ## Min/max upward speed of scrap.

var health: int
var _shake_left := 0.0
var _body_offset := Vector2.ZERO


func _ready() -> void:
	health = max_health
	add_to_group("junk")


func is_hit_by(point: Vector2, hit_radius: float) -> bool:
	return global_position.distance_to(point) <= radius + hit_radius


## Returns true if this hit broke it.
func hit() -> bool:
	health -= 1
	if health <= 0:
		_burst()
		return true
	_shake_left = shake_time
	return false


func _process(delta: float) -> void:
	if _shake_left > 0.0:
		_shake_left -= delta
		var strength := shake_strength * (_shake_left / shake_time)
		_body_offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength
	else:
		_body_offset = Vector2.ZERO
	queue_redraw()


func _burst() -> void:
	for i in scrap_count:
		var scrap := Scrap.new()
		scrap.position = global_position + Vector2(randf_range(-0.5, 0.5), randf_range(-0.5, 0.5)) * radius
		scrap.velocity = Vector2.from_angle(randf() * TAU) * randf_range(scrap_speed.x, scrap_speed.y)
		scrap.vertical_speed = randf_range(scrap_launch.x, scrap_launch.y)
		scrap.height = radius * 0.6
		scrap.spin = randf_range(-12, 12)
		scrap.color = color.lightened(randf_range(-0.2, 0.2))
		scrap.piece_size = randf_range(6, 12)
		get_parent().add_child(scrap)
	broken.emit(self)
	queue_free()


func _draw() -> void:
	# Shadow on the floor.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, radius * 1.1, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)

	# Placeholder tin can: a body with an oval lid, seen from an angle.
	var o := _body_offset
	var body_height := radius * 1.2
	draw_rect(Rect2(o + Vector2(-radius, -body_height), Vector2(radius * 2, body_height)), color.darkened(0.15))
	draw_set_transform(o, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, radius, color.darkened(0.15))
	draw_set_transform(o + Vector2(0, -body_height), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, radius, color.lightened(0.15))
	draw_set_transform(Vector2.ZERO)

	# Health pips above the can (placeholder; cracks replace these in step 3).
	for i in max_health:
		var pip := Vector2((i - (max_health - 1) / 2.0) * 16.0, -body_height - radius * 0.45 - 16.0)
		draw_circle(pip, 5.0, Color.WHITE if i < health else Color(1, 1, 1, 0.2))
