class_name Debris
extends RigidBody3D
## A piece of a smashed bot (a Kenney car-kit bolt, nut or plate, or a bit of
## the bot's body) that flies off, tumbles, and fades after a few seconds.

const PIECES := ["car-kit/debris-bolt", "car-kit/debris-nut", "car-kit/debris-plate-small-a", "car-kit/debris-plate-small-b"]

var _life := 3.5
var _look: Node3D   # the visible part; physics bodies must not be scaled


static func burst(parent: Node, at: Vector3, color: Color, count := 7) -> void:
	for i in count:
		var d = load("res://debris.gd").new()
		parent.add_child(d)
		d.global_position = at + Vector3(randf_range(-0.2, 0.2), randf_range(0.2, 0.5), randf_range(-0.2, 0.2))
		if i < 3:
			# Chunks of the bot's own body.
			var s := randf_range(0.14, 0.24)
			d._look = Kit.part(d, Kit.box(s, s * 0.8, s), color)
			d._shape(Vector3(s, s * 0.8, s))
		else:
			var piece := Kit.spawn(PIECES.pick_random(), d, Vector3.ZERO, 0, 0.8)
			piece.position = Vector3(0, -0.05, 0)
			d._look = piece
			d._shape(Vector3(0.2, 0.12, 0.2))
		var dir := Vector3(randf_range(-1, 1), randf_range(1.2, 2.0), randf_range(-1, 1))
		d.linear_velocity = dir.normalized() * randf_range(4.0, 7.0)
		d.angular_velocity = Vector3(randf_range(-12, 12), randf_range(-12, 12), randf_range(-12, 12))


func _shape(size: Vector3) -> void:
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	c.shape = b
	add_child(c)
	collision_layer = 2
	collision_mask = 1
	mass = 0.3


func _process(delta: float) -> void:
	_life -= delta
	if _life < 0.6:
		_look.scale = Vector3.ONE * maxf(_life / 0.6, 0.01) * (0.8 if _look is not MeshInstance3D else 1.0)
	if _life <= 0.0:
		queue_free()
