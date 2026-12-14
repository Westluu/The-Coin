class_name CoinPickup
extends Node3D
## One coin flying from the press to the pile: for show only, pooled (architecture 6.2).
## The coins were credited when the press stamped; when the pool is empty none fly.

signal landed(pickup: CoinPickup)

const MODEL := preload("res://art/models/platformer-kit/coin-gold.glb")
const ARC := 1.6  ## how high the flight rises above the straight line

var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _wait := 0.0
var _time := 0.0
var _length := 0.6
var _meshes: Array[MeshInstance3D] = []


func _init() -> void:
	top_level = true  # it flies in world space, whatever it hangs under
	var model: Node3D = MODEL.instantiate()
	model.scale = Vector3.ONE * 0.8
	add_child(model)
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		_meshes.append(mesh as MeshInstance3D)
	visible = false


func _ready() -> void:
	set_process(false)  # Godot turns processing on at ready when _process exists


## Flies from `from` to `to` after `delay` seconds, drawn with `look` (the metal's coin).
func fly(from: Vector3, to: Vector3, delay: float, look: Material) -> void:
	_from = from
	_to = to
	_wait = delay
	_time = 0.0
	_length = 0.5 + randf() * 0.25
	for mesh in _meshes:
		mesh.material_override = look
	position = from
	visible = false
	set_process(true)


func _process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		return
	visible = true
	_time += delta
	var k := minf(_time / _length, 1.0)
	position = _from.lerp(_to, k) + Vector3(0, sin(k * PI) * ARC, 0)
	rotation.y += delta * 14.0
	if k >= 1.0:
		visible = false
		set_process(false)
		landed.emit(self)
