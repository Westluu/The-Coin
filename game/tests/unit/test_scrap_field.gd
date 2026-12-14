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
		field._physics_process(1.0 / 60.0)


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
