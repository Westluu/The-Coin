extends UnitTest
## Wallet: the only code that moves money.

var state: RunState.WalletState
var wallet: Wallet


func before_each() -> void:
	if wallet:
		wallet.free()
	state = RunState.WalletState.new()
	state.coins = 50.0
	state.cash = 100.0
	wallet = Wallet.new()
	wallet.setup(state)


func after_all() -> void:
	wallet.free()

func test_spend_takes_the_price() -> void:
	expect(wallet.spend(Price.of(Price.Currency.CASH, 30.0)), "spend 30 of 100 cash")
	expect(is_equal_approx(state.cash, 70.0), "cash after: %s" % state.cash)


func test_spend_refuses_and_changes_nothing() -> void:
	var heard := []
	wallet.changed.connect(func(c: Price.Currency, a: float, d: float, src: StringName) -> void: heard.append([c, a, d, src]))
	expect(not wallet.spend(Price.of(Price.Currency.CASH, 100.01)), "spend more cash than held")
	expect(state.cash == 100.0 and state.coins == 50.0, "nothing changed")
	expect(heard.is_empty(), "no changed signal on a refused spend")


func test_coin_price_never_takes_cash() -> void:
	# 80 coins: we hold 100 cash but only 50 coins.
	expect(not wallet.spend(Price.of(Price.Currency.COINS, 80.0)), "80 coins refused with 50 coins")
	expect(state.cash == 100.0, "cash untouched: %s" % state.cash)
	expect(wallet.spend(Price.of(Price.Currency.COINS, 50.0)), "50 coins paid")
	expect(state.coins == 0.0 and state.cash == 100.0, "coins paid, cash untouched")


func test_add_and_signal() -> void:
	var heard := []
	wallet.changed.connect(func(c: Price.Currency, a: float, d: float, src: StringName) -> void: heard.append([c, a, d, src]))
	wallet.add(Price.Currency.COINS, 7.5, &"press")
	expect(is_equal_approx(state.coins, 57.5), "coins after add: %s" % state.coins)
	expect(heard == [[Price.Currency.COINS, 57.5, 7.5, &"press"]], "changed(COINS, 57.5, 7.5, press): %s" % [heard])


func test_lose_coin_pile_keeps_cash() -> void:
	wallet.lose_coin_pile()
	expect(state.coins == 0.0, "coins gone")
	expect(state.cash == 100.0, "cash kept: %s" % state.cash)
