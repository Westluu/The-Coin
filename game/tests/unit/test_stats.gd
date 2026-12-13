extends UnitTest
## Stats.compute and Price.at_level against values worked out by hand.


func _effect(stat: Stat.Id, op: StatEffect.Op, per_level: float) -> StatEffect:
	var e := StatEffect.new()
	e.stat = stat
	e.op = op
	e.per_level = per_level
	return e


func _upgrade(id: StringName, effects: Array[StatEffect]) -> UpgradeDef:
	var u := UpgradeDef.new()
	u.id = id
	u.effects = effects
	return u


func _compute(levels: Dictionary[StringName, int], decorations: Array[StatEffect] = []) -> Dictionary[Stat.Id, float]:
	var base: Dictionary[Stat.Id, float] = {Stat.Id.MELT_TIME: 4.0, Stat.Id.HOPPER_CAPACITY: 30.0}
	var upgrades: Array[UpgradeDef] = [
		_upgrade(&"melt", [_effect(Stat.Id.MELT_TIME, StatEffect.Op.MULTIPLY, 0.5)]),
		_upgrade(&"hopper", [_effect(Stat.Id.HOPPER_CAPACITY, StatEffect.Op.ADD, 10.0)]),
		_upgrade(&"both", [
			_effect(Stat.Id.MELT_TIME, StatEffect.Op.ADD, 2.0),
			_effect(Stat.Id.HOPPER_CAPACITY, StatEffect.Op.MULTIPLY, 2.0),
		]),
	]
	return Stats.compute(base, levels, upgrades, decorations)


func test_level_zero_is_base() -> void:
	var s := _compute({})
	expect(is_equal_approx(s[Stat.Id.MELT_TIME], 4.0), "melt at level 0: %s" % s[Stat.Id.MELT_TIME])
	expect(is_equal_approx(s[Stat.Id.HOPPER_CAPACITY], 30.0), "hopper at level 0: %s" % s[Stat.Id.HOPPER_CAPACITY])


func test_level_one() -> void:
	# melt: (4 + 2) × 0.5 = 3.   hopper: (30 + 10) × 2 = 80.
	var s := _compute({&"melt": 1, &"hopper": 1, &"both": 1})
	expect(is_equal_approx(s[Stat.Id.MELT_TIME], 3.0), "melt at level 1: %s" % s[Stat.Id.MELT_TIME])
	expect(is_equal_approx(s[Stat.Id.HOPPER_CAPACITY], 80.0), "hopper at level 1: %s" % s[Stat.Id.HOPPER_CAPACITY])


func test_level_five() -> void:
	# melt: 4 × 0.5^5 = 0.125.   hopper: (30 + 50) × 2^2 = 320.
	var s := _compute({&"melt": 5})
	expect(is_equal_approx(s[Stat.Id.MELT_TIME], 0.125), "melt at level 5: %s" % s[Stat.Id.MELT_TIME])
	s = _compute({&"hopper": 5, &"both": 2})
	expect(is_equal_approx(s[Stat.Id.HOPPER_CAPACITY], 320.0), "hopper at level 5: %s" % s[Stat.Id.HOPPER_CAPACITY])


func test_decorations_apply_once() -> void:
	var s := _compute({}, [_effect(Stat.Id.HOPPER_CAPACITY, StatEffect.Op.ADD, 5.0)])
	expect(is_equal_approx(s[Stat.Id.HOPPER_CAPACITY], 35.0), "hopper with decoration: %s" % s[Stat.Id.HOPPER_CAPACITY])


func test_price_grows_per_level() -> void:
	var p := Price.of(Price.Currency.CASH, 100.0)
	var at := p.at_level(1.5, 3)
	expect(is_equal_approx(at.amount, 337.5), "100 × 1.5^3: %s" % at.amount)
	expect(at.currency == Price.Currency.CASH, "currency kept")
	expect(is_equal_approx(p.at_level(1.5, 0).amount, 100.0), "level 0 is the first price")


func test_rebuild_signals_only_changed_stats() -> void:
	var base: Dictionary[Stat.Id, float] = {Stat.Id.MELT_TIME: 4.0, Stat.Id.HOPPER_CAPACITY: 30.0}
	var upgrades: Array[UpgradeDef] = [
		_upgrade(&"hopper", [_effect(Stat.Id.HOPPER_CAPACITY, StatEffect.Op.ADD, 10.0)]),
	]
	var stats := Stats.new()
	stats.rebuild(base, {}, upgrades, [])
	var heard: Array[Stat.Id] = []
	stats.changed.connect(func(id: Stat.Id) -> void: heard.append(id))
	stats.rebuild(base, {&"hopper": 2}, upgrades, [])
	expect(heard == [Stat.Id.HOPPER_CAPACITY], "only HOPPER_CAPACITY changed: %s" % [heard])
	expect(is_equal_approx(stats.value(Stat.Id.HOPPER_CAPACITY), 50.0), "hopper is 50")
	expect(is_equal_approx(stats.value(Stat.Id.MELT_TIME), 4.0), "melt unchanged")
