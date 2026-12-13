extends Node3D
## The giant glove: you. It floats, with no arm, so it never hides the yard. It follows the mouse over the yard holding a mallet,
## and a click swings the mallet down on the spot under the target ring.
## Everything near the spot gets hit (main.gd decides what that does).

signal slammed(at: Vector3)

const SWING_DOWN := 0.07   ## Seconds from raised to impact.
const SWING_UP := 0.16
const RAISED := -62.0      ## Mallet angle when raised, in degrees.

var target := Vector3.ZERO   ## Point on the ground under the mouse.
var reach := 0.95            ## Radius the mallet hits.

var _rig: Node3D       # sits on the target point, follows it smoothly
var _swing: Node3D     # turns about the grip to swing the mallet
var _ring: MeshInstance3D
var _t := 1.0          # time since the swing started; past the end = idle
var _hit_done := true


func _ready() -> void:
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.82
	torus.outer_radius = 0.95
	torus.rings = 28
	torus.ring_segments = 4
	_ring.mesh = torus
	_ring.scale = Vector3(1, 0.05, 1)
	_ring.material_override = Kit.mat(Color(1, 1, 1), 0.6)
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
	_swing.rotation_degrees.z = RAISED


func _process(delta: float) -> void:
	_ring.position = target + Vector3(0, 0.02, 0)
	var follow := 1.0 - exp(-delta * 22.0)
	_rig.position = _rig.position.lerp(target, follow)
	_t += delta
	var angle := RAISED
	var lift := 0.55
	if _t < SWING_DOWN:
		var k := _t / SWING_DOWN
		angle = lerpf(RAISED - 18.0, 0.0, k * k)
		lift = lerpf(0.55, 0.0, k)
	elif _t < SWING_DOWN + SWING_UP:
		if not _hit_done:
			_hit_done = true
			slammed.emit(_rig.position)
		var k := (_t - SWING_DOWN) / SWING_UP
		angle = lerpf(0.0, RAISED, ease(k, 0.4))
		lift = lerpf(0.0, 0.55, k)
	else:
		# Idle: a little bob so the hand feels alive.
		angle = RAISED + sin(Time.get_ticks_msec() * 0.004) * 3.0
	_swing.rotation_degrees.z = angle
	_swing.position.y = 0.3 + lift
	var pulse := 1.0 + (0.12 if _t < 0.25 else 0.0)
	_ring.scale = Vector3(pulse, 0.05, pulse)


func swing() -> void:
	if _t < SWING_DOWN + SWING_UP * 0.5:
		return
	_t = 0.0
	_hit_done = false
	Sfx.play("whoosh", 1.2)


func _build_mallet() -> void:
	# Handle runs from the grip (the swing pivot) to the head over the target.
	var handle := Kit.part(_swing, Kit.tube(0.07, 1.3, 8), Color(0.55, 0.33, 0.2), Vector3(-0.62, 0, 0))
	handle.rotation_degrees.z = 90
	var head := Node3D.new()
	head.position = Vector3(-1.25, 0, -0.15)
	_swing.add_child(head)
	Kit.part(head, Kit.tube(0.3, 0.62, 12), Color(0.92, 0.25, 0.22)).rotation_degrees.x = 90
	for z in [-0.27, 0.27]:
		Kit.part(head, Kit.tube(0.32, 0.1, 12), Color(1.0, 0.78, 0.2), Vector3(0, 0, z)).rotation_degrees.x = 90


func _build_glove() -> void:
	# A cartoon glove gripping the handle, with a rolled cuff.
	var glove := Node3D.new()
	glove.position = Vector3(0.05, 0.05, 0)
	glove.scale = Vector3.ONE * 1.25
	_swing.add_child(glove)
	var white := Color(0.97, 0.97, 0.95)
	var palm := Kit.part(glove, Kit.ball(0.3, 6, 10), white)
	palm.scale = Vector3(1.0, 0.9, 1.1)
	for i in 4:
		var finger := Kit.part(glove, Kit.capsule(0.09, 0.34), white, Vector3(-0.08 + i * 0.0, 0.0, -0.22 + i * 0.145))
		finger.position = Vector3(-0.15, -0.12, -0.22 + i * 0.145)
		finger.rotation_degrees = Vector3(0, 0, 70)
	var thumb := Kit.part(glove, Kit.capsule(0.09, 0.3), white, Vector3(-0.2, 0.15, 0.25))
	thumb.rotation_degrees = Vector3(-40, 0, 60)
	# Seams on the back of the glove.
	for i in 3:
		var seam := Kit.part(glove, Kit.box(0.22, 0.02, 0.03), Color(0.15, 0.15, 0.18), Vector3(0.0, 0.27, -0.12 + i * 0.12))
		seam.rotation_degrees.z = -10
	var cuff := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.14
	torus.outer_radius = 0.33
	torus.rings = 12
	torus.ring_segments = 6
	cuff.mesh = torus
	cuff.material_override = Kit.mat(white)
	cuff.position = Vector3(0.32, 0.1, 0)
	cuff.rotation_degrees.z = 70
	glove.add_child(cuff)
