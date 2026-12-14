class_name Glove
extends Node3D
## The giant glove: you. It floats over the yard (no arm, so it never hides anything)
## holding a mallet, following the aim point. The model is an asset; this script only
## moves it. The smash action swings the mallet down
## on the white ring; at the bottom of the swing it sends swung(at), and Run asks Smash
## what was hit. Swing timing runs on the fixed tick; the look follows in _process.

signal swung(at: Vector3)
## The broom's head moved from `from` to `to` this tick, pressed to the floor, facing `dir`
## (smoothed, so the mouse's jitter doesn't swing the bar).
signal swept(from: Vector3, to: Vector3, dir: Vector3, width: float)

const SWING_DOWN := 0.07   ## Seconds from raised to impact.
const SWING_UP := 0.16
const RAISED := -62.0      ## Mallet angle when raised, in degrees.
const FOLLOW := 22.0       ## How quickly the glove catches up with the aim.
## Built in Blender by art_src/glove/build_glove_mallet.py. Its origin is the grip, in the
## pose of the impact: the head 1.6 along -X, standing 0.4 tall above and below the grip.
const MODEL := preload("res://art/models/glove/glove_mallet.glb")
const GRIP := Vector3(1.6, 0.4, 0.0)  ## Where the grip sits so the head lands on the aim.
const LIFT := 0.55         ## How far the grip rises when the mallet is raised.
## Built in Blender by art_src/glove/build_broom.py: origin at the head on the floor, head
## 1 wide along X, pushing toward -Z, handle up to the grip behind it.
const BROOM := preload("res://art/models/glove/broom.glb")
const BROOM_GRIP := Vector3(0, 1.25, 0.85)
const BROOM_HEAD_TOP := Vector3(0, 0.34, 0.04)
const BROOM_TURN := 14.0   ## how quickly the broom turns to face the way it moves

var _stats: Stats
var _rig: Node3D       # follows the aim point smoothly
var _swing: Node3D     # turns about the grip to swing the mallet
var _ring: MeshInstance3D
var _reach := 0.0
var _t := 1.0          # time since the swing started; past the end = idle
var _hit_done := true
var _sweeping := false     # the sweep button is held: the broom is out and on the floor
var _broom_head := Vector3.ZERO  # where the head was last tick
var _broom_dir := Vector3.FORWARD
var _broom_rig: Node3D
var _broom_head_model: Node3D
var _width := 1.0


func setup(stats: Stats) -> void:
	_stats = stats
	stats.changed.connect(func(id: Stat.Id) -> void:
		if id == Stat.Id.MALLET_REACH:
			_set_reach(stats.value(id))
		elif id == Stat.Id.BROOM_WIDTH:
			_set_width(stats.value(id)))
	_set_reach(stats.value(Stat.Id.MALLET_REACH))
	_set_width(stats.value(Stat.Id.BROOM_WIDTH))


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
	_build_broom()


## Run calls this each game tick.
func tick(delta: float) -> void:
	var active := Controls.mapping == Controls.Mapping.GLOVE
	if Controls.take_smash() and active:
		_click()
	var held := active and Input.is_action_pressed("sweep")
	# A sweep starts only on the floor, not over a panel; once started it carries on.
	var sweeping := held and (_sweeping or get_viewport().gui_get_hovered_control() == null)
	var head := Controls.aim()
	if sweeping and _sweeping:
		var moved := Vector3(head.x - _broom_head.x, 0, head.z - _broom_head.z)
		if moved.length() > 0.002:
			_broom_dir = _broom_dir.slerp(moved.normalized(), 1.0 - exp(-BROOM_TURN * delta)).normalized()
		swept.emit(_broom_head, head, _broom_dir, _width)
	_sweeping = sweeping
	_broom_head = head
	_t += delta
	if not _hit_done and _t >= SWING_DOWN:
		_hit_done = true
		swung.emit(target())


func _process(delta: float) -> void:
	var active := Controls.mapping == Controls.Mapping.GLOVE
	visible = active
	var aim := Controls.aim()
	_swing.visible = not _sweeping
	_ring.visible = not _sweeping
	_broom_rig.visible = _sweeping
	_broom_rig.rotation.y = atan2(-_broom_dir.x, -_broom_dir.z)
	_broom_rig.position = aim  # drawn exactly where it pushes; only the mallet trails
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


## A click goes to the UI under the pointer, then to a clickable (a signpost, the machine),
## and only then swings.
func _click() -> void:
	if _sweeping:
		return  # the broom never smashes
	if get_viewport().gui_get_hovered_control() != null:
		return
	var ray := Controls.pointer_ray()
	# Signposts, the machine: anything in "clickables" with hit_by_ray() and press().
	for node in get_tree().get_nodes_in_group(&"clickables"):
		if node.hit_by_ray(ray[0], ray[1]):
			node.press()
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


func _set_width(width: float) -> void:
	_width = width
	_broom_head_model.scale = Vector3(width, 1, 1)


func _build_broom() -> void:
	_broom_rig = Node3D.new()
	_broom_rig.visible = false
	add_child(_broom_rig)
	_broom_head_model = BROOM.instantiate()
	_broom_rig.add_child(_broom_head_model)
	var hand: Node3D = MODEL.instantiate()
	(hand.find_child("Mallet") as Node3D).visible = false
	# The fist holds a handle along its -X; turn it so that points down the broom handle.
	var down := (BROOM_HEAD_TOP - BROOM_GRIP).normalized()
	var x := -down
	var y := (Vector3.UP - x * Vector3.UP.dot(x)).normalized()
	hand.transform = Transform3D(Basis(x, y, x.cross(y)), BROOM_GRIP)
	_broom_rig.add_child(hand)


func _set_reach(reach: float) -> void:
	_reach = reach
	_ring.mesh = Shapes.ring(reach - 0.13, reach, 28, 4)
