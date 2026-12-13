class_name SignpostPanel
extends CanvasLayer
## The list that opens beside a signpost. It shows rows from a provider and calls a row's
## action when its button is pressed. It holds no game state: the provider is asked again
## every frame, so prices, cooldowns and what you can afford stay current.

class Row:
	var id: StringName
	var title: String
	var button_text: String
	var enabled: bool
	var action: Callable

	static func of(id_: StringName, title_: String, button_text_: String, enabled_: bool, action_: Callable) -> Row:
		var r := Row.new()
		r.id = id_
		r.title = title_
		r.button_text = button_text_
		r.enabled = enabled_
		r.action = action_
		return r

const GAP := 50.0  ## between the board and the panel, which opens on the board's left
const MARGIN := 12.0

var signpost: Signpost
var _provider: Callable
var _buttons: Dictionary[StringName, Button] = {}

@onready var _panel: PanelContainer = %Panel
@onready var _title: Label = %Title
@onready var _rows: VBoxContainer = %Rows


func _ready() -> void:
	hide()


## Opens beside `at`, listing what `provider` returns (an Array of Row). Toggles if already open there.
func toggle(at: Signpost, provider: Callable) -> void:
	if visible and signpost == at:
		close()
		return
	signpost = at
	_provider = provider
	_title.text = at.title
	for child in _rows.get_children():
		child.queue_free()
	_buttons.clear()
	for row: Row in provider.call():
		var line := HBoxContainer.new()
		var label := Label.new()
		label.text = row.title
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.custom_minimum_size.x = 150
		var button := Button.new()
		button.custom_minimum_size.x = 90
		button.pressed.connect(_on_pressed.bind(row.id))
		line.add_child(label)
		line.add_child(button)
		_rows.add_child(line)
		_buttons[row.id] = button
	show()
	_refresh()


func close() -> void:
	hide()
	signpost = null


func button_for(id: StringName) -> Button:
	return _buttons.get(id)


func _process(_delta: float) -> void:
	if visible:
		_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()


func _refresh() -> void:
	for row: Row in _provider.call():
		var button: Button = _buttons.get(row.id)
		if button:
			button.text = row.button_text
			button.disabled = not row.enabled
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_instance_valid(signpost):
		return
	var at := camera.unproject_position(signpost.board_centre()) - Vector2(_panel.size.x + GAP, _panel.size.y * 0.5)
	var limit := get_viewport().get_visible_rect().size - _panel.size - Vector2.ONE * MARGIN
	_panel.position = at.clamp(Vector2.ONE * MARGIN, limit)


func _on_pressed(id: StringName) -> void:
	for row: Row in _provider.call():
		if row.id == id and row.enabled:
			row.action.call()
