extends UnitTest
## The conveyor: lots arrive in order, a refusing machine stalls the belt without losing
## anything, and a full belt leaves scrap on the floor.

const BeltScene := preload("res://features/scrap/conveyor.gd")

var field: ScrapField
var belt: Conveyor
var tin: MetalDef
var copper: MetalDef
var received: Array = []
var accepting := true
var stalls: Array[bool] = []


func before_each() -> void:
	after_all()
	field = ScrapField.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	field.setup(rng)
	belt = Conveyor.new()
	for marker: Array in [["BeltStart", Vector3(0, 0.4, 0)], ["BeltEnd", Vector3(0, 0.4, -3.0)]]:
		var m := Marker3D.new()
		m.name = marker[0]
		m.position = marker[1]
		belt.add_child(m)
	belt.mouth = Rect2(-1, 0, 2, 1.5)
	belt._start = belt.get_node("BeltStart")
	belt._end = belt.get_node("BeltEnd")
	received = []
	accepting = true
	stalls = []
	belt.setup(field, func(metal: MetalDef, units: int) -> int:
		if accepting:
			received.append([metal.id, units])
		return units if accepting else 0)
	belt.stalled_changed.connect(func(s: bool) -> void: stalls.append(s))
	tin = MetalDef.new()
	tin.id = &"tin"
	copper = MetalDef.new()
	copper.id = &"copper"


func after_all() -> void:
	for n: Node in [field, belt]:
		if is_instance_valid(n):
			n.free()


func _run(seconds: float) -> void:
	for i in int(seconds * 60):
		field.tick(1.0 / 60.0)
		belt.tick(1.0 / 60.0)


func _drop(metal: MetalDef, units: int, z: float) -> void:
	field.place(Vector3(0, 0, z), metal, units)


func test_lots_arrive_in_the_order_they_entered() -> void:
	_drop(tin, 10, 0.7)
	_run(0.5)
	_drop(copper, 20, 0.7)
	_run(4.0)
	expect(received == [[&"tin", 10], [&"copper", 20]], "tin then copper: %s" % [received])
	expect(belt.lot_count() == 0, "belt empty")


func test_refusing_machine_stalls_and_keeps_everything() -> void:
	accepting = false
	_drop(tin, 10, 0.7)
	_run(4.0)
	expect(belt.stalled, "stalled")
	expect(stalls == [true], "conveyor_stalled(true) sent once: %s" % [stalls])
	expect(belt.units_on_belt() == 10, "the lot is still on the belt: %d" % belt.units_on_belt())
	accepting = true
	_run(0.2)
	expect(received == [[&"tin", 10]], "delivered once the machine accepts: %s" % [received])
	expect(stalls == [true, false], "and unstalled once: %s" % [stalls])


func test_full_belt_leaves_scrap_on_the_floor() -> void:
	accepting = false
	for i in belt.capacity() + 3:
		_drop(tin, 5, 0.7)
		_run(0.5)
	expect(belt.lot_count() <= belt.capacity(), "no more lots than fit: %d" % belt.lot_count())
	expect(field.total_units() + belt.units_on_belt() == 5 * (belt.capacity() + 3),
		"nothing lost: %d on the floor, %d on the belt" % [field.total_units(), belt.units_on_belt()])
	expect(field.total_units() > 0, "some scrap still on the floor")


func test_stalled_belt_queues_lots_a_gap_apart() -> void:
	accepting = false
	for i in 5:
		_drop(tin, 3, 0.7)
		_run(0.6)
	_run(4.0)
	var p: Array[float] = belt._progress
	expect(p.size() == 5, "five lots queued: %d" % p.size())
	expect(is_equal_approx(p[0], belt._length), "the front lot waits at the end: %.2f" % p[0])
	for i in range(1, p.size()):
		expect(is_equal_approx(p[i - 1] - p[i], Conveyor.GAP), "lots %d and %d are %.2f apart" % [i - 1, i, p[i - 1] - p[i]])


func test_one_free_spot_takes_one_metal_and_leaves_the_rest() -> void:
	accepting = false
	for i in belt.capacity() - 1:
		_drop(tin, 1, 0.7)
		_run(0.6)
	_run(4.0)
	expect(belt.lot_count() == belt.capacity() - 1, "one spot left: %d lots" % belt.lot_count())
	_drop(copper, 5, 0.7)
	_drop(tin, 9, 0.9)
	_run(1.0)
	expect(belt.lot_count() == belt.capacity(), "the belt is full")
	expect(field.units_of(tin) == 9 and field.units_of(copper) == 0, "copper went on, the tin stayed on the floor: tin %d, copper %d" % [field.units_of(tin), field.units_of(copper)])


func test_machine_taking_part_of_a_lot_keeps_the_rest_on_the_belt() -> void:
	var taken: Array[int] = []
	belt._accept = func(_metal: MetalDef, units: int) -> int:
		var take := mini(units, 4)
		taken.append(take)
		return take
	_drop(tin, 10, 0.7)
	_run(4.0)
	expect(taken.slice(0, 3) == [4, 4, 2], "4, 4, then the last 2: %s" % [taken])
	expect(belt.lot_count() == 0 and belt.units_on_belt() == 0, "the lot is gone once all of it is taken")
