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
		orders._physics_process(1.0 / 60.0)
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
