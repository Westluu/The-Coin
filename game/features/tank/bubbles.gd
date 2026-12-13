extends Node3D
## Bubbles, the smug goldfish: a chunky orange fish made of simple shapes, with
## big eyes and a wagging tail. Faces +X. The bowl moves him; he only wags and
## wiggles, harder when `panic` is up.

var panic := 0.0   ## 0..1

var _tail: Node3D


func _ready() -> void:
	var orange := Color(1.0, 0.5, 0.12)
	var fin := Color(1.0, 0.36, 0.1)
	var body := Shapes.part(self, Shapes.ball(0.2, 6, 10), orange)
	body.scale = Vector3(1.25, 1.0, 0.85)
	var belly := Shapes.part(self, Shapes.ball(0.15, 5, 8), Color(1.0, 0.78, 0.45), Vector3(0.03, -0.07, 0))
	belly.scale = Vector3(1.3, 0.8, 0.95)
	var top_fin := Shapes.part(self, Shapes.ball(0.12, 4, 6), fin, Vector3(-0.04, 0.2, 0))
	top_fin.scale = Vector3(1.4, 0.9, 0.25)
	top_fin.rotation_degrees.z = -20
	for side: float in [-1.0, 1.0]:
		var side_fin := Shapes.part(self, Shapes.ball(0.07, 4, 6), fin, Vector3(0.0, -0.09, side * 0.16))
		side_fin.scale = Vector3(1.3, 0.4, 0.9)
		var eye := Shapes.part(self, Shapes.ball(0.085, 6, 10), Color.WHITE, Vector3(0.14, 0.06, side * 0.11))
		Shapes.part(eye, Shapes.ball(0.045, 4, 8), Color(0.08, 0.08, 0.12), Vector3(0.045, 0.005, side * 0.03))
		Shapes.part(eye, Shapes.ball(0.015, 3, 4), Color.WHITE, Vector3(0.075, 0.025, side * 0.035), 0.5)
	Shapes.part(self, Shapes.box(0.02, 0.025, 0.07), Color(0.55, 0.12, 0.1), Vector3(0.25, -0.03, 0))
	_tail = Node3D.new()
	_tail.position = Vector3(-0.22, 0.01, 0)
	add_child(_tail)
	for up: float in [-1.0, 1.0]:
		var lobe := Shapes.part(_tail, Shapes.ball(0.12, 4, 6), fin, Vector3(-0.1, up * 0.07, 0))
		lobe.scale = Vector3(1.2, 0.6, 0.2)
		lobe.rotation_degrees.z = up * 30.0
	scale = Vector3.ONE * 1.1


func _process(_delta: float) -> void:
	_tail.rotation.y = sin(Time.get_ticks_msec() * 0.012 * (1.0 + panic * 1.5)) * 0.5
