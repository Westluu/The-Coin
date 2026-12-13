class_name Glove
extends Node3D
## The giant glove: you. It floats over the yard (no arm, so it never hides anything)
## holding a mallet, following the aim point. The smash action swings the mallet down
## on the white ring; at the bottom of the swing it sends swung(at), and Run asks Smash
## what was hit. Swing timing runs on the fixed tick; the look follows in _process.

signal swung(at: Vector3)

const SWING_DOWN := 0.07   ## Seconds from raised to impact.
const SWING_UP := 0.16
const RAISED := -62.0      ## Mallet angle when raised, in degrees.
const FOLLOW := 22.0       ## How quickly the glove catches up with the aim.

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
	_rig.scale = Vector3.ONE * 1.35
	add_child(_rig)
	_swing = Node3D.new()
	_swing.position = Vector3(1.25, 0.3, 0.15)
	_rig.add_child(_swing)
	_build_mallet()
	_build_glove()


func _physics_process(delta: float) -> void:
	var active := Controls.mapping == Controls.Mapping.GLOVE
	if active and Input.is_action_just_pressed("smash"):
		swing()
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
	var lift := 0.55
	if _t < SWING_DOWN:
		var k := _t / SWING_DOWN
		angle = lerpf(RAISED - 18.0, 0.0, k * k)
		lift = lerpf(0.55, 0.0, k)
	elif _t < SWING_DOWN + SWING_UP:
		var k := (_t - SWING_DOWN) / SWING_UP
		angle = lerpf(0.0, RAISED, ease(k, 0.4))
		lift = lerpf(0.0, 0.55, k)
	else:
		angle = RAISED + sin(Time.get_ticks_msec() * 0.004) * 3.0   # idle bob
	_swing.rotation_degrees.z = angle
	_swing.position.y = 0.3 + lift
	var pulse := 1.12 if _t < 0.25 else 1.0
	_ring.scale = Vector3(pulse, 0.05, pulse)


## Starts a swing, unless one is still coming down or just landed.
func swing() -> void:
	if _t < SWING_DOWN + SWING_UP * 0.5:
		return
	_t = 0.0
	_hit_done = false


## Where the mallet lands: the aim point under the ring, not the lagging glove.
func target() -> Vector3:
	return Controls.aim()


func _set_reach(reach: float) -> void:
	_reach = reach
	_ring.mesh = Shapes.ring(reach - 0.13, reach, 28, 4)


func _build_mallet() -> void:
	# The handle runs from the grip (the swing pivot) to the head over the ring.
	var handle := Shapes.part(_swing, Shapes.tube(0.07, 1.3, 8), Color(0.55, 0.33, 0.2), Vector3(-0.62, 0, 0))
	handle.rotation_degrees.z = 90
	var head := Node3D.new()
	head.position = Vector3(-1.25, 0, -0.15)
	_swing.add_child(head)
	Shapes.part(head, Shapes.tube(0.3, 0.62, 12), Color(0.92, 0.25, 0.22)).rotation_degrees.x = 90
	for z: float in [-0.27, 0.27]:
		Shapes.part(head, Shapes.tube(0.32, 0.1, 12), Color(1.0, 0.78, 0.2), Vector3(0, 0, z)).rotation_degrees.x = 90


func _build_glove() -> void:
	var glove := Node3D.new()
	glove.position = Vector3(0.05, 0.05, 0)
	glove.scale = Vector3.ONE * 1.25
	_swing.add_child(glove)
	var white := Color(0.97, 0.97, 0.95)
	var palm := Shapes.part(glove, Shapes.ball(0.3, 6, 10), white)
	palm.scale = Vector3(1.0, 0.9, 1.1)
	for i in 4:
		var finger := Shapes.part(glove, Shapes.capsule(0.09, 0.34), white, Vector3(-0.15, -0.12, -0.22 + i * 0.145))
		finger.rotation_degrees = Vector3(0, 0, 70)
	var thumb := Shapes.part(glove, Shapes.capsule(0.09, 0.3), white, Vector3(-0.2, 0.15, 0.25))
	thumb.rotation_degrees = Vector3(-40, 0, 60)
	for i in 3:   # stitching on the back
		var seam := Shapes.part(glove, Shapes.box(0.22, 0.02, 0.03), Color(0.15, 0.15, 0.18), Vector3(0.0, 0.27, -0.12 + i * 0.12))
		seam.rotation_degrees.z = -10
	var cuff := Shapes.part(glove, Shapes.ring(0.14, 0.33, 12, 6), white, Vector3(0.32, 0.1, 0))
	cuff.rotation_degrees.z = 70
