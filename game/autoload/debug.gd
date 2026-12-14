extends CanvasLayer
## The debug menu (architecture 8.7). F1 shows the frame rate and a switch for each piece
## of juice, so its effect can be judged by turning it off. Presentation asks
## Debug.on(&"shake") before doing that thing. F2 and F3 are cheats that add money. `--juice=off` starts with all of them off,
## which self-play uses to prove juice changes no rule. M mutes. Holds no game state.

const SWITCHES: Dictionary[StringName, String] = {
	&"hitstop": "Hit-stop",
	&"shake": "Screen shake",
	&"flash": "White flash",
	&"squash": "Squash and stretch",
	&"dust": "Dust and sparks",
	&"sound": "Sound",
}

var _on: Dictionary[StringName, bool] = {}
var _panel: PanelContainer
var _fps: Label


func _ready() -> void:
	layer = 100
	var start_on := not ("--juice=off" in OS.get_cmdline_user_args())
	for key in SWITCHES:
		_on[key] = start_on
	_panel = PanelContainer.new()
	_panel.position = Vector2(16, 80)
	_panel.visible = false
	add_child(_panel)
	var list := VBoxContainer.new()
	_panel.add_child(list)
	_fps = Label.new()
	list.add_child(_fps)
	for key in SWITCHES:
		var box := CheckBox.new()
		box.text = SWITCHES[key]
		box.button_pressed = start_on
		box.toggled.connect(func(pressed: bool) -> void: _on[key] = pressed)
		list.add_child(box)
	for cheat: Array in [["+100 cash  (F2)", Price.Currency.CASH], ["+100 coins  (F3)", Price.Currency.COINS]]:
		var button := Button.new()
		button.text = cheat[0]
		button.pressed.connect(add_money.bind(cheat[1], 100.0))
		list.add_child(button)
	var hint := Label.new()
	hint.text = "F1 hide   M mute"
	list.add_child(hint)


## Cheat: money through the wallet like any other income, under its own source so pacing
## reports leave it out (architecture 8.7). Does nothing outside a run.
func add_money(currency: Price.Currency, amount: float) -> void:
	var game := get_tree().current_scene as Game
	if OS.is_debug_build() and game and game.run:
		game.run.wallet.add(currency, amount, &"cheat")


func on(key: StringName) -> bool:
	return OS.is_debug_build() == false or _on.get(key, true)


func _process(_delta: float) -> void:
	if _panel.visible:
		_fps.text = "%d fps" % Engine.get_frames_per_second()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_F1:
			if OS.is_debug_build():
				_panel.visible = not _panel.visible
		KEY_F2:
			add_money(Price.Currency.CASH, 100.0)
		KEY_F3:
			add_money(Price.Currency.COINS, 100.0)
		KEY_M:
			AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
