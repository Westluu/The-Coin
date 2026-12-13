extends Node3D
## A coin that pops out of a smashed bot, bounces, and spins on the ground
## until the hand passes near it. Then it flies up and counts.

signal collected

const GRAVITY := 18.0

var hand: Node3D
var _vel := Vector3.ZERO
var _spin := randf() * TAU
var _taken := 0.0     # > 0 while flying away
var _age := 0.0
var _model: Node3D


func _ready() -> void:
	_model = Kit.spawn("platformer-kit/coin-gold", self, Vector3(0, -0.2, 0), 0, 1.3)
	var angle := randf() * TAU
	_vel = Vector3(cos(angle) * randf_range(1.0, 2.6), randf_range(5.5, 7.5), sin(angle) * randf_range(1.0, 2.6))


func _process(delta: float) -> void:
	_age += delta
	_spin += delta * (4.0 + _taken * 20.0)
	rotation.y = _spin
	if _taken > 0.0:
		_taken += delta
		position += Vector3(0, 9.0, 0) * delta
		scale = Vector3.ONE * maxf(1.0 - _taken * 1.6, 0.01)
		if _taken > 0.6:
			queue_free()
		return
	_vel.y -= GRAVITY * delta
	position += _vel * delta
	if position.y < 0.3:
		position.y = 0.3
		_vel.y = -_vel.y * 0.45
		_vel.x *= 0.6
		_vel.z *= 0.6
		if absf(_vel.y) < 1.0:
			_vel.y = 0.0
	position.x = clampf(position.x, -9.2, 9.2)
	position.z = clampf(position.z, -5.6, 5.8)
	position.y += sin(_age * 3.0) * 0.002
	# Collected when the hand's target passes over it, once it has landed a bit.
	if hand and _age > 0.35:
		var d: Vector3 = hand.target - global_position
		d.y = 0
		if d.length() < 0.9:
			_taken = 0.01
			Sfx.play("collect")
			collected.emit()
