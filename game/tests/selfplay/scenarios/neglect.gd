extends SelfPlayScenario
## Danger left alone: two bots wake by the tank and nobody defends it. Passes when the tank
## breaks, game over takes the coin pile and only that (cash stays), and play resumes with
## a full tank.

const START := 2.0

var _broke_at := -1.0
var _cash := 0.0
var _set := false


func start() -> void:
	seconds = START + 30.0
	Events.tank_broken.connect(func() -> void:
		if _broke_at < 0.0:
			_broke_at = time)


func step(_delta: float) -> void:
	var run := (world as Game).run
	if run == null or time < START or _set:
		return
	_set = true
	run.wallet.add(Price.Currency.COINS, 50.0, &"setup")
	_cash = run.wallet.amount(Price.Currency.CASH)
	for at: Vector3 in [Vector3(-2.5, 0, 2.5), Vector3(2.5, 0, 2.5)]:
		run.bots.spawn(Catalog.bot(&"rusted_bot"), at).timer = 0.5


func check() -> Array[String]:
	var out: Array[String] = []
	var run := (world as Game).run
	if _broke_at < 0.0:
		out.append("the tank never broke")
	if run.wallet.amount(Price.Currency.COINS) != 0.0:
		out.append("coins left after game over: %s" % run.wallet.amount(Price.Currency.COINS))
	if run.wallet.amount(Price.Currency.CASH) != _cash:
		out.append("cash changed: %s -> %s" % [_cash, run.wallet.amount(Price.Currency.CASH)])
	if run.flow.state != Flow.State.PLAYING or run.tank.hearts() != run.tank.most():
		out.append("not back to play with a full tank: %s, %d/%d" % [Flow.State.keys()[run.flow.state], run.tank.hearts(), run.tank.most()])
	return out


func summary() -> String:
	var run := (world as Game).run
	return "tank broke at +%.1f s; coins %s, cash %s, tank %d/%d" % [_broke_at - START, run.wallet.amount(Price.Currency.COINS),
		run.wallet.amount(Price.Currency.CASH), run.tank.hearts(), run.tank.most()]
