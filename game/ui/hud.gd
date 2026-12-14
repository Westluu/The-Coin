class_name Hud
extends CanvasLayer
## Coins and cash in the top right. Shows what Events.money_changed reports; Run gives it
## the wallet once so it starts right. A gain makes the number pop.

const POP_SPEED := 5.0

var _labels: Dictionary[Price.Currency, Label] = {}
var _hearts_now := 0
var _hearts_most := 0
var _hearts_pop := 0.0
var _pop: Dictionary[Price.Currency, float] = {Price.Currency.COINS: 0.0, Price.Currency.CASH: 0.0}

@onready var _coins: Label = %Coins
@onready var _cash: Label = %Cash
@onready var _hearts: Control = %Hearts


func _ready() -> void:
	_labels = {Price.Currency.COINS: _coins, Price.Currency.CASH: _cash}
	Events.money_changed.connect(_on_money_changed)
	Events.tank_hit.connect(_set_hearts)
	Events.tank_repaired.connect(_set_hearts)
	_hearts.draw.connect(_draw_hearts)


func setup(wallet: Wallet, tank: Tank) -> void:
	for currency: Price.Currency in _labels:
		_show(currency, wallet.amount(currency))
	_set_hearts(tank.hearts(), tank.most())


func hearts_shown() -> int:
	return _hearts_now


## What a label reads for an amount: self-play compares against this.
static func text_for(currency: Price.Currency, amount: float) -> String:
	if currency == Price.Currency.CASH:
		return "$" + Money.format(amount)
	return Money.format(amount) + " ●"


func label_text(currency: Price.Currency) -> String:
	return _labels[currency].text


func _on_money_changed(currency: Price.Currency, amount: float, delta: float, _source: StringName) -> void:
	_show(currency, amount)
	if delta > 0.0:
		_pop[currency] = 1.0


func _show(currency: Price.Currency, amount: float) -> void:
	_labels[currency].text = text_for(currency, amount)


func _process(delta: float) -> void:
	_hearts_pop = maxf(_hearts_pop - delta * 3.0, 0.0)
	_hearts.scale = Vector2.ONE * (1.0 + _hearts_pop * 0.2)
	for currency: Price.Currency in _labels:
		_pop[currency] = maxf(_pop[currency] - delta * POP_SPEED, 0.0)
		_labels[currency].scale = Vector2.ONE * (1.0 + _pop[currency] * 0.25)


func _set_hearts(hearts: int, most: int) -> void:
	if hearts != _hearts_now and _hearts_most > 0 and Debug.on(&"squash"):
		_hearts_pop = 1.0
	_hearts_now = hearts
	_hearts_most = most
	_hearts.queue_redraw()


## One heart per two half hearts: full, half or empty, with a dark outline.
func _draw_hearts() -> void:
	for i in _hearts_most / 2:
		var at := Vector2(i * 52 + 22, 24)
		var left := _hearts_now - i * 2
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
