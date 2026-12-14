class_name Glove
extends Node3D
## The giant glove: you. It floats over the yard (no arm, so it never hides anything)
## holding a mallet, following the aim point. The model is an asset; this script only
## moves it. The smash action swings the mallet down
## on the white ring; at the bottom of the swing it sends swung(at), and Run asks Smash
## what was hit. Swing timing runs on the fixed tick; the look follows in _process.

signal swung(at: Vector3)

const SWING_DOWN := 0.07   ## Seconds from raised to impact.
const SWING_UP := 0.16
const RAISED := -62.0      ## Mallet angle when raised, in degrees.
const FOLLOW := 22.0       ## How quickly the glove catches up with the aim.
## Built in Blender by art_src/glove/build_glove_mallet.py. Its origin is the grip, in the
## pose of the impact: the head 1.6 along -X, standing 0.4 tall above and below the grip.
const MODEL := preload("res://art/models/glove/glove_mallet.glb")
const GRIP := Vector3(1.6, 0.4, 0.0)  ## Where the grip sits so the head lands on the aim.
const LIFT := 0.55         ## How far the grip rises when the mallet is raised.

var _stats: Stats
var _rig: Node3D       # follows the aim point smoothly
var _swing: Node3D     # turns about the grip to swing the mallet
var _ring: MeshInstance3D
var _reach := 0.0
var _t := 1.0          # time since the swing started; past the end = idle
var _hit_done := true


func setup(stats: Stats) -> void:
	_stats = stats
	stats.changed.connect(func(id: Stat.Id) -> void:
		if id == Stat.Id.MALLET_REACH:
			_set_reach(stats.value(id)))
	_set_reach(stats.value(Stat.Id.MALLET_REACH))


func _ready() -> void:
	_ring = MeshInstance3D.new()
	_ring.material_override = Shapes.mat(Color.WHITE, 0.6)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_rig = Node3D.new()
	add_child(_rig)
	_swing = Node3D.new()
	_swing.position = GRIP
	_rig.add_child(_swing)
	_swing.add_child(MODEL.instantiate())


func _physics_process(delta: float) -> void:
	var active := Controls.mapping == Controls.Mapping.GLOVE
	if active and Input.is_action_just_pressed("smash"):
		_click()
	_t += delta
	if not _hit_done and _t >= SWING_DOWN:
		_hit_done = true
		swung.emit(target())


func _process(delta: float) -> void:
	var active := Controls.mapping == Controls.Mapping.GLOVE
	visible = active
	var aim := Controls.aim()
	_ring.position = aim + Vector3(0, 0.02, 0)
	_rig.position = _rig.position.lerp(aim, 1.0 - exp(-delta * FOLLOW))
	var angle := RAISED
	var lift := LIFT
	if _t < SWING_DOWN:
		var k := _t / SWING_DOWN
		angle = lerpf(RAISED - 18.0, 0.0, k * k)
		lift = lerpf(LIFT, 0.0, k)
	elif _t < SWING_DOWN + SWING_UP:
		var k := (_t - SWING_DOWN) / SWING_UP
		angle = lerpf(0.0, RAISED, ease(k, 0.4))
		lift = lerpf(0.0, LIFT, k)
	else:
		angle = RAISED + sin(Time.get_ticks_msec() * 0.004) * 3.0   # idle bob
	_swing.rotation_degrees.z = angle
	_swing.position.y = GRIP.y + lift
	var pulse := 1.12 if _t < 0.25 else 1.0
	_ring.scale = Vector3(pulse, 0.05, pulse)


## A click goes to the UI under the pointer, then to a signpost, and only then swings.
func _click() -> void:
	if get_viewport().gui_get_hovered_control() != null:
		return
	var ray := Controls.pointer_ray()
	for node in get_tree().get_nodes_in_group(&"signposts"):
		var signpost := node as Signpost
		if signpost.hit_by_ray(ray[0], ray[1]):
			signpost.press()
			return
	swing()


## Starts a swing, unless one is still coming down or just landed.
func swing() -> void:
	if _t < SWING_DOWN + SWING_UP * 0.5:
		return
	_t = 0.0
	_hit_done = false
	Sfx.play("whoosh", 1.2)


## Where the mallet lands: the aim point under the ring, not the lagging glove.
func target() -> Vector3:
	return Controls.aim()


func _set_reach(reach: float) -> void:
	_reach = reach
	_ring.mesh = Shapes.ring(reach - 0.13, reach, 28, 4)
