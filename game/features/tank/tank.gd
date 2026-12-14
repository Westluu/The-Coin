class_name Tank
extends Node3D
## Bubbles' tank (architecture 7.14): the one thing to protect. It owns RunState.tank's
## hearts, in half hearts. Bots hit it; at 0 it sends `broken` up to Run, which decides what
## that means (game over in Playing, the boss winning in a fight). Its look is glass with
## water, gravel and weed on a striped stand (a Blender model), with Bubbles swimming laps inside.
## Run forwards its signals to Events.

signal was_hit(hearts: int, most: int)
signal repaired(hearts: int, most: int)
signal broken

const BubblesScript := preload("res://features/tank/bubbles.gd")
## Built in Blender by art_src/tank/build_tank.py: "Stand", and "Bowl" (at the glass's centre)
## holding the gravel, weed, water, surface and glass.
const MODEL := preload("res://art/models/tank/tank.glb")
const WATER := preload("res://art/shaders/water.gdshader")

@export var radius := 0.8

var _glass_root: Node3D  # the glass ball and everything in it
var _bubbles: Node3D
var _centre := Vector3.ZERO
var _swim := 0.0
var _state: RunState.TankState
var _stats: Stats
var _shake := 0.0
var _panic := 0.0
var _cracks: Node3D


func setup(state: RunState.TankState, stats: Stats) -> void:
	_state = state
	_stats = stats
	if _state.hearts <= 0:
		_state.hearts = most()  # a new run starts full
	_state.hearts = mini(_state.hearts, most())  # a save can't hold more than the tank does


## The most half hearts: TANK_HEARTS × 2.
func most() -> int:
	return int(_stats.value(Stat.Id.TANK_HEARTS)) * 2


func hearts() -> int:
	return _state.hearts


func is_broken() -> bool:
	return _state.hearts <= 0


## Takes `half_hearts`. Returns true if this hit broke the tank. A broken tank takes no more.
func hit(half_hearts: int, _from: Node3D = null) -> bool:
	if is_broken():
		return false
	_state.hearts = maxi(_state.hearts - half_hearts, 0)
	was_hit.emit(_state.hearts, most())
	if is_broken():
		broken.emit()
		return true
	return false


## Back to full, for nothing: after game over.
func repair_free() -> void:
	_state.hearts = most()
	repaired.emit(_state.hearts, most())


## Where bots aim: the middle of the glass.
func target_point() -> Vector3:
	return global_position + Vector3(0, 0.35 + radius, 0)


func _ready() -> void:
	var r := radius
	_centre = Vector3(0, 0.35 + r, 0)
	var model: Node3D = MODEL.instantiate()
	add_child(model)
	_glass_root = model.find_child("Bowl") as Node3D
	_dress_bowl(r)
	Models.spawn("survival-kit/rock-a", _glass_root, Vector3(-0.32, -0.6, -0.15), 0, 0.5)
	Models.spawn("survival-kit/rock-c", _glass_root, Vector3(0.34, -0.6, -0.2), 40, 0.45)
	_bubbles = BubblesScript.new()
	_glass_root.add_child(_bubbles)
	_cracks = Node3D.new()
	_glass_root.add_child(_cracks)
	was_hit.connect(func(_h: int, _m: int) -> void: _on_hit_look())
	repaired.connect(func(_h: int, _m: int) -> void:
		for c in _cracks.get_children():
			c.queue_free())


## The model's water, surface and glass get the materials a .glb can't carry: the water
## shader, and see-through glass drawn after the water so both show.
func _dress_bowl(r: float) -> void:
	var water := _glass_root.find_child("Water") as MeshInstance3D
	var wm := ShaderMaterial.new()
	wm.shader = WATER
	wm.set_shader_parameter("level", r * 0.5)
	wm.render_priority = 1
	water.material_override = wm
	var surface := _glass_root.find_child("Surface") as MeshInstance3D
	var sm := StandardMaterial3D.new()
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(0.7, 0.95, 1.0, 0.18)
	sm.roughness = 0.05
	sm.render_priority = 1
	surface.material_override = sm
	var glass := _glass_root.find_child("Glass") as MeshInstance3D
	var gm := StandardMaterial3D.new()
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_color = Color(0.85, 0.96, 1.0, 0.16)
	gm.roughness = 0.04
	gm.metallic_specular = 0.9
	gm.rim_enabled = true
	gm.rim = 0.6
	gm.rim_tint = 0.2
	gm.render_priority = 2
	glass.material_override = gm
	for mesh: MeshInstance3D in [water, surface, glass]:
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Presentation only: Bubbles swims laps, faster in a panic; the glass shakes on a hit; a
## broken tank leaves Bubbles flopped on the gravel until the repair.
func _process(delta: float) -> void:
	_panic = maxf(_panic - delta / 2.5, 0.0)
	_bubbles.panic = _panic
	_shake = maxf(_shake - delta * 4.0, 0.0)
	var t := Time.get_ticks_msec()
	_glass_root.position = _centre + Vector3(sin(t * 0.07), 0, cos(t * 0.09)) * _shake * 0.06
	if _state != null and is_broken():
		# Flopped on its side on the gravel, wriggling.
		_bubbles.position = Vector3(0, -radius * 0.55, 0.1)
		_bubbles.rotation = Vector3(0, -PI * 0.5, PI * 0.5 + sin(t * 0.02) * 0.25)
		return
	_swim += delta * (1.2 + _panic * 3.0)
	var lap := radius * 0.33
	_bubbles.position = Vector3(cos(_swim) * lap, sin(_swim * 2.3) * 0.05 + 0.02, sin(_swim) * lap * 0.75)
	_bubbles.rotation = Vector3(0, -_swim - PI * 0.5 + sin(_swim * 9.0) * 0.08 * (1.0 + _panic), 0)


func _on_hit_look() -> void:
	if Debug.on(&"shake"):
		_shake = 1.0
	_panic = 1.0
	if Debug.on(&"flash"):
		_add_crack()


## A jagged white line on the glass, on the side facing the camera: an effect, not a model.
func _add_crack() -> void:
	var crack := Node3D.new()
	var dir := Vector3(randf_range(-0.8, 0.8), randf_range(-0.3, 0.6), 1.0).normalized()
	crack.position = dir * (radius + 0.005)
	_cracks.add_child(crack)
	crack.look_at(crack.global_position + dir, Vector3.UP)
	var at := Vector2.ZERO
	var angle := randf() * TAU
	for i in 4:
		var length := randf_range(0.08, 0.16)
		var seg := Shapes.part(crack, Shapes.box(length, 0.012, 0.004), Color.WHITE, Vector3.ZERO, 0.4)
		var step := Vector2.from_angle(angle) * length
		seg.position = Vector3(at.x + step.x * 0.5, at.y + step.y * 0.5, 0)
		seg.rotation.z = angle
		at += step
		angle += randf_range(-0.9, 0.9)

