extends CanvasLayer
## Hearts top left, coins top right, a big message in the middle.

var _coins: Label
var _hearts: Control
var _message: Label
var _health := 6
var _most := 6
var _pop := 0.0
var _shown := 0.0


func _ready() -> void:
	_hearts = Control.new()
	_hearts.position = Vector2(24, 20)
	_hearts.size = Vector2(320, 60)
	_hearts.draw.connect(_draw_hearts)
	add_child(_hearts)
	_coins = _label(40, HORIZONTAL_ALIGNMENT_RIGHT)
	_coins.anchor_left = 1.0
	_coins.anchor_right = 1.0
	_coins.offset_left = -360
	_coins.offset_right = -28
	_coins.offset_top = 14
	_coins.pivot_offset = Vector2(332, 30)
	_message = _label(44, HORIZONTAL_ALIGNMENT_CENTER)
	_message.set_anchors_preset(Control.PRESET_CENTER)
	_message.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_message.grow_vertical = Control.GROW_DIRECTION_BOTH
	Events.coins_changed.connect(_on_coins)
	Events.bowl_hit.connect(_on_health)
	Events.bowl_repaired.connect(_on_health)
	_on_coins(Economy.coins)


func show_message(text: String) -> void:
	_message.text = text


func _process(delta: float) -> void:
	_pop = maxf(_pop - delta * 5.0, 0.0)
	_coins.scale = Vector2.ONE * (1.0 + _pop * 0.25)


func _on_coins(coins: float) -> void:
	if coins > _shown:
		_pop = 1.0
	_shown = coins
	_coins.text = "%s  ●" % Economy.format(coins)


func _on_health(health: int, most: int) -> void:
	_health = health
	_most = most
	_hearts.queue_redraw()


func _label(size: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(1, 0.86, 0.3))
	l.add_theme_color_override("font_outline_color", Color(0.25, 0.14, 0.1))
	l.add_theme_constant_override("outline_size", 12)
	add_child(l)
	return l


func _draw_hearts() -> void:
	for i in _most / 2:
		var at := Vector2(i * 52 + 22, 24)
		var left := _health - i * 2   # 2 = full, 1 = half, 0 = empty
		_heart(at, 21.0, Color(0.25, 0.14, 0.1))
		_heart(at, 16.0, Color(0.45, 0.3, 0.3))
		if left >= 2:
			_heart(at, 16.0, Color(1.0, 0.3, 0.35))
		elif left == 1:
			_heart(at, 16.0, Color(1.0, 0.3, 0.35), true)


func _heart(at: Vector2, r: float, color: Color, half := false) -> void:
	var points := PackedVector2Array()
	for i in 32:
		var t := TAU * i / 32.0
		var p := Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t)))
		p = p / 16.0 * r
		if half and p.x > 0.0:
			p.x = 0.0
		points.append(at + p)
	_hearts.draw_colored_polygon(points, color)
