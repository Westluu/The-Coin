extends UnitTest
## The coin pile's growth curve and how a batch's pickups are shared between metals.


func test_pile_grows_one_to_one_then_slower_and_caps() -> void:
	expect(CoinPile.coins_shown(0) == 0 and CoinPile.coins_shown(7) == 7 and CoinPile.coins_shown(40) == 40, "one each up to 40")
	var last := 40
	for coins: float in [41.0, 80.0, 500.0, 10000.0, 1e9]:
		var n := CoinPile.coins_shown(coins)
		expect(n >= last, "never shrinks as coins grow: %s -> %d" % [coins, n])
		last = n
	expect(CoinPile.coins_shown(1e12) == CoinPile.STACKS * CoinPile.STACK_HEIGHT, "capped at the stacks' room")


func _total(counts: Dictionary[StringName, int]) -> int:
	var sum := 0
	for id in counts:
		sum += counts[id]
	return sum


func test_pickups_never_more_than_the_cap() -> void:
	for raw: Dictionary in [{&"a": 1, &"b": 119}, {&"a": 3, &"b": 3, &"c": 114}, {&"tin": 500}]:
		var batch: Dictionary[StringName, int] = {}
		batch.assign(raw)
		var counts := CoinPile.pickup_counts(batch, 60)
		expect(_total(counts) <= 60, "%s launches %d" % [batch, _total(counts)])


func test_every_metal_gets_a_pickup() -> void:
	var counts := CoinPile.pickup_counts({&"tin": 500, &"gold": 1}, 60)
	expect(counts.get(&"gold", 0) >= 1, "gold shows: %s" % counts)
	expect(_total(counts) == 60, "still 60 in all: %s" % counts)


func test_small_batch_is_one_pickup_per_unit() -> void:
	var counts := CoinPile.pickup_counts({&"tin": 12, &"copper": 8}, 60)
	expect(counts == {&"tin": 12, &"copper": 8}, "one per unit: %s" % counts)
