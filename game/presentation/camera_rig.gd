extends Camera3D
## The one camera: tilted down at the yard. Shakes with "trauma": hits add it, it fades,
## and the shake is trauma squared, so small hits nudge and big ones kick. It decides how
## hard to shake from the events themselves (architecture 8.1); nothing asks it to.

const HIT_SHAKE := 0.3
const BREAK_SHAKE := 0.55
const TANK_SHAKE := 0.45
const DECAY := 2.2         ## trauma lost per second
const MAX_OFFSET := 0.22   ## at full trauma
const MAX_ROLL := 0.02     ## radians, at full trauma

@export var look_target := Vector3(0, 0, -0.2)

var _trauma := 0.0
var _rest: Transform3D


func _ready() -> void:
	look_at(look_target)
	_rest = transform
	# Aiming and clicks use a still twin at the rest pose, so shake never moves where the
	# mallet lands: presentation changes no rule (architecture 7.19).
	var aim := Camera3D.new()
	aim.name = "AimCamera"
	aim.fov = fov
	aim.transform = transform
	get_parent().add_child.call_deferred(aim)
	Controls.camera = aim
	Events.smashed.connect(func(_at: Vector3, things_hit: int, _combo: int) -> void:
		if things_hit > 0:
			add_trauma(HIT_SHAKE))
	Events.junk_hit.connect(func(_kind: StringName, _at: Vector3, broke: bool) -> void:
		if broke:
			add_trauma(BREAK_SHAKE))
	Events.bot_broken.connect(func(_k: StringName, _at: Vector3, _asleep: bool) -> void: add_trauma(BREAK_SHAKE))
	Events.tank_hit.connect(func(_h: int, _m: int) -> void: add_trauma(TANK_SHAKE))
	Events.tank_broken.connect(func() -> void: add_trauma(1.0))


func add_trauma(amount: float) -> void:
	if Debug.on(&"shake"):
		_trauma = minf(_trauma + amount, 1.0)


func _process(delta: float) -> void:
	_trauma = maxf(_trauma - DECAY * delta, 0.0)
	var k := _trauma * _trauma
	h_offset = randf_range(-1, 1) * MAX_OFFSET * k
	v_offset = randf_range(-1, 1) * MAX_OFFSET * k
	transform = _rest.rotated_local(Vector3.FORWARD, randf_range(-1, 1) * MAX_ROLL * k)
