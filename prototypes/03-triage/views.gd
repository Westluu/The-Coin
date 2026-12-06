extends Node2D
## The camera. It stays locked on the junkyard. When the hand goes far
## enough into the mint room (past the doorway), the camera glides over to
## the mint room, and back again once the hand goes far enough back into the
## junkyard. No separate screens: the camera goes where the hand works.
##
## When the camera is in the mint room and something is going for Bubbles,
## a red alert on the left edge says so.

const Layout := preload("res://layout.gd")
const Hand := preload("res://hand.gd")

@export var zoom := 0.78
## How far into the other room (in pixels, past the fence) the hand has to
## go before the camera moves over.
@export var switch_depth := 60.0
## How quickly the camera glides over. Higher = snappier.
@export var follow_speed := 6.0

var _main: Node
var _camera: Camera2D
var _hand: Node2D
var _alert: Label
var _alert_time := 0.0
var _min_x := 0.0
var _max_x := 0.0
var _target_x := 0.0


func setup(main: Node, camera: Camera2D) -> void:
	_main = main
	_camera = camera
	_hand = main.get_node("Hand")
	_camera.zoom = Vector2(zoom, zoom)
	# The camera can go from showing the junkyard to showing the mint room.
	_min_x = Layout.JUNKYARD.get_center().x
	_max_x = Layout.MINT.get_center().x
	_camera.position = Vector2(_min_x, Layout.JUNKYARD.get_center().y - 12)
	_target_x = _min_x
	Hand.bounds = Layout.JUNKYARD.merge(Layout.MINT).grow(10.0)
	_alert = Label.new()
	_alert.add_theme_font_size_override("font_size", 30)
	_alert.add_theme_color_override("font_outline_color", Color.BLACK)
	_alert.add_theme_constant_override("outline_size", 8)
	_alert.add_theme_color_override("font_color", Color(1, 0.35, 0.3))
	_alert.position = Vector2(20, 330)
	_alert.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.get_node("UI").add_child(_alert)


## True while the camera is mostly on the junkyard (orders work from there).
func in_junkyard() -> bool:
	return _camera.position.x < (_min_x + _max_x) * 0.5


func _process(delta: float) -> void:
	# Go to whichever room the hand has gone far enough into.
	var half_width := get_viewport_rect().size.x * 0.5 / zoom
	var hx := _hand.global_position.x
	if hx > Layout.MINT.position.x + switch_depth:
		_target_x = _max_x
	elif hx < Layout.JUNKYARD.end.x - switch_depth:
		_target_x = _min_x
	_camera.position.x = lerpf(_camera.position.x, _target_x, 1.0 - exp(-follow_speed * delta))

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
			text += "\n    Bowl: %s/3 hearts" % triage.tank.hearts_text()
	_alert.text = text
	_alert.modulate.a = 0.55 + 0.45 * absf(sin(_alert_time * 6.0))
