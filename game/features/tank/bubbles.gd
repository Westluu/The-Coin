extends Node3D
## Bubbles, the smug goldfish: a chunky orange fish with big eyes and a wagging tail, built in
## Blender by art_src/tank/build_bubbles.py. Faces +X. The tank moves him; he only wags,
## harder when `panic` is up.

const MODEL := preload("res://art/models/tank/bubbles.glb")

var panic := 0.0   ## 0..1

var _tail: Node3D


func _ready() -> void:
	var model: Node3D = MODEL.instantiate()
	add_child(model)
	_tail = model.find_child("Tail") as Node3D


func _process(_delta: float) -> void:
	_tail.rotation.y = sin(Time.get_ticks_msec() * 0.012 * (1.0 + panic * 1.5)) * 0.5
