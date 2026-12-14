extends UnitTest
## ScrapField: units are conserved through bursts and merging, and the cap holds.

var field: ScrapField
var tin: MetalDef
var copper: MetalDef


func before_each() -> void:
	after_all()
	field = ScrapField.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	field.setup(rng)
	tin = MetalDef.new()
	tin.id = &"tin"
	copper = MetalDef.new()
	copper.id = &"copper"


func after_all() -> void:
	if is_instance_valid(field):
		field.free()


func _settle() -> void:
	for i in 600:
		field.tick(1.0 / 60.0)


func test_burst_conserves_units() -> void:
	field.burst(Vector3.ZERO, tin, 8)
	field.burst(Vector3(2, 0, 0), copper, 50)
	expect(field.total_units() == 58, "58 units: %d" % field.total_units())
	expect(field.piece_count() == 8 + ScrapField.PIECES_PER_BURST, "8 pieces of 1, then 12 for 50: %d" % field.piece_count())
	_settle()
	expect(field.total_units() == 58, "still 58 after settling: %d" % field.total_units())
	expect(field.moving_count() == 0, "everything settled: %d moving" % field.moving_count())


func test_cap_holds_and_merging_conserves() -> void:
	field.cap = 30
	var sent := 0
	for i in 40:
		field.burst(Vector3(i % 5, 0, 0), tin, 7)
		sent += 7
		expect(field.piece_count() <= 30, "piece count %d over the cap" % field.piece_count())
	expect(field.total_units() == sent, "units conserved through merging: %d of %d" % [field.total_units(), sent])


func test_new_metal_at_cap_frees_a_slot() -> void:
	field.cap = 10
	field.burst(Vector3.ZERO, tin, 10)
	expect(field.piece_count() == 10, "full of tin")
	field.burst(Vector3.ZERO, copper, 5)
	expect(field.piece_count() <= 10, "still at most 10 pieces: %d" % field.piece_count())
	expect(field.units_of(tin) == 10 and field.units_of(copper) == 5,
		"tin 10 and copper 5 kept apart: %d, %d" % [field.units_of(tin), field.units_of(copper)])


func test_pieces_stay_in_the_yard() -> void:
	field.burst(Vector3(9.2, 0, 5.8), tin, 12)
	_settle()
	for i in field.piece_count():
		var p: Vector3 = field._pos[i]
		expect(absf(p.x) <= ScrapField.YARD_LIMIT.x and absf(p.z) <= ScrapField.YARD_LIMIT.y and p.y >= 0.0, "piece %d at %s" % [i, p])


func test_push_moves_only_the_strip_ahead_of_the_head() -> void:
	field.burst(Vector3.ZERO, tin, 6)
	field.burst(Vector3(0, 0, 4), copper, 6)
	_settle()
	var before: Array[Vector3] = []
	for i in field.piece_count():
		before.append(field._pos[i])
	# Sweep along +X from x = -3 to x = 3 at z = 0 with a 3 wide head: the tin pile at the
	# origin is in the strip, the copper at z = 4 is not.
	for k in 60:
		field.push(Vector3(-3 + k * 0.1, 0, 0), Vector3(-3 + (k + 1) * 0.1, 0, 0), Vector3.RIGHT, 3.0)
		field.tick(1.0 / 60.0)
	for i in field.piece_count():
		var p: Vector3 = field._pos[i]
		if before[i].z > 2.0:
			expect(p.is_equal_approx(before[i]), "copper piece %d moved from %s to %s" % [i, before[i], p])
		else:
			expect(p.x > 2.5, "tin piece %d was left at %s" % [i, p])
	expect(field.units_of(tin) == 6 and field.units_of(copper) == 6, "units conserved")


func test_push_without_moving_does_nothing() -> void:
	field.burst(Vector3.ZERO, tin, 6)
	_settle()
	var before: Vector3 = field._pos[0]
	field.push(Vector3(-0.2, 0, 0), Vector3(-0.2, 0, 0), Vector3.RIGHT, 3.0)
	expect(field.moving_count() == 0 and field._pos[0] == before, "a still broom pushes nothing")


func _sweep_right(from_x: float, to_x: float, z: float, width: float) -> void:
	var steps := int((to_x - from_x) / 0.1)
	for k in steps:
		field.push(Vector3(from_x + k * 0.1, 0, z), Vector3(from_x + (k + 1) * 0.1, 0, z), Vector3.RIGHT, width)
		field.tick(1.0 / 60.0)


func test_pile_hugs_the_head() -> void:
	field.burst(Vector3.ZERO, tin, 12)
	_settle()
	_sweep_right(-3.0, 3.0, 0.0, 3.0)
	for i in field.piece_count():
		var ahead: float = field._pos[i].x - 3.0
		# Measured after the tick that follows the last push, when the pile has slid one
		# more step at the broom's speed (0.1 m here).
		expect(ahead >= 0.0 and ahead <= ScrapField.PILE_DEPTH + 0.11, "piece %d is %.2f ahead of the head" % [i, ahead])


func test_funnel_draws_the_pile_to_the_middle() -> void:
	field.burst(Vector3.ZERO, tin, 12)
	_settle()
	var spread_before := 0.0
	for i in field.piece_count():
		spread_before = maxf(spread_before, absf(field._pos[i].z))
	_sweep_right(-3.0, 6.0, 0.0, 4.0)
	var spread_after := 0.0
	for i in field.piece_count():
		spread_after = maxf(spread_after, absf(field._pos[i].z))
	expect(spread_after < spread_before * 0.6, "pile narrowed from %.2f to %.2f" % [spread_before, spread_after])


func test_pile_slides_on_after_the_broom_stops() -> void:
	field.burst(Vector3.ZERO, tin, 6)
	_settle()
	_sweep_right(-3.0, 2.0, 0.0, 3.0)
	var at_stop := 0.0
	for i in field.piece_count():
		at_stop = maxf(at_stop, field._pos[i].x)
	expect(field.moving_count() > 0, "the pile is still sliding when the broom stops")
	_settle()
	var at_rest := 0.0
	for i in field.piece_count():
		at_rest = maxf(at_rest, field._pos[i].x)
	expect(at_rest > at_stop + 0.05, "it slid on: %.2f -> %.2f" % [at_stop, at_rest])
	expect(field.moving_count() == 0, "then it stopped")


func test_take_in_leaves_every_other_piece_as_it_was() -> void:
	for i in 10:
		field.place(Vector3(i - 5.0, 0, 3.0), tin if i % 2 else copper, i + 1)
	field.place(Vector3(0, 0, -3.0), tin, 50)
	field.place(Vector3(0.3, 0, -3.0), copper, 7)
	field.burst(Vector3(4, 0, 0), tin, 4)  # still in the air after one tick
	field.tick(1.0 / 60.0)  # placed pieces settle on their first tick
	var before := {}
	for i in field.piece_count():
		if field._pos[i].z > 2.0:
			before[field._pos[i]] = [field._units[i], field._metal[i], field._shape[i]]
	var lots := field.take_in(Rect2(-1, -4, 2, 2))
	expect(lots.size() == 2 and lots[0].units == 50 and lots[1].units == 7, "tin 50 then copper 7: %s" % [lots.map(func(l: ScrapLot) -> int: return l.units)])
	for i in field.piece_count():
		if field._pos[i].z > 2.0:
			var was: Array = before.get(field._pos[i], [])
			expect(was == [field._units[i], field._metal[i], field._shape[i]], "piece at %s changed: %s -> %s" % [field._pos[i], was, [field._units[i], field._metal[i], field._shape[i]]])
	expect(field.total_units() == 55 + 4, "the rest kept: %d" % field.total_units())
	expect(field.moving_count() == 4, "the burst still flies: %d moving" % field.moving_count())


func test_take_in_respects_max_lots() -> void:
	field.place(Vector3(0, 0, 0), tin, 5)
	field.place(Vector3(0.2, 0, 0), copper, 6)
	var lots := field.take_in(Rect2(-1, -1, 2, 2), 1)
	expect(lots.size() == 1 and lots[0].metal == tin, "only the first metal taken")
	expect(field.units_of(copper) == 6, "copper left on the floor")
