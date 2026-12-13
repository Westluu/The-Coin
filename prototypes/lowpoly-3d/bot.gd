extends Node3D
## A little scrap robot: a boxy body on two wheels with one glowing eye. It
## rolls to the bowl and taps the glass. Smash it with the mallet: it flashes,
## gets knocked back, and on its last hit bursts into scrap and coins.

signal died(bot: Node3D)

enum Kind { RUSTED, PLAIN, TOUGH }

const STYLE := {
	Kind.RUSTED: {"body": Color(0.72, 0.36, 0.26), "trim": Color(0.55, 0.5, 0.45), "eye": Color(1.0, 0.75, 0.25), "hp": 1, "speed": 0.9, "size": 1.5, "coins": 1},
	Kind.PLAIN: {"body": Color(0.86, 0.72, 0.48), "trim": Color(0.42, 0.44, 0.5), "eye": Color(1.0, 0.85, 0.3), "hp": 2, "speed": 1.25, "size": 1.7, "coins": 2},
	Kind.TOUGH: {"body": Color(0.5, 0.62, 0.36), "trim": Color(0.36, 0.36, 0.42), "eye": Color(1.0, 0.35, 0.3), "hp": 4, "speed": 0.8, "size": 2.1, "coins": 4},
}

var kind := Kind.PLAIN
var hp := 2
var bowl: Node3D
var coins := 2

var _speed := 1.0
var _vel := Vector3.ZERO      # knockback, decays
var _tap_wait := 0.0
var _flash := 0.0
var _body: Node3D
var _wheels: Array[Node3D] = []
var _flash_mats: Array[ShaderMaterial] = []
var _bob := randf() * TAU
var _tapping := 0.0


func setup(k: Kind, target: Node3D) -> void:
	kind = k
	bowl = target
	var s: Dictionary = STYLE[k]
	hp = s.hp
	coins = s.coins
	_speed = s.speed * randf_range(0.9, 1.1)
	scale = Vector3.ONE * s.size
	_build(s)


func _build(s: Dictionary) -> void:
	_body = Node3D.new()
	add_child(_body)
	var body := _flashing(_body, Kit.box(0.5, 0.42, 0.42), s.body, Vector3(0, 0.42, 0))
	body.rotation_degrees.y = 0
	# A lid plate, a rivet strip and a dent of a different colour.
	_flashing(_body, Kit.box(0.54, 0.06, 0.46), s.trim, Vector3(0, 0.65, 0))
	_flashing(_body, Kit.box(0.2, 0.18, 0.02), s.trim.darkened(0.2), Vector3(-0.1, 0.36, 0.215))
	# The eye: a dark socket with a glowing lens, facing forward (+Z).
	_flashing(_body, Kit.tube(0.13, 0.06, 12), Color(0.15, 0.15, 0.18), Vector3(0.06, 0.47, 0.22)).rotation_degrees.x = 90
	var lens := Kit.part(_body, Kit.tube(0.09, 0.07, 12), s.eye, Vector3(0.06, 0.47, 0.235), 2.5)
	lens.rotation_degrees.x = 90
	# Antenna with a little ball.
	Kit.part(_body, Kit.tube(0.015, 0.22, 4), s.trim, Vector3(-0.15, 0.78, -0.05))
	Kit.part(_body, Kit.ball(0.045, 4, 6), s.eye, Vector3(-0.15, 0.9, -0.05), 1.5)
	# Stubby arms with claws.
	for side in [-1, 1]:
		var arm := _flashing(_body, Kit.capsule(0.05, 0.3), s.trim, Vector3(side * 0.3, 0.38, 0.08))
		arm.rotation_degrees = Vector3(70, 0, side * 20)
		Kit.part(_body, Kit.box(0.08, 0.06, 0.1), s.trim.darkened(0.3), Vector3(side * 0.33, 0.33, 0.24))
	# Wheels.
	for side in [-1, 1]:
		var wheel := Node3D.new()
		wheel.position = Vector3(side * 0.27, 0.15, 0)
		add_child(wheel)
		var tyre := Kit.part(wheel, Kit.tube(0.15, 0.1, 10), Color(0.16, 0.16, 0.18))
		tyre.rotation_degrees.z = 90
		var hub := Kit.part(wheel, Kit.tube(0.07, 0.11, 6), s.eye.darkened(0.2))
		hub.rotation_degrees.z = 90
		_wheels.append(wheel)


func _flashing(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3) -> MeshInstance3D:
	var mi := Kit.part(parent, mesh, color, pos)
	var m := Kit.mat_own(color)
	mi.material_override = m
	_flash_mats.append(m)
	return mi


func _process(delta: float) -> void:
	_flash = maxf(_flash - delta * 6.0, 0.0)
	for m in _flash_mats:
		m.set_shader_parameter("flash", _flash)
	_vel = _vel.move_toward(Vector3.ZERO, delta * 12.0)
	position += _vel * delta
	var to := bowl.global_position - global_position
	to.y = 0
	var reach := 0.95 + 0.25 * scale.x
	var moving := 0.0
	if to.length() > reach and _vel.length() < 0.5:
		var step := to.normalized() * _speed * delta
		position += step
		moving = _speed
		_tapping = 0.0
	elif to.length() <= reach:
		_tap_wait -= delta
		if _tap_wait <= 0.0:
			_tap_wait = 1.6
			_tapping = 1.0
			bowl.hit(1)
	_tapping = maxf(_tapping - delta * 5.0, 0.0)
	if to.length() > 0.01:
		var face := atan2(to.x, to.z)
		rotation.y = lerp_angle(rotation.y, face, 1.0 - exp(-delta * 8.0))
	_bob += delta * (10.0 if moving > 0.0 else 3.0)
	_body.position.y = absf(sin(_bob)) * (0.04 if moving > 0.0 else 0.01)
	_body.rotation.x = -_tapping * 0.5 + sin(_bob) * 0.03
	for w in _wheels:
		w.rotation.x += moving * delta / 0.15


## Hit by the mallet from point `from`. Returns true if it broke.
func smash(from: Vector3, damage := 1) -> bool:
	hp -= damage
	_flash = 1.0
	var away := global_position - from
	away.y = 0
	_vel = (away.normalized() if away.length() > 0.01 else Vector3.BACK) * 6.0
	if hp <= 0:
		died.emit(self)
		queue_free()
		return true
	Sfx.play("clang")
	return false
