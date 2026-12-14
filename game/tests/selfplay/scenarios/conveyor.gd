extends SelfPlayScenario
## The belt carries what lies in its mouth to the machine: 50 units are put in the mouth
## and a stand-in machine counts what reaches it. Passes when all 50 arrive within the
## belt's length divided by its speed, plus 1 second. (The real machine is step 2.3.)

const START := 2.0

var _received := 0
var _placed_at := -1.0
var _all_in_at := -1.0
var _allowed := 0.0


func start() -> void:
	seconds = START + 6.0
	shot_times = [START + 1.0]


func step(_delta: float) -> void:
	var run := (world as Game).run
	if run == null or time < START or _placed_at >= 0.0:
		if _placed_at >= 0.0 and _all_in_at < 0.0 and _received >= 50:
			_all_in_at = time
		return
	var belt := run.conveyor
	belt._accept = func(_metal: MetalDef, units: int) -> int:
		_received += units
		return units
	var c := belt.mouth.get_center()
	for i in 5:
		run.scrap_field.place(Vector3(c.x - 0.6 + i * 0.3, 0, c.y), Catalog.metal(&"tin"), 10)
	_placed_at = time
	_allowed = belt._length / Conveyor.SPEED + 1.0


func check() -> Array[String]:
	var out: Array[String] = []
	if _received != 50:
		out.append("the machine received %d of 50 units" % _received)
	elif _all_in_at - _placed_at > _allowed:
		out.append("the last units arrived after %.2f s, allowed %.2f s" % [_all_in_at - _placed_at, _allowed])
	return out


func summary() -> String:
	return "%d of 50 units reached the machine, %.2f s after they were placed (allowed %.2f s)" % [
		_received, _all_in_at - _placed_at, _allowed]
