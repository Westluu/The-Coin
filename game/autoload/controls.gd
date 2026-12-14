extends Node
## Input in one place. Mouse and touch both end up as the same things: a
## pointer position on screen, the ground point under it, and the actions
## below. Phone support is a matter of mapping here, not of changing actors.
## Holds no game state. Actors poll actions on the fixed tick, so self-play's
## Input.action_press takes the same path as a click.
##
## Actions (registered at startup, so project.godot stays readable):
##   smash       left mouse button, or a tap
##   sweep       right mouse button (hold)
##   move_left/right/up/down   WASD or the arrow keys (boss fights)
##   dash        Space or Shift (boss fights)

const YARD_LIMIT := Vector2(9.5, 6.2)   ## Aim stays inside this half size.

## Which of the mappings in architecture section 4 is on. Game sets it from what Flow allows.
enum Mapping { NONE, GLOVE, TANK }

var mapping := Mapping.NONE
var camera: Camera3D                    ## Set by the camera rig.
var pointer := Vector2.ZERO             ## Screen position of the mouse or finger.
## Scripted runs (tests) steer here instead of the mouse. INF = off.
var scripted_aim := Vector3.INF

## The device id self-play's mouse events carry. In a self-play run the mouse bindings and
## the pointer listen only to it, so a person moving the real mouse can't press or aim.
const SELFPLAY_DEVICE := 77

var _smash_waiting := false  # pressed, not yet taken: survives the frozen ticks of a hit-stop
var _selfplay := Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--selfplay"))


func _ready() -> void:
	_action("smash", [_mouse(MOUSE_BUTTON_LEFT)])
	_action("sweep", [_mouse(MOUSE_BUTTON_RIGHT)])
	_action("move_left", [_key(KEY_A), _key(KEY_LEFT)])
	_action("move_right", [_key(KEY_D), _key(KEY_RIGHT)])
	_action("move_up", [_key(KEY_W), _key(KEY_UP)])
	_action("move_down", [_key(KEY_S), _key(KEY_DOWN)])
	_action("dash", [_key(KEY_SPACE), _key(KEY_SHIFT)])


func _input(event: InputEvent) -> void:
	if _selfplay and event is InputEventMouse and event.device != SELFPLAY_DEVICE:
		get_viewport().set_input_as_handled()  # and keep it from the HUD and panels too
		return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		pointer = event.position
	elif event is InputEventScreenDrag or event is InputEventScreenTouch:
		pointer = event.position


## Latches presses on every physics tick, including the 0 s ticks of a hit-stop, so a
## click on a signpost or the UI during a freeze still lands on the next real tick. A
## swing can't restart mid-swing, so a click during a hit-stop doesn't swing again.
func _physics_process(_delta: float) -> void:
	# Only while the glove is on, so a click on the title screen can't swing later.
	_smash_waiting = (_smash_waiting or Input.is_action_just_pressed("smash")) and mapping == Mapping.GLOVE


## Whether smash was pressed since the last call. The glove calls this once a game tick.
func take_smash() -> bool:
	var pressed := _smash_waiting
	_smash_waiting = false
	return pressed


## The point on the ground (y = 0) under the pointer, kept inside the yard.
func aim() -> Vector3:
	if scripted_aim != Vector3.INF:
		return scripted_aim
	if camera == null:
		return Vector3.ZERO
	var from := camera.project_ray_origin(pointer)
	var dir := camera.project_ray_normal(pointer)
	if dir.y > -0.001:
		return Vector3.ZERO
	var p := from + dir * (-from.y / dir.y)
	return Vector3(clampf(p.x, -YARD_LIMIT.x, YARD_LIMIT.x), 0.0, clampf(p.z, -YARD_LIMIT.y, YARD_LIMIT.y))


## A ray from the camera through the pointer, or toward the scripted aim when set:
## [origin, direction]. Signposts are clicked by this ray, not by the ground point.
func pointer_ray() -> Array[Vector3]:
	if camera == null:
		return [Vector3.ZERO, Vector3.DOWN]
	if scripted_aim != Vector3.INF:
		return [camera.global_position, (scripted_aim - camera.global_position).normalized()]
	return [camera.project_ray_origin(pointer), camera.project_ray_normal(pointer)]


## Whether a click now would land on the UI. Only when the pointer is what aims: with a
## scripted aim the pointer may rest anywhere, such as on a button it clicked earlier.
func pointer_over_ui() -> bool:
	if scripted_aim != Vector3.INF or camera == null:
		return false
	return camera.get_viewport().gui_get_hovered_control() != null


## WASD as a direction on the ground (x right, z toward the camera), length <= 1.
func move_vector() -> Vector3:
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	return Vector3(v.x, 0.0, v.y)


func _action(action: StringName, events: Array[InputEvent]) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for e in events:
		InputMap.action_add_event(action, e)


func _mouse(button: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	if _selfplay:
		e.device = SELFPLAY_DEVICE  # only self-play's own clicks match
	return e


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e
