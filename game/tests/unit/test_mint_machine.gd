extends UnitTest
## The mint machine: what a batch pays, which metal melts first, the hopper's limit, and
## starting early.

var machine: MintMachine
var wallet: Wallet
var state: RunState
var tin: MetalDef
var copper: MetalDef


func before_each() -> void:
	after_all()
	state = RunState.new()
	wallet = Wallet.new()
	wallet.setup(state.wallet)
	var stats := Stats.new()
	var base: Dictionary[Stat.Id, float] = {
		Stat.Id.MELT_TIME: 2.0, Stat.Id.BATCH_SIZE: 40.0, Stat.Id.HOPPER_CAPACITY: 60.0, Stat.Id.COIN_YIELD: 1.5,
	}
	stats.rebuild(base, {}, [], [])
	machine = MintMachine.new()
	machine.setup(state.machine, stats, wallet)
	tin = Catalog.metal(&"tin")
	copper = Catalog.metal(&"copper")


func after_all() -> void:
	for n: Node in [machine, wallet]:
		if is_instance_valid(n):
			n.free()


func _run(seconds: float) -> void:
	for i in int(round(seconds * 60)):
		machine.tick(1.0 / 60.0)


func test_mixed_batch_pays_each_metal() -> void:
	expect(machine.accept(tin, 30) == 30 and machine.accept(copper, 10) == 10, "both accepted")
	var stamps: Array[float] = []
	machine.stamped.connect(func(_b: Dictionary[StringName, int], coins: float) -> void: stamps.append(coins))
	_run(2.1)
	var expected := (30 * tin.coin_value + 10 * copper.coin_value) * 1.5
	expect(stamps.size() == 1 and is_equal_approx(stamps[0], expected), "one stamp of %s: %s" % [expected, stamps])
	expect(is_equal_approx(state.wallet.coins, expected), "wallet has %s: %s" % [expected, state.wallet.coins])


func test_nothing_paid_before_the_melt_is_done() -> void:
	machine.accept(tin, 40)
	_run(1.9)
	expect(state.wallet.coins == 0.0, "still melting at 1.9 s: %s coins" % state.wallet.coins)
	expect(machine.is_melting(), "melting")


func test_batch_takes_the_cheapest_metal_first() -> void:
	machine.accept(copper, 30)
	machine.accept(tin, 30)
	_run(1.0 / 60.0)
	expect(state.machine.batch == {&"tin": 30, &"copper": 10}, "all 30 tin, then 10 copper: %s" % state.machine.batch)
	expect(state.machine.hopper == {&"copper": 20}, "20 copper left in the hopper: %s" % state.machine.hopper)


func test_accept_stops_at_the_hopper_capacity() -> void:
	expect(machine.accept(tin, 50) == 50, "50 of 60")
	expect(machine.accept(tin, 25) == 10, "only 10 more fit")
	expect(machine.accept(copper, 5) == 0, "a full hopper takes nothing")
	expect(machine.hopper_units() == 60, "hopper holds 60: %d" % machine.hopper_units())


func test_start_early_with_an_empty_hopper_does_nothing() -> void:
	machine.start_early()
	_run(0.1)
	expect(not machine.is_melting() and state.wallet.coins == 0.0, "nothing melts")


func test_start_early_melts_a_part_batch() -> void:
	machine.accept(tin, 5)
	_run(0.5)
	expect(not machine.is_melting(), "5 of 40 waits for a full batch")
	machine.start_early()
	_run(2.1)
	expect(is_equal_approx(state.wallet.coins, 5 * tin.coin_value * 1.5), "5 tin stamped: %s" % state.wallet.coins)


func test_stamped_coins_count_as_press_income() -> void:
	var sources: Array[StringName] = []
	wallet.changed.connect(func(_c: Price.Currency, _a: float, _d: float, source: StringName) -> void: sources.append(source))
	machine.accept(tin, 40)
	_run(2.1)
	expect(sources == [&"press"], "credited as press: %s" % [sources])


func test_hopper_holds_at_least_one_batch() -> void:
	var stats := Stats.new()
	var base: Dictionary[Stat.Id, float] = {
		Stat.Id.MELT_TIME: 2.0, Stat.Id.BATCH_SIZE: 50.0, Stat.Id.HOPPER_CAPACITY: 30.0, Stat.Id.COIN_YIELD: 1.0,
	}
	stats.rebuild(base, {}, [], [])
	machine.setup(state.machine, stats, wallet)
	expect(machine.accept(tin, 60) == 50, "a 30 hopper still takes a 50 batch: took less")
	_run(1.0 / 60.0)
	expect(machine.is_melting(), "and the batch starts by itself")


func test_a_tap_starts_only_one_early_batch() -> void:
	machine.accept(tin, 5)
	machine.start_early()
	_run(2.1)  # the 5 melt and stamp
	machine.accept(tin, 5)
	_run(0.5)
	expect(not machine.is_melting(), "the next 5 wait for a full batch: the tap was used up")
