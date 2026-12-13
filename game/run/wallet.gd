class_name Wallet
extends Node
## All money. The only code that adds to or takes from RunState.wallet.

signal changed(currency: Price.Currency, amount: float)

var _state: RunState.WalletState


func setup(state: RunState.WalletState) -> void:
	_state = state


func amount(currency: Price.Currency) -> float:
	return _state.coins if currency == Price.Currency.COINS else _state.cash


func can_afford(price: Price) -> bool:
	return amount(price.currency) >= price.amount


## Takes the price and returns true, or changes nothing and returns false.
func spend(price: Price) -> bool:
	if not can_afford(price):
		return false
	_write(price.currency, amount(price.currency) - price.amount)
	return true


## `source` names who earned it (&"press", &"fence") for self-play's income report (step 1.4 adds the event).
func add(currency: Price.Currency, delta: float, _source: StringName) -> void:
	assert(delta >= 0.0, "add takes a positive amount; use spend to take money")
	_write(currency, amount(currency) + delta)


## Game over: the coin pile is lost, cash is safe.
func lose_coin_pile() -> void:
	_write(Price.Currency.COINS, 0.0)


func _write(currency: Price.Currency, value: float) -> void:
	if currency == Price.Currency.COINS:
		_state.coins = value
	else:
		_state.cash = value
	changed.emit(currency, value)
