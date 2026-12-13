extends Node
## All money. Nothing else adds or spends coins, so balancing and saving have
## one place to look. Coins stand in for both currencies until the casino
## exists (see docs/game-design-scope.md: fake coins and real cash).
##
## Money is a float for now: it reaches about 10^308, which is plenty unless
## the economy spreadsheet says otherwise. Keep every use behind this API so
## the type can change later.

var coins := 0.0


func add(amount: float) -> void:
	assert(amount >= 0.0, "use spend() to take money away")
	coins += amount
	Events.coins_changed.emit(coins)


func can_afford(price: float) -> bool:
	return coins >= price


## Takes the price if there is enough; returns whether it did.
func spend(price: float) -> bool:
	if not can_afford(price):
		return false
	coins -= price
	Events.coins_changed.emit(coins)
	return true


func reset(starting := 0.0) -> void:
	coins = starting
	Events.coins_changed.emit(coins)


## "1,234" style text for the HUD.
static func format(amount: float) -> String:
	var whole := str(int(floor(amount)))
	var out := ""
	while whole.length() > 3:
		out = "," + whole.right(3) + out
		whole = whole.left(whole.length() - 3)
	return whole + out
