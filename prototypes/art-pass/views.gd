extends Node2D
## The camera. The junkyard is the main screen and the camera rests on it.
## When the hand goes through the doorway into the mint room, the camera
## slides partway over: the deeper the hand goes, the further it slides, up
## to `max_shift`. The junkyard (and Bubbles) never leave the screen.
##
## If Bubbles does end up off screen (his tank was moved far left), a red
## alert on the left edge says when something is going for him.

const Layout := preload("res://layout.gd")
const Hand := preload("res://hand.gd")

## 0.4 puts each pixel of the art on exactly one pixel of the 640x360 view.
@export var zoom := 0.4
## The furthest the camera slides toward the mint room, in pixels. At 560
## a bit under half the screen is still junkyard (Bubbles included) and the
## mint machine is well in view.
@export var max_shift := 560.0
## At rest the junkyard's left fence sits this far in from the screen edge.
@export var left_margin := 15.0
## How much the camera slides per pixel the hand goes past the doorway.
## Keep it below 1 (the slide itself carries the hand deeper).
@export var shift_gain := 0.9
## How quickly the camera glides. Higher = snappier.
@export var follow_speed := 5.0

var _main: Node
var _camera: Camera2D
var _hand: Node2D
var _alert: Label
var _alert_time := 0.0
var _min_x := 0.0


func setup(main: Node, camera: Camera2D) -> void:
	_main = main
	_camera = camera
	_hand = main.get_node("Hand")
	_camera.zoom = Vector2(zoom, zoom)
	_min_x = _rest_x()
	# A little above the middle, so the back fence is in view.
	_camera.position = Vector2(_min_x, -25.0)
	Hand.bounds = Layout.JUNKYARD.merge(Layout.MINT).grow(10.0)
	_alert = Label.new()
	_alert.add_theme_font_size_override("font_size", 16)
	_alert.add_theme_color_override("font_outline_color", Color8(43, 24, 28))
	_alert.add_theme_constant_override("outline_size", 8)
	_alert.add_theme_color_override("font_color", Color(1, 0.35, 0.3))
	_alert.position = Vector2(20, 330)
	_alert.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.ui.add_child(_alert)


## True while the camera has not slid far toward the mint room (orders work
## from the junkyard).
func in_junkyard() -> bool:
	return _camera.position.x - _min_x < max_shift * 0.5


## Where the camera rests: the junkyard against the left edge of the screen,
## so there's no empty strip beside the fence.
func _rest_x() -> float:
	var half_width := get_viewport_rect().size.x * 0.5 / zoom
	return Layout.JUNKYARD.position.x - Layout.FENCE - left_margin + half_width


func _process(delta: float) -> void:
	# Slide toward the mint room by how deep the hand is past the doorway.
	_min_x = _rest_x()
	var half_width := get_viewport_rect().size.x * 0.5 / zoom
	var depth: float = _hand.global_position.x - Layout.JUNKYARD.end.x
	var target := _min_x + clampf(depth * shift_gain, 0.0, max_shift)
	_camera.position.x = lerpf(_camera.position.x, target, 1.0 - exp(-follow_speed * delta))

	# Alert when Bubbles is off screen and in trouble.
	_alert_time += delta
	var text := ""
	var triage: Node = _main.triage
	var tank_on_screen: bool = absf(triage.tank.global_position.x - _camera.position.x) < half_width - 60.0
	if not tank_on_screen:
		var awake: int = triage.awake_bots().size()
		var waking := get_tree().get_nodes_in_group("bots").filter(func(b): return b.asleep and b._on_floor and b.wake_in < b.twitch_time).size()
		if triage.lost:
			text = "◀ BUBBLES IS OUT!"
		elif awake > 0:
			text = "◀ BUBBLES! %d bot%s after him" % [awake, "" if awake == 1 else "s"]
		elif waking > 0:
			text = "◀ Something's waking up..."
		if text != "" and triage.tank.can_repair():
			text += "\n    Bowl: %s/%d hearts" % [triage.tank.hearts_text(), triage.tank.max_health / 2]
	_alert.text = text
	_alert.modulate.a = 0.55 + 0.45 * absf(sin(_alert_time * 6.0))
