extends SelfPlayScenario
## Sweeping through real input: 200 units burst at A, and the broom (the sweep action held)
## makes strokes from behind the pile toward the box at B for 5 seconds, lifting between
## strokes. Passes when at least 90% of the units end inside B.

const START := 2.0
const A := Vector3(-4, 0, -2.5)  ## clear of the conveyor's mouth (x -7.4 to -5.4, z 1.3 to 2.6)
const B := Vector3(4, 0, -2.5)
const BOX_HALF := Vector2(1.3, 1.3)
const SWEEP_FOR := 5.0
const STROKE := 0.9          ## seconds a stroke takes
const LIFT := 0.15           ## seconds lifted between strokes
const LANES: Array[float] = [0.0, -0.9, 0.9, -1.6, 1.6, 0.0]  ## sideways offsets, so strays get caught

var _burst := false
var _sweep_from := START + 1.2  # let the burst settle first
var _units := 0


func start() -> void:
	seconds = _sweep_from + SWEEP_FOR + 1.5
	shot_times = [_sweep_from + 0.5, _sweep_from + SWEEP_FOR + 1.0]


func step(_delta: float) -> void:
	var run := (world as Game).run
	if run == null or time < START:
		return
	if not _burst:
		_burst = true
		run.scrap_field.burst(A, Catalog.metal(&"copper"), 200)
		_units = 200
	if time < _sweep_from or time > _sweep_from + SWEEP_FOR:
		Input.action_release("sweep")
		return
	var t := time - _sweep_from
	var stroke := int(t / (STROKE + LIFT))
	var into := t - stroke * (STROKE + LIFT)
	var lane := LANES[stroke % LANES.size()]
	var start_x := A.x - 2.5
	if into < STROKE:
		var k := smoothstep(0.0, 1.0, into / STROKE)  # a hand speeds up, then slows to a stop
		Controls.scripted_aim = Vector3(lerpf(start_x, B.x - 0.3, k), 0, A.z + lane * (1.0 - k))
		Input.action_press("sweep")
	else:
		Input.action_release("sweep")
		Controls.scripted_aim = Vector3(start_x, 0, A.z + LANES[(stroke + 1) % LANES.size()])


func check() -> Array[String]:
	var out: Array[String] = []
	var inside := _units_in_box()
	if inside < _units * 0.9:
		out.append("%d of %d units inside the box at B, expected at least 90%%" % [inside, _units])
	return out


func summary() -> String:
	return "%d of %d units in the box at B (%.0f%%)" % [_units_in_box(), _units, 100.0 * _units_in_box() / maxi(_units, 1)]


func _units_in_box() -> int:
	var field := (world as Game).run.scrap_field
	var n := 0
	for i in field.piece_count():
		var p: Vector3 = field._pos[i]
		if absf(p.x - B.x) <= BOX_HALF.x and absf(p.z - B.z) <= BOX_HALF.y:
			n += field._units[i]
	return n
