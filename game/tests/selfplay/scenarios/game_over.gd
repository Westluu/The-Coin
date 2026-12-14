extends SelfPlayScenario
## Game over costs the coin pile and the yard, nothing else (architecture section 5): with
## coins, cash, junk, loose scrap, a lot on the belt and scrap in the hopper, the tank takes
## hits until it breaks (the scenario stands in for the bots of step 3.2). Passes when Flow
## goes Playing -> TankBroken -> Playing, coins are 0, cash and the hopper are unchanged, the
## yard, the field and the belt are empty, the tank is full and the HUD shows it.

const START := 2.0

var _flow: Array[String] = []
var _cash := 0.0
var _hopper := 0
var _broke := false


func start() -> void:
	seconds = START + 6.0
	shot_times = [START + 1.5]
	Events.flow_changed.connect(func(_from: Flow.State, to: Flow.State) -> void: _flow.append(Flow.State.keys()[to]))


func step(_delta: float) -> void:
	var run := (world as Game).run
	if run == null or time < START:
		return
	if not _broke and time >= START + 0.5:
		_broke = true
		_cash = run.wallet.amount(Price.Currency.CASH)
		_hopper = run.machine.hopper_units()
		while not run.tank.is_broken():
			run.tank.hit(2)
		return
	if not _broke and run.wallet.amount(Price.Currency.COINS) == 0.0:
		var tin := Catalog.metal(&"tin")
		run.wallet.add(Price.Currency.COINS, 80.0, &"setup")
		run.yard.spawn(Catalog.junk(&"old_cog"), Vector3(2, 0, 2))
		run.scrap_field.place(Vector3(0, 0, 3), tin, 12)
		var c := run.conveyor.mouth.get_center()
		run.scrap_field.place(Vector3(c.x, 0, c.y), tin, 6)  # rides the belt
		run.machine.accept(tin, 10)                           # sits in the hopper (under a batch)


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
	if run.machine.hopper_units() != _hopper:
		out.append("hopper changed: %d -> %d" % [_hopper, run.machine.hopper_units()])
	if run.yard.count() + run.scrap_field.total_units() + run.conveyor.lot_count() > 0:
		out.append("yard not cleared: %d junk, %d scrap units, %d lots" % [run.yard.count(), run.scrap_field.total_units(), run.conveyor.lot_count()])
	if run.tank.hearts() != run.tank.most():
		out.append("tank at %d of %d" % [run.tank.hearts(), run.tank.most()])
	if run.hud.hearts_shown() != run.tank.most():
		out.append("HUD shows %d half hearts" % run.hud.hearts_shown())
	return out


func summary() -> String:
	var run := (world as Game).run
	return "flow %s; coins %s, cash %s, hopper %d, tank %d/%d" % [_flow, run.wallet.amount(Price.Currency.COINS),
		run.wallet.amount(Price.Currency.CASH), run.machine.hopper_units(), run.tank.hearts(), run.tank.most()]
