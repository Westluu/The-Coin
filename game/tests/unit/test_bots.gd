extends UnitTest
## Bots: they sleep for their rolled time, go for the tank, warn for at least 0.5 s before
## every hit, and break after their hits. The validator refuses a too-short warning.

const Validator := preload("res://tools/validate_data.gd")

var bots: Bots
var tank: Tank
var def: BotDef
var rng: RandomNumberGenerator


func before_each() -> void:
	after_all()
	var stats := Stats.new()
	var base: Dictionary[Stat.Id, float] = {Stat.Id.TANK_HEARTS: 3.0}
	stats.rebuild(base, {}, [], [])
	tank = Tank.new()
	tank.setup(RunState.TankState.new(), stats)
	bots = Bots.new()
	rng = RandomNumberGenerator.new()
	rng.seed = 2
	bots.setup(rng, tank)
	# Bots read the tank's world position and turn to face it, so both live in the tree.
	var root := (Engine.get_main_loop() as SceneTree).root
	root.add_child(tank)
	root.add_child(bots)
	def = Catalog.bot(&"rusted_bot").duplicate()
	def.model = null


func after_all() -> void:
	for n: Node in [bots, tank]:
		if is_instance_valid(n):
			n.free()


## Ticks for `seconds`; the tank stands at the origin.
func _run(seconds: float) -> void:
	for i in int(round(seconds * 60)):
		bots.tick(1.0 / 60.0)


func test_sleeps_for_its_rolled_time() -> void:
	var bot := bots.spawn(def, Vector3(4, 0, 0))
	var sleep := bot.timer
	expect(sleep >= def.wake_time.x and sleep <= def.wake_time.y, "wake time %s in %s" % [sleep, def.wake_time])
	_run(sleep - 0.1)
	expect(bot.is_asleep(), "still asleep just before")
	_run(0.2)
	expect(not bot.is_asleep(), "awake just after")


func test_reaches_the_tank_and_warns_before_every_hit() -> void:
	var bot := bots.spawn(def, Vector3(3, 0, 0))
	var warned_at: Array[float] = []
	var hit_at: Array[float] = []
	var t := [0.0]
	bot.warned.connect(func(_b: Bot) -> void: warned_at.append(t[0]))
	tank.was_hit.connect(func(_h: int, _m: int) -> void: hit_at.append(t[0]))
	for i in int(40 * 60):
		bots.tick(1.0 / 60.0)
		t[0] += 1.0 / 60.0
	expect(hit_at.size() >= 2, "it hit the tank more than once: %d" % hit_at.size())
	for k in hit_at.size():
		expect(k < warned_at.size() and hit_at[k] - warned_at[k] >= AttackPart.MIN_WINDUP - 0.001,
			"hit %d came %.2f s after its warning" % [k, hit_at[k] - warned_at[k] if k < warned_at.size() else -1.0])
	expect(tank.hearts() == tank.most() - hit_at.size() * def.attack.damage, "one half heart per hit: %d left" % tank.hearts())


func test_breaks_after_its_hits() -> void:
	var bot := bots.spawn(def, Vector3(3, 0, 0))
	expect(not bot.hit(1), "first of 2 hits")
	expect(bot.hit(1), "second breaks it")
	expect(bot.was_asleep_when_broken, "broken while asleep")
	expect(not bot.hit(1), "a broken bot takes no more")


func test_validator_refuses_a_short_windup() -> void:
	var problems := " | ".join(Validator.check("res://tests/unit/fixtures/short_windup"))
	expect(problems.contains("winds up for 0.3s"), problems)


func test_a_sleeping_bot_pays_its_bonus() -> void:
	var asleep := bots.spawn(def, Vector3(3, 0, 0))
	asleep.hit(2)
	expect(asleep.scrap_units() == def.scrap_units * def.asleep_bonus, "asleep: %d" % asleep.scrap_units())
	var awake := bots.spawn(def, Vector3(-3, 0, 0))
	awake.timer = 0.0
	_run(1.0)
	awake.hit(2)
	expect(awake.scrap_units() == def.scrap_units, "awake: %d" % awake.scrap_units())


func test_wake_time_comes_from_the_run_rng() -> void:
	var timers: Array[float] = []
	for k in 2:
		var r := RandomNumberGenerator.new()
		r.seed = 11
		var b2 := Bots.new()
		b2.setup(r, tank)
		timers.append(b2.spawn(def, Vector3(5, 0, 0)).timer)
		b2.free()
	expect(timers[0] == timers[1], "the same seed rolls the same wake time: %s" % [timers])


func test_it_recovers_between_hits() -> void:
	var bot := bots.spawn(def, Vector3(1.6, 0, 0))
	bot.timer = 0.0
	var hit_at: Array[float] = []
	var t := [0.0]
	tank.was_hit.connect(func(_h: int, _m: int) -> void: hit_at.append(t[0]))
	for i in int(8 * 60):
		bots.tick(1.0 / 60.0)
		t[0] += 1.0 / 60.0
	expect(hit_at.size() >= 2, "two hits: %d" % hit_at.size())
	if hit_at.size() >= 2:
		var between := hit_at[1] - hit_at[0]
		expect(between >= def.attack.windup + def.attack.recover - 0.05, "hits %.2f s apart, at least wind-up + recover" % between)


func test_bots_delivered_together_push_apart() -> void:
	var a := bots.spawn(def, Vector3(4, 0, 0))
	var b := bots.spawn(def, Vector3(4, 0, 0))
	_run(0.5)
	expect(a.position.distance_to(b.position) >= Bots.PERSONAL_SPACE - 0.05, "%.2f apart" % a.position.distance_to(b.position))


func test_a_lid_blocks_exactly_one_hit() -> void:
	var lidded: BotDef = Catalog.bot(&"wander_bot").duplicate()
	lidded.model = null
	var bot := bots.spawn(lidded, Vector3(3, 0, 0))
	expect(not bot.hit(1), "the first hit only knocks the lid off")
	expect(bot.hits_left == lidded.hits, "and takes nothing: %d" % bot.hits_left)
	expect(not bot.hit(1), "the second lands")
	expect(bot.hits_left == lidded.hits - 1, "one hit taken: %d" % bot.hits_left)
	expect(bot.hit(1), "the third breaks it")


func test_hopping_arrives_in_its_expected_time() -> void:
	var hopper: BotDef = Catalog.bot(&"wander_bot").duplicate()
	hopper.model = null
	var bot := bots.spawn(hopper, Vector3(4, 0, 0))
	bot.timer = 0.0
	var goal_dist := 4.0 - (tank.radius + hopper.attack.reach * 0.8)
	var expected := Bot.WAKE_TIME + goal_dist / hopper.move.average_speed()
	var t := 0.0
	while bot.state != Bot.State.WINDING_UP and t < expected * 2.0:
		bots.tick(1.0 / 60.0)
		t += 1.0 / 60.0
	expect(bot.state == Bot.State.WINDING_UP, "it got there")
	expect(absf(t - expected) <= (hopper.move as Hop).hop_time + (hopper.move as Hop).rest + 0.1, "in %.2f s, expected about %.2f s" % [t, expected])


func test_a_bot_cleared_mid_tick_does_no_more() -> void:
	# Two bots wound up together with one half heart left: the first strike breaks the tank,
	# game over clears the yard in the same tick, and the second bot must not strike.
	tank.broken.connect(bots.clear)
	tank.hit(tank.most() - 1)
	var hits := [0]
	var attacks := [0]
	tank.was_hit.connect(func(_h: int, _m: int) -> void: hits[0] += 1)
	bots.bot_attacked.connect(func(_k: StringName, _at: Vector3) -> void: attacks[0] += 1)
	for x: float in [1.4, -1.4]:
		var bot := bots.spawn(def, Vector3(x, 0, 0))
		bot.state = Bot.State.WINDING_UP
		bot.timer = 0.01
	bots.tick(1.0 / 60.0)
	expect(hits[0] == 1, "one strike landed: %d" % hits[0])
	expect(attacks[0] == 1, "and only one bot attacked: %d" % attacks[0])
	expect(bots.pieces().is_empty(), "and no bots are left in the same tick: %d" % bots.pieces().size())


func test_each_bot_keeps_its_own_lid() -> void:
	var lidded: BotDef = Catalog.bot(&"wander_bot").duplicate()
	lidded.model = null
	var a := bots.spawn(lidded, Vector3(3, 0, 0))
	var b := bots.spawn(lidded, Vector3(-3, 0, 0))
	a.hit(1)
	expect(a.part_state.get(&"lid_off", false) and not b.part_state.get(&"lid_off", false), "only the hit bot lost its lid")
	expect(not b.hit(1), "the other's lid still blocks")


func test_the_headbutt_takes_a_whole_heart() -> void:
	var wander: BotDef = Catalog.bot(&"wander_bot").duplicate()
	wander.model = null
	var bot := bots.spawn(wander, Vector3(1.4, 0, 0))
	bot.state = Bot.State.WINDING_UP
	bot.timer = 0.01
	var before := tank.hearts()
	bots.tick(1.0 / 60.0)
	expect(before - tank.hearts() == 2, "a whole heart (2 half hearts): %d" % (before - tank.hearts()))
