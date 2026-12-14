extends UnitTest
## Orders: seeded contents, the rusted heap's recharge, refusals that change nothing.

var flow: Flow
var wallet: Wallet
var yard: Yard
var orders: Orders
var state: RunState
var rng: RandomNumberGenerator
var heap: OrderDef
var crate: OrderDef


func before_each() -> void:
	after_all()
	state = RunState.new()
	state.wallet.cash = 20.0
	flow = Flow.new()
	flow.state = Flow.State.PLAYING
	wallet = Wallet.new()
	wallet.setup(state.wallet)
	yard = Yard.new()
	rng = RandomNumberGenerator.new()
	rng.seed = 3
	orders = Orders.new()
	orders.setup(state.orders, wallet, yard, flow, rng)
	heap = _order(&"heap", 0.0, 20.0)
	crate = _order(&"crate", 50.0, 0.0)


func after_all() -> void:
	for n: Node in [flow, wallet, yard, orders]:
		if is_instance_valid(n):
			n.free()


func _order(id: StringName, cash: float, recharge: float) -> OrderDef:
	var d := OrderDef.new()
	d.id = id
	d.price = Price.of(Price.Currency.CASH, cash)
	d.recharge = recharge
	d.junk_count = Vector2i(3, 6)
	for kind_id: StringName in [&"a", &"b", &"c"]:
		var kind := JunkDef.new()
		kind.id = kind_id
		var line := WeightedJunk.new()
		line.junk = kind
		d.junk.append(line)
	return d


func _contents() -> Array:
	var out := []
	for j in yard.pieces():
		out.append([j.def.id, j.position.snappedf(0.001)])
	return out


func test_same_seed_same_contents() -> void:
	orders.order(heap)
	var first := _contents()
	before_each()
	orders.order(heap)
	expect(first.size() >= 3 and first.size() <= 6, "count in range: %d" % first.size())
	expect(_contents() == first, "seed 3 twice gives the same delivery")


func test_rusted_heap_refuses_while_recharging() -> void:
	expect(orders.order(heap), "first heap ordered")
	var count := yard.count()
	expect(not orders.order(heap), "second heap refused while recharging")
	expect(yard.count() == count, "no second delivery")
	for i in 20 * 60:
		orders.tick(1.0 / 60.0)
	expect(orders.order(heap), "ordered again after 20 s")


func test_unaffordable_order_changes_nothing() -> void:
	var before := state.to_dict()
	expect(not orders.order(crate), "50 cash refused with 20")
	expect(yard.count() == 0, "nothing delivered")
	expect(state.to_dict() == before, "state unchanged")


func test_refused_outside_playing() -> void:
	flow.state = Flow.State.BOSS_INTRO
	expect(not orders.order(heap), "no orders in BossIntro")
	expect(yard.count() == 0, "nothing delivered")


func test_paid_order_spends_cash() -> void:
	var cheap := _order(&"cheap", 15.0, 0.0)
	expect(orders.order(cheap), "15 of 20 cash")
	expect(is_equal_approx(state.wallet.cash, 5.0), "cash left: %s" % state.wallet.cash)


func _with_bots(d: OrderDef, chance: float) -> OrderDef:
	var line := WeightedBot.new()
	line.bot = Catalog.bot(&"rusted_bot").duplicate()
	line.bot.model = null
	d.bots = [line]
	d.bot_chance = chance
	return d


func test_same_seed_same_bots() -> void:
	var bots := Bots.new()
	var stats := Stats.new()
	var base: Dictionary[Stat.Id, float] = {Stat.Id.TANK_HEARTS: 3.0}
	stats.rebuild(base, {}, [], [])
	var tank := Tank.new()
	tank.setup(RunState.TankState.new(), stats)
	bots.setup(rng, tank)
	orders.setup(state.orders, wallet, yard, flow, rng, bots)
	_with_bots(heap, 1.0)
	orders.order(heap)
	var first := bots.pieces().map(func(b: Bot) -> Array: return [b.def.id, b.position.snappedf(0.001), snappedf(b.timer, 0.001)])
	expect(first.size() == 1, "chance 1 brings one bot: %d" % first.size())
	for n in bots.get_children():
		n.free()
	rng.seed = 3
	state.orders.cooldowns.clear()
	for n in yard.get_children():
		n.free()
	orders.order(heap)
	var again := bots.pieces().map(func(b: Bot) -> Array: return [b.def.id, b.position.snappedf(0.001), snappedf(b.timer, 0.001)])
	expect(again == first, "seed 3 twice gives the same bot: %s vs %s" % [first, again])
	bots.free()
	tank.free()


func test_no_bot_table_keeps_the_junk_roll() -> void:
	orders.order(heap)
	var plain := _contents()
	before_each()
	_with_bots(heap, 0.0)
	orders.order(heap)
	expect(_contents() == plain, "a bot table at chance 0 doesn't change the junk")


func test_a_bot_table_doesnt_shift_the_next_delivery() -> void:
	orders.order(_order(&"a", 0.0, 0.0))
	orders.order(_order(&"b", 0.0, 0.0))
	var plain := _contents()
	before_each()
	orders.order(_with_bots(_order(&"a", 0.0, 0.0), 0.0))
	orders.order(_with_bots(_order(&"b", 0.0, 0.0), 0.0))
	expect(_contents() == plain, "two deliveries in a row land the same with or without a bot table")


func test_used_junk_brings_both_bot_kinds() -> void:
	var used := Catalog.order(&"used_junk")
	var kinds := used.bots.map(func(line: WeightedBot) -> StringName: return line.bot.id)
	expect(&"wander_bot" in kinds and &"rusted_bot" in kinds, "used junk's bots: %s" % [kinds])
	expect(used.bot_chance > 0.0, "with a chance: %s" % used.bot_chance)
