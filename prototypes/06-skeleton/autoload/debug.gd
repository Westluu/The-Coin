extends CanvasLayer
## The debug menu: F1 shows frame rate and switches for each piece of juice,
## so their effect can be compared by turning them off. Other systems ask
## `Debug.on("shake")` before doing that thing. M mutes everything.

const SWITCHES := {
	"shake": "Screen shake",
	"hitstop": "Hit-stop",
	"flash": "White flash on hit",
	"squash": "Squash and stretch",
}

var _on := {}
var _panel: PanelContainer
var _fps: Label


func _ready() -> void:
	layer = 100
	for key in SWITCHES:
		_on[key] = true
	_panel = PanelContainer.new()
	_panel.position = Vector2(16, 80)
	_panel.visible = false
	add_child(_panel)
	var list := VBoxContainer.new()
	_panel.add_child(list)
	_fps = Label.new()
	list.add_child(_fps)
	for key: String in SWITCHES:
		var box := CheckBox.new()
		box.text = SWITCHES[key]
		box.button_pressed = true
		box.toggled.connect(func(pressed: bool) -> void: _on[key] = pressed)
		list.add_child(box)
	var hint := Label.new()
	hint.text = "F1 hide   M mute"
	list.add_child(hint)


func on(key: String) -> bool:
	return _on.get(key, true)


func _process(_delta: float) -> void:
	if _panel.visible:
		_fps.text = "%d fps" % Engine.get_frames_per_second()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_F1:
			_panel.visible = not _panel.visible
		KEY_M:
			AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
