extends UnitTest
## Smash.resolve: what a swing hits, blasts and chains, and the combo.

var yard: Yard
var smash: Smash
var stats: Stats
var def: JunkDef


func before_each() -> void:
	if yard:
		yard.free()
		smash.free()
	yard = Yard.new()
	smash = Smash.new()
	stats = Stats.new()
	var base: Dictionary[Stat.Id, float] = {Stat.Id.MALLET_POWER: 1.0, Stat.Id.MALLET_REACH: 0.95}
	stats.rebuild(base, {}, [], [])
	smash.setup(stats, yard)
	def = JunkDef.new()
	def.id = &"test_junk"
	def.hits = 3
	def.scrap_units = 10


func after_all() -> void:
	yard.free()
	smash.free()


func _at(x: float, z: float, quirk := Junk.Quirk.NONE) -> Junk:
	return yard.spawn(def, Vector3(x, 0, z), quirk)


func test_resolve_hits_only_junk_within_reach() -> void:
	var centre := _at(0, 0)
	var edge := _at(0.9, 0)
	var just_out := _at(0, 1.0)
	var far := _at(3, 3)
	expect(smash.resolve(Vector3.ZERO) == 2, "two pieces within reach 0.95")
	expect(centre.hits_left == 2 and edge.hits_left == 2, "both inside took a hit")
	expect(just_out.hits_left == 3 and far.hits_left == 3, "both outside untouched")


func test_junk_breaks_after_its_hits() -> void:
	var junk := _at(0, 0)
	var broke_on: Array[int] = []
	yard.junk_broke.connect(func(_j: Junk) -> void: broke_on.append(junk.hits_left))
	for i in 3:
		smash.resolve(Vector3.ZERO)
	expect(junk.is_broken(), "broken after 3 hits")
	expect(broke_on.size() == 1, "junk_broke once: %d" % broke_on.size())
	expect(smash.resolve(Vector3.ZERO) == 0, "a broken piece takes no more hits")


func test_explosion_breaks_neighbours_in_blast_only() -> void:
	def.hits = 1
	var bomb := _at(0, 0, Junk.Quirk.EXPLODING)
	def.hits = 5
	var near := _at(1.5, 0)
	var behind := _at(0, -1.7)
	var far := _at(2.5, 0)
	smash.resolve(Vector3.ZERO)
	expect(bomb.is_broken(), "the exploding piece broke")
	expect(near.is_broken() and behind.is_broken(), "neighbours within 1.8 broke")
	expect(not far.is_broken() and far.hits_left == 5, "the piece 2.5 away is untouched")


func test_explosions_chain() -> void:
	def.hits = 1
	var first := _at(0, 0, Junk.Quirk.EXPLODING)
	def.hits = 5
	var second := _at(1.5, 0, Junk.Quirk.EXPLODING)
	var end := _at(3.0, 0)  # beyond the first blast, inside the second
	var outside := _at(5.0, 0)
	var hit := smash.resolve(Vector3.ZERO)
	expect(first.is_broken() and second.is_broken() and end.is_broken(), "the chain reached 3.0")
	expect(not outside.is_broken(), "5.0 is beyond every blast")
	expect(hit == 3, "three things hit: %d" % hit)


func test_combo_counts_swings_that_hit() -> void:
	def.hits = 10
	_at(0, 0)
	smash.resolve(Vector3.ZERO)
	smash.resolve(Vector3.ZERO)
	expect(smash.combo == 2, "two hitting swings: %d" % smash.combo)
	smash.resolve(Vector3(5, 0, 5))
	expect(smash.combo == 0, "a miss resets the combo: %d" % smash.combo)


func test_shiny_gives_more_scrap() -> void:
	expect(_at(0, 0).scrap_units() == 10, "plain: 10")
	expect(_at(4, 0, Junk.Quirk.SHINY).scrap_units() == 10 * Junk.SHINY_SCRAP, "shiny: x%d" % Junk.SHINY_SCRAP)


func test_a_blast_hits_bots_too() -> void:
	var bots := Bots.new()
	var stats2 := Stats.new()
	var base: Dictionary[Stat.Id, float] = {Stat.Id.TANK_HEARTS: 3.0}
	stats2.rebuild(base, {}, [], [])
	var tank := Tank.new()
	tank.setup(RunState.TankState.new(), stats2)
	var r := RandomNumberGenerator.new()
	bots.setup(r, tank)
	smash.setup(stats, yard, bots)
	def.hits = 1
	_at(0, 0, Junk.Quirk.EXPLODING)
	var bot_def: BotDef = Catalog.bot(&"rusted_bot").duplicate()
	bot_def.model = null
	var bot := bots.spawn(bot_def, Vector3(1.5, 0, 0))  # outside the swing, inside the blast
	smash.resolve(Vector3.ZERO)
	expect(bot.is_broken(), "the blast broke the bot")
	bots.free()
	tank.free()
