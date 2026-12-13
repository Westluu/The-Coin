class_name Price
extends Resource
## An amount in one currency. Only Wallet adds or subtracts money.

enum Currency { COINS, CASH }

@export var currency := Currency.COINS
@export var amount := 0.0


static func of(currency_: Currency, amount_: float) -> Price:
	var p := Price.new()
	p.currency = currency_
	p.amount = amount_
	return p


## The price after `level` purchases: amount × growth ^ level.
func at_level(growth: float, level: int) -> Price:
	return Price.of(currency, amount * pow(growth, level))
