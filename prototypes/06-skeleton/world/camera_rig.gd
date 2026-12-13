extends Camera3D
## The one camera: tilted down at the yard (fov 34). Shakes on request
## (Events.shake_requested), unless shake is off in the debug menu.

@export var look_target := Vector3(0, 0, -0.2)   ## The camera points here.
@export var shake_decay := 2.2   ## Shake lost per second.
@export var shake_size := 0.18   ## Offset at full shake.

var _trauma := 0.0
var _time := 0.0


func _ready() -> void:
	look_at(look_target)
	Controls.camera = self
	Events.shake_requested.connect(func(amount: float) -> void: _trauma = minf(_trauma + amount, 1.0))


func _process(delta: float) -> void:
	_time += delta
	_trauma = maxf(_trauma - delta * shake_decay, 0.0)
	var k := _trauma * _trauma if Debug.on("shake") else 0.0
	h_offset = sin(_time * 53.0) * k * shake_size
	v_offset = cos(_time * 47.0) * k * shake_size
