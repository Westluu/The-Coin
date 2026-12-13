extends CanvasLayer
## Coins and hearts in the top corners, and the big message in the middle.

var coins := 0
var health := 6
var max_health := 6

var _coin_label: Label
var _hearts: Control
var _message: Label
var _pop := 0.0


func _ready() -> void:
	_hearts = Control.new()
	_hearts.position = Vector2(24, 20)
	_hearts.size = Vector2(300, 60)
	_hearts.draw.connect(_draw_hearts)
	add_child(_hearts)
	_coin_label = _label(40, HORIZONTAL_ALIGNMENT_RIGHT)
	_coin_label.anchor_left = 1.0
	_coin_label.anchor_right = 1.0
	_coin_label.offset_left = -320
	_coin_label.offset_right = -28
	_coin_label.offset_top = 14
	_coin_label.pivot_offset = Vector2(292, 30)
	_message = _label(44, HORIZONTAL_ALIGNMENT_CENTER)
	_message.set_anchors_preset(Control.PRESET_CENTER)
	_message.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_message.grow_vertical = Control.GROW_DIRECTION_BOTH
	set_coins(0)


func _process(delta: float) -> void:
	_pop = maxf(_pop - delta * 5.0, 0.0)
	_coin_label.scale = Vector2.ONE * (1.0 + _pop * 0.25)


func set_coins(n: int) -> void:
	if n > coins:
		_pop = 1.0
	coins = n
	_coin_label.text = "%d  ●" % n


func set_health(h: int, most: int) -> void:
	health = h
	max_health = most
	_hearts.queue_redraw()


func show_message(text: String) -> void:
	_message.text = text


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
	for i in max_health / 2:
		var at := Vector2(i * 52 + 22, 24)
		var left := health - i * 2   # 2 = full, 1 = half, 0 = empty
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
