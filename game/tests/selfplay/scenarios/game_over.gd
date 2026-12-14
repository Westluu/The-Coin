extends SelfPlayScenario
## Game over costs the coin pile and the yard, nothing else (architecture section 5): with
## coins, cash, junk, loose scrap, a lot on the belt and scrap in the hopper, the tank takes
## hits until it breaks (standing in for bots), with a batch melting and the rusted heap
## recharging. Passes when Flow goes Playing -> TankBroken -> Playing after about 3 s with the
## tank at 0 the whole time, coins are 0, cash, the hopper, the batch and the heap's cooldown
## are kept, the yard, the field and the belt are empty, and the tank and HUD read full.

const START := 2.0

var _flow: Array[String] = []
var _cash := 0.0
var _hopper := 0
var _broke := false
var _batch := {}
var _cooldown := 0.0
var _broken_at := -1.0
var _back_at := -1.0
var _hearts_while_broken: Array[int] = []


func start() -> void:
	seconds = START + 6.0
	shot_times = [START + 1.5]
	Events.flow_changed.connect(func(_from: Flow.State, to: Flow.State) -> void:
		_flow.append(Flow.State.keys()[to])
		if to == Flow.State.TANK_BROKEN:
			_broken_at = time
		elif to == Flow.State.PLAYING and _broken_at >= 0.0:
			_back_at = time)


func step(_delta: float) -> void:
	var run := (world as Game).run
	if run == null or time < START:
		return
	if run.flow.state == Flow.State.TANK_BROKEN:
		_hearts_while_broken.append(run.tank.hearts())
	if not _broke and time >= START + 0.5:
		_broke = true
		_cash = run.wallet.amount(Price.Currency.CASH)
		_hopper = run.machine.hopper_units()
		_batch = run.state.machine.batch.duplicate()
		_cooldown = run.orders.cooldown(Catalog.order(&"rusted_heap"))
		while not run.tank.is_broken():
			run.tank.hit(2)
		return
	if not _broke and run.wallet.amount(Price.Currency.COINS) == 0.0:
		var tin := Catalog.metal(&"tin")
		run.wallet.add(Price.Currency.COINS, 80.0, &"setup")
		run.yard.spawn(Catalog.junk(&"old_cog"), Vector3(2, 0, 2))
		run.bots.spawn(Catalog.bot(&"rusted_bot"), Vector3(-3, 0, 3))
		run.scrap_field.place(Vector3(0, 0, 3), tin, 12)
		var c := run.conveyor.mouth.get_center()
		run.scrap_field.place(Vector3(c.x, 0, c.y), tin, 6)  # rides the belt
		run.machine.accept(tin, 10)                           # sits in the hopper (under a batch)
		run.state.machine.batch = {&"tin": 20}                # and a batch is melting
		run.state.machine.melt_left = 60.0
		run.orders.order(Catalog.order(&"rusted_heap"))       # the heap starts recharging
		run.yard.clear()                                      # (its delivery isn't the point)


func check() -> Array[String]:
	var out: Array[String] = []
	var run := (world as Game).run
	var tail := _flow.slice(_flow.find("TANK_BROKEN") - 1) if _flow.has("TANK_BROKEN") else []
	if tail != ["PLAYING", "TANK_BROKEN", "PLAYING"]:
		out.append("flow went %s" % [_flow])
	if run.wallet.amount(Price.Currency.COINS) != 0.0:
		out.append("coins left: %s" % run.wallet.amount(Price.Currency.COINS))
	if run.wallet.amount(Price.Currency.CASH) != _cash:
		out.append("cash changed: %s -> %s" % [_cash, run.wallet.amount(Price.Currency.CASH)])
	if _back_at < 0.0 or absf((_back_at - _broken_at) - Run.BROKEN_SECONDS) > 0.1:
		out.append("game over lasted %.2f s, expected %.1f s" % [_back_at - _broken_at, Run.BROKEN_SECONDS])
	if _hearts_while_broken.is_empty() or _hearts_while_broken.max() != 0:
		out.append("the tank was repaired during game over: %s" % [_hearts_while_broken.slice(0, 5)])
	if run.state.machine.batch != _batch:
		out.append("the melting batch changed: %s -> %s" % [_batch, run.state.machine.batch])
	var cooldown := run.orders.cooldown(Catalog.order(&"rusted_heap"))
	if _cooldown <= 0.0 or absf((_cooldown - cooldown) - (time - (START + 0.5))) > 0.1:
		out.append("the heap's cooldown wasn't kept: %.2f then %.2f" % [_cooldown, cooldown])
	if run.machine.hopper_units() != _hopper:
		out.append("hopper changed: %d -> %d" % [_hopper, run.machine.hopper_units()])
	if run.yard.count() + run.bots.pieces().size() + run.scrap_field.total_units() + run.conveyor.lot_count() > 0:
		out.append("yard not cleared: %d junk, %d bots, %d scrap units, %d lots" % [run.yard.count(), run.bots.pieces().size(), run.scrap_field.total_units(), run.conveyor.lot_count()])
	if run.tank.hearts() != run.tank.most():
		out.append("tank at %d of %d" % [run.tank.hearts(), run.tank.most()])
	if run.hud.hearts_shown() != run.tank.most():
		out.append("HUD shows %d half hearts" % run.hud.hearts_shown())
	return out


func summary() -> String:
	var run := (world as Game).run
	return "flow %s; coins %s, cash %s, hopper %d, tank %d/%d" % [_flow, run.wallet.amount(Price.Currency.COINS),
		run.wallet.amount(Price.Currency.CASH), run.machine.hopper_units(), run.tank.hearts(), run.tank.most()]
