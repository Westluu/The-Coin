extends SelfPlayScenario
## Money end to end: with no cash, used junk is refused; a cheat adds 100 cash through the
## wallet; then the order goes through; the HUD reads what the wallet holds; and income by
## source records the cheat.

const START := 2.0

var _refused_when_broke := false
var _ordered_after_cheat := false
var _hud_matched := false
var _hud_text := ""
var _done := false
var _hud_at_start := ""
var _cash_at_start := 0.0


func start() -> void:
	seconds = START + 1.5
	shot_times = [START + 1.0]


func step(_delta: float) -> void:
	var run := (world as Game).run
	if run == null or time < START or _done:
		return
	_done = true
	_hud_at_start = run.hud.label_text(Price.Currency.CASH)
	_cash_at_start = run.wallet.amount(Price.Currency.CASH)
	var used := Catalog.order(&"used_junk")
	run.wallet.spend(Price.of(Price.Currency.CASH, run.wallet.amount(Price.Currency.CASH)), &"setup")
	_refused_when_broke = not run.orders.order(used) and run.yard.count() == 0
	Debug.add_money(Price.Currency.CASH, 100.0)
	_ordered_after_cheat = run.orders.order(used) and run.yard.count() > 0


func check() -> Array[String]:
	var out: Array[String] = []
	var run := (world as Game).run
	_hud_text = run.hud.label_text(Price.Currency.CASH)
	var cash := run.wallet.amount(Price.Currency.CASH)
	if not _refused_when_broke:
		out.append("used junk was not refused with 0 cash")
	if not _ordered_after_cheat:
		out.append("used junk was refused after the cheat added 100 cash")
	if _hud_text != "$" + Money.format(cash):
		out.append("HUD shows %s, wallet holds $%s" % [_hud_text, Money.format(cash)])
	if _hud_at_start != "$" + Money.format(_cash_at_start):
		out.append("before any money moved the HUD showed %s, the wallet held $%s" % [_hud_at_start, Money.format(_cash_at_start)])
	if SelfPlay.income.get(&"cheat", 0.0) != 100.0:
		out.append("income by source has cheat: %s, expected 100" % SelfPlay.income.get(&"cheat", 0.0))
	return out


func summary() -> String:
	return "HUD cash %s; income %s" % [_hud_text, SelfPlay.income]
