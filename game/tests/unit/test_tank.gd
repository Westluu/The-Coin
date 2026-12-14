extends UnitTest
## The tank's hearts: hits take half hearts, it breaks once at 0, repair fills it.

var tank: Tank
var state: RunState.TankState


func before_each() -> void:
	after_all()
	state = RunState.TankState.new()
	var stats := Stats.new()
	var base: Dictionary[Stat.Id, float] = {Stat.Id.TANK_HEARTS: 3.0}
	stats.rebuild(base, {}, [], [])
	tank = Tank.new()
	tank.setup(state, stats)


func after_all() -> void:
	if is_instance_valid(tank):
		tank.free()


func test_starts_full() -> void:
	expect(tank.hearts() == 6 and tank.most() == 6, "3 hearts = 6 half hearts: %d of %d" % [tank.hearts(), tank.most()])


func test_hits_take_half_hearts_and_break_once() -> void:
	var breaks := [0]
	tank.broken.connect(func() -> void: breaks[0] += 1)
	expect(not tank.hit(1), "a half heart doesn't break it")
	expect(not tank.hit(2), "nor a whole one more")
	expect(tank.hearts() == 3, "3 half hearts left: %d" % tank.hearts())
	expect(tank.hit(5), "the hit that empties it breaks it")
	expect(tank.hearts() == 0 and tank.is_broken(), "broken at 0")
	expect(not tank.hit(1), "a broken tank takes no more hits")
	expect(breaks[0] == 1, "broken sent once: %d" % breaks[0])


func test_repair_free_fills_it() -> void:
	tank.hit(6)
	tank.repair_free()
	expect(tank.hearts() == 6 and not tank.is_broken(), "full again")


func test_loaded_hearts_never_exceed_the_most() -> void:
	var loaded := RunState.TankState.new()
	loaded.hearts = 99
	var stats := Stats.new()
	var base: Dictionary[Stat.Id, float] = {Stat.Id.TANK_HEARTS: 3.0}
	stats.rebuild(base, {}, [], [])
	var t := Tank.new()
	t.setup(loaded, stats)
	expect(t.hearts() == 6, "capped at 6: %d" % t.hearts())
	t.free()


func test_a_loaded_tank_keeps_its_hearts() -> void:
	var loaded := RunState.TankState.new()
	loaded.hearts = 2
	var stats := Stats.new()
	var base: Dictionary[Stat.Id, float] = {Stat.Id.TANK_HEARTS: 3.0}
	stats.rebuild(base, {}, [], [])
	var t := Tank.new()
	t.setup(loaded, stats)
	expect(t.hearts() == 2, "a save with 2 half hearts loads with 2: %d" % t.hearts())
	t.free()
