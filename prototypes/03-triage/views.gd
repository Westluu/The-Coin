extends Node2D
## The junkyard and the mint room are separate screens. The camera shows one
## room at a time and slides between them (Tab, or the arrow button at the
## screen edge). The room you're not in is covered, and the hand stays in the
## room you're looking at.
##
## While you're in the mint room, a red alert on the left edge tells you when
## something is going for Bubbles.
##
## K knocks the wall down (a test of the mid-game upgrade): the camera pulls
## back to show both rooms on one screen, and the hand can go anywhere.

const Layout := preload("res://layout.gd")
const Hand := preload("res://hand.gd")

enum View { JUNKYARD, MINT }

## Seconds the camera takes to slide between rooms.
@export var slide_time := 0.35
@export var zoom := 0.78
## Zoom once the wall is down, to fit both rooms.
@export var merged_zoom := 0.52

var view := View.JUNKYARD
var merged := false
var _main: Node
var _camera: Camera2D
var _cover := [0.0, 1.0]   # How covered each room is (0 = visible).
var _go_button: Button
var _alert: Label
var _alert_time := 0.0


func setup(main: Node, camera: Camera2D) -> void:
	_main = main
	_camera = camera
	z_index = 18   # Over the rooms and their contents, under the hand.
	_camera.zoom = Vector2(zoom, zoom)
	_camera.position = _center(view)
	Hand.bounds = _room(view).grow(10.0)
	var ui: Node = main.get_node("UI")
	_go_button = Button.new()
	_go_button.focus_mode = Control.FOCUS_NONE
	_go_button.add_theme_font_size_override("font_size", 22)
	_go_button.custom_minimum_size = Vector2(190, 56)
	_go_button.pressed.connect(toggle)
	ui.add_child(_go_button)
	_alert = Label.new()
	_alert.add_theme_font_size_override("font_size", 30)
	_alert.add_theme_color_override("font_outline_color", Color.BLACK)
	_alert.add_theme_constant_override("outline_size", 8)
	_alert.add_theme_color_override("font_color", Color(1, 0.35, 0.3))
	_alert.position = Vector2(20, 330)
	_alert.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(_alert)
	_update_button()


## The wall comes down: one screen for the whole workshop. Press again to undo.
func knock_down_wall() -> void:
	merged = not merged
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if merged:
		Hand.bounds = Layout.JUNKYARD.merge(Layout.MINT).grow(10.0)
		tween.tween_property(_camera, "position", Layout.JUNKYARD.merge(Layout.MINT).get_center() + Vector2(0, -12), 0.6)
		tween.tween_property(_camera, "zoom", Vector2(merged_zoom, merged_zoom), 0.6)
		_camera.add_trauma(0.6)
		_main._sfx.play("explode")
	else:
		Hand.bounds = _room(view).grow(10.0)
		tween.tween_property(_camera, "position", _center(view), 0.4)
		tween.tween_property(_camera, "zoom", Vector2(zoom, zoom), 0.4)
	_update_button()


func toggle() -> void:
	if merged:
		return
	go_to(View.MINT if view == View.JUNKYARD else View.JUNKYARD)


func go_to(v: View) -> void:
	if v == view:
		return
	view = v
	Hand.bounds = _room(view).grow(10.0)
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_camera, "position", _center(view), slide_time)
	_update_button()


func in_junkyard() -> bool:
	return merged or view == View.JUNKYARD


func _room(v: View) -> Rect2:
	return Layout.JUNKYARD if v == View.JUNKYARD else Layout.MINT


func _center(v: View) -> Vector2:
	# A little lower than the middle, to leave room for the thick back fence.
	return _room(v).get_center() + Vector2(0, -12)


func _update_button() -> void:
	_go_button.visible = not merged
	if view == View.JUNKYARD:
		_go_button.text = "Mint room  ▶"
		_go_button.position = Vector2(1280 - 190 - 16, 720 - 56 - 100)
	else:
		_go_button.text = "◀  Junkyard"
		_go_button.position = Vector2(16, 720 - 56 - 100)


func _process(delta: float) -> void:
	for i in 2:
		var target := 0.0 if merged or i == view else 1.0
		_cover[i] = move_toward(_cover[i], target, delta / slide_time)
	queue_redraw()
	# Alert while away from Bubbles.
	_alert_time += delta
	var text := ""
	if view == View.MINT and not merged:
		var triage: Node = _main.triage
		var awake: int = triage.awake_bots().size()
		var waking := get_tree().get_nodes_in_group("bots").filter(func(b): return b.asleep and b._on_floor and b.wake_in < b.twitch_time).size()
		if triage.lost:
			text = "◀ BUBBLES IS OUT!"
		elif awake > 0:
			text = "◀ BUBBLES! %d bot%s after him" % [awake, "" if awake == 1 else "s"]
		elif waking > 0:
			text = "◀ Something's waking up..."
		if text != "" and triage.tank.can_repair():
			text += "\n    Bowl: %s/3 hearts" % triage.tank.hearts_text()
	_alert.text = text
	_alert.modulate.a = 0.55 + 0.45 * absf(sin(_alert_time * 6.0))


func _draw() -> void:
	for i in 2:
		if _cover[i] > 0.0:
			draw_rect(_room(i).grow(30.0), Color(0.08, 0.08, 0.1, 0.92 * _cover[i]))
