extends SelfPlayScenario
## The pacing report: the auto-player plays from a fresh start, and the time of each first
## (first coins, first cash, first order paid with earned cash) is printed and compared with
## tests/selfplay/pacing_targets.tres. Fails when a first misses its target by more than the margin.
## Later milestones add firsts (first upgrade, the robot vacuum, the goal).

const START := 2.0
const TARGETS: PacingTargets = preload("res://tests/selfplay/pacing_targets.tres")

var _player: AutoPlayer
var _began := -1.0
var _firsts: Dictionary[StringName, float] = {}
var _starting_cash := 0.0
var _spent := 0.0


func start() -> void:
	seconds = START + 150.0
	Events.money_changed.connect(func(currency: Price.Currency, _a: float, delta: float, source: StringName) -> void:
		if delta <= 0.0 or _began < 0.0:
			return
		if currency == Price.Currency.COINS and source == &"press":
			_first(&"first_coins")
		elif currency == Price.Currency.CASH and source == &"fence":
			_first(&"first_cash"))
	# An order paid with earned cash: one the starting cash, less what was spent before,
	# couldn't have covered.
	Events.tank_broken.connect(func() -> void:
		if _began >= 0.0:
			_first(&"first_game_over"))
	Events.order_placed.connect(func(order: OrderDef) -> void:
		if order.price.amount <= 0.0 or _began < 0.0:
			return
		if _starting_cash - _spent < order.price.amount:
			_first(&"first_earned_order")
		_spent += order.price.amount)


func step(delta: float) -> void:
	var run := (world as Game).run
	if run == null or time < START:
		return
	if _player == null:
		_player = AutoPlayer.new(run)
		_began = time
		_starting_cash = run.wallet.amount(Price.Currency.CASH)
	_player.tick(delta)


func _first(name: StringName) -> void:
	if not _firsts.has(name):
		_firsts[name] = time - _began


func check() -> Array[String]:
	var out: Array[String] = []
	for name: StringName in TARGETS.targets:
		var target := TARGETS.targets[name]
		var limit := target * (1.0 + TARGETS.margin)
		if not _firsts.has(name):
			out.append("%s never happened (target %.0f s)" % [name, target])
		elif _firsts[name] > limit:
			out.append("%s at %.1f s, target %.0f s (+%d%% allowed)" % [name, _firsts[name], target, int(TARGETS.margin * 100)])
	return out


func summary() -> String:
	var parts: Array[String] = []
	if _firsts.has(&"first_game_over"):
		parts.append("first game over %.1f s" % _firsts[&"first_game_over"])
	for name: StringName in TARGETS.targets:
		parts.append("%s %s (target %.0f s)" % [name, ("%.1f s" % _firsts[name]) if _firsts.has(name) else "never", TARGETS.targets[name]])
	return "; ".join(parts)
