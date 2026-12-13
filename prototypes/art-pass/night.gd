extends Node2D
## An optional night look, to compare with daylight: N switches it on and off.
## The whole world is tinted deep violet, and a few lights cut through it: the
## bowl glows, the hand carries a little light, and the mint room has its
## lamps, its stove and the machine's furnace. The lights fall off in steps
## rather than smoothly, so they stay pixel art.

const Layout := preload("res://layout.gd")

@export var dark := Color(0.4, 0.34, 0.58)

var on := false
var _main: Node
var _tint: CanvasModulate
var _lights: Array[PointLight2D] = []
var _bowl: PointLight2D
var _hand: PointLight2D
var _furnace: PointLight2D
var _boss: PointLight2D
var _boss_node: Node2D
var _time := 0.0


func setup(main: Node) -> void:
	_main = main
	_tint = CanvasModulate.new()
	_tint.color = dark
	add_child(_tint)
	_bowl = _light(Vector2.ZERO, 430.0, Color(0.55, 1.0, 0.95), 0.9)
	_hand = _light(Vector2.ZERO, 260.0, Color(1.0, 0.9, 0.7), 0.6)
	_furnace = _light(Layout.MACHINE + Vector2(0, -120), 420.0, Color(1.0, 0.6, 0.25), 0.5)
	# The wall lamps and the stove in the mint room (see LAMPS and SCENERY in
	# tools/make_background.py for where they are).
	for lamp_x in [425, 755, 1292]:
		_light(Vector2(lamp_x, -400), 340.0, Color(1.0, 0.8, 0.45), 0.75)
	_light(Vector2(190, -330), 220.0, Color(1.0, 0.55, 0.2), 0.7)
	_boss = _light(Vector2.ZERO, 560.0, Color(1.0, 0.5, 0.3), 0.85)
	set_on(false)


## A red glow that stays on a node (the boss). Pass null to put it out.
func follow(node: Node2D) -> void:
	_boss_node = node


func set_on(value: bool) -> void:
	on = value
	_tint.visible = on
	for light in _lights:
		light.visible = on


func _light(at: Vector2, radius: float, color: Color, energy: float) -> PointLight2D:
	var light := PointLight2D.new()
	light.texture = _steps()
	light.texture_scale = radius / 64.0
	light.position = at
	light.color = color
	light.energy = energy
	add_child(light)
	_lights.append(light)
	return light


## A round light texture that drops off in five flat steps.
func _steps() -> Texture2D:
	var gradient := Gradient.new()
	gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	gradient.offsets = PackedFloat32Array([0.0, 0.3, 0.5, 0.7, 0.86, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1), Color(0.72, 0.72, 0.72), Color(0.46, 0.46, 0.46), Color(0.24, 0.24, 0.24), Color(0.1, 0.1, 0.1), Color(0, 0, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 128
	texture.height = 128
	return texture


func _process(delta: float) -> void:
	if not on:
		return
	_time += delta
	var tank: Node2D = _main.triage.tank
	_bowl.position = tank.bowl_point()
	_bowl.visible = tank.state == 0
	_hand.position = _main.get_node("Hand").global_position + Vector2(0, -30)
	_hand.visible = _main.get_node("Hand").visible
	_boss.visible = _boss_node != null and _boss_node.visible
	if _boss_node:
		_boss.position = _boss_node.global_position + Vector2(0, -90)
		_boss.energy = 0.75 + (0.5 if _boss_node.open else 0.0) + sin(_time * 7.0) * 0.05
	# The furnace light swells as a batch melts.
	var machine: Node2D = _main.machine
	_furnace.energy = 0.45 + (machine._melt * 0.9 if machine.state == 1 else 0.0) + sin(_time * 9.0) * 0.03
