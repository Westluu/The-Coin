class_name Hud
extends CanvasLayer
## Coins and cash in the top right. Shows what Events.money_changed reports; Run gives it
## the wallet once so it starts right. A gain makes the number pop.

const POP_SPEED := 5.0

var _labels: Dictionary[Price.Currency, Label] = {}
var _pop: Dictionary[Price.Currency, float] = {Price.Currency.COINS: 0.0, Price.Currency.CASH: 0.0}

@onready var _coins: Label = %Coins
@onready var _cash: Label = %Cash


func _ready() -> void:
	_labels = {Price.Currency.COINS: _coins, Price.Currency.CASH: _cash}
	Events.money_changed.connect(_on_money_changed)


func setup(wallet: Wallet) -> void:
	for currency: Price.Currency in _labels:
		_show(currency, wallet.amount(currency))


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
	for currency: Price.Currency in _labels:
		_pop[currency] = maxf(_pop[currency] - delta * POP_SPEED, 0.0)
		_labels[currency].scale = Vector2.ONE * (1.0 + _pop[currency] * 0.25)
