extends SelfPlayScenario
## The whole loop, played by the auto-player for 3 game minutes: order, smash, sweep into the
## mouth, mint, cash out at the fence, and buy used junk with what the fence paid. Passes
## when a used-junk order was paid with fence cash, nothing came from cheats, the conveyor
## never stalled more than 10 s in a row, and the frame cost stayed in budget.

const START := 2.0
const BASELINE_P95_MS := 1.43  ## boot, step 1.4, M4 Mac
const ALLOWANCE_MS := 4.0
const MAX_STALL := 10.0

var _player: AutoPlayer
var _fence_cash := 0.0
var _spent_on_orders := 0.0
var _starting_cash := -1.0
var _paid_by_fence := 0
var _used_orders := 0
var _stall_start := -1.0
var _longest_stall := 0.0
var _frames: Array[float] = []
var _scrap_ticks: Array[float] = []
var _pushes: Array[float] = []
var _most_pieces := 0
var _most_moving := 0


func start() -> void:
	seconds = START + 180.0
	shot_times = [START + 60.0, START + 150.0]
	Events.fenced.connect(func(_coins: float, cash: float) -> void: _fence_cash += cash)
	Events.order_placed.connect(func(order: OrderDef) -> void:
		var run := (world as Game).run
		if order.id != &"used_junk":
			return
		_used_orders += 1
		# Paid with fence cash when the starting cash, less what earlier orders spent, couldn't cover it.
		if _starting_cash - _spent_on_orders < order.price.amount and _fence_cash > 0.0:
			_paid_by_fence += 1
		_spent_on_orders += order.price.amount)


func step(delta: float) -> void:
	var run := (world as Game).run
	if run == null or time < START:
		return
	if _player == null:
		_player = AutoPlayer.new(run)
		_starting_cash = run.wallet.amount(Price.Currency.CASH)
	_player.tick(delta)
	_scrap_ticks.append(run.scrap_field.last_tick_usec / 1000.0)
	if Input.is_action_pressed("sweep"):
		_pushes.append(run.scrap_field.last_push_usec / 1000.0)
	_most_pieces = maxi(_most_pieces, run.scrap_field.piece_count())
	_most_moving = maxi(_most_moving, run.scrap_field.moving_count())
	if run.conveyor.stalled:
		if _stall_start < 0.0:
			_stall_start = time
		_longest_stall = maxf(_longest_stall, time - _stall_start)
	else:
		_stall_start = -1.0


func frame(ms: float) -> void:
	if time >= START:
		_frames.append(ms)


func check() -> Array[String]:
	var out: Array[String] = []
	if _paid_by_fence == 0:
		out.append("no used-junk order was paid with fence cash (%d used-junk orders, fence paid $%s)" % [_used_orders, _fence_cash])
	if SelfPlay.income.has(&"cheat"):
		out.append("income came from cheats: %s" % SelfPlay.income[&"cheat"])
	if _longest_stall > MAX_STALL:
		out.append("the conveyor stalled for %.1f s in a row" % _longest_stall)
	if _frames.size() < 60:
		out.append("only %d frames measured; was the window hidden?" % _frames.size())
	elif percentile(_frames, 0.95) > BASELINE_P95_MS + ALLOWANCE_MS:
		out.append("frame cost p95 %.2f ms is over %.2f ms" % [percentile(_frames, 0.95), BASELINE_P95_MS + ALLOWANCE_MS])
	return out


func summary() -> String:
	var run := (world as Game).run
	return "%d used-junk orders, %d paid by the fence; fence paid $%s; longest stall %.1f s; coins %s cash %s; frame p95 %.2f ms; scrap tick p95 %.3f ms, push p95 %.3f ms, most pieces %d, most moving %d; income %s" % [
		_used_orders, _paid_by_fence, _fence_cash, _longest_stall, run.wallet.amount(Price.Currency.COINS),
		run.wallet.amount(Price.Currency.CASH), percentile(_frames, 0.95), percentile(_scrap_ticks, 0.95),
		percentile(_pushes, 0.95), _most_pieces, _most_moving, SelfPlay.income]
