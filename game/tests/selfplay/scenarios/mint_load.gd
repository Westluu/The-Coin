extends SelfPlayScenario
## Perf probe for the press (step 2.4): a batch of 500 units is stamped at once, so the pile
## grows and a full flight of pickups launches. Fails when the frame cost p95 over the 3 s
## after the stamp passes the baseline plus 3 ms.

const START := 2.0
const BASELINE_P95_MS := 1.43  ## boot, step 1.4, M4 Mac
const ALLOWANCE_MS := 3.0

var _stamped_at := -1.0
var _frames: Array[float] = []
var _set := false


func start() -> void:
	seconds = START + 4.0
	Events.coins_stamped.connect(func(_b: Dictionary[StringName, int], _c: float, _at: Vector3) -> void: _stamped_at = time)


func step(_delta: float) -> void:
	var run := (world as Game).run
	if run == null or time < START or _set:
		return
	_set = true
	# Setting up the test: a 500-unit batch one tick from done.
	run.state.machine.batch = {&"tin": 300, &"copper": 200}
	run.state.machine.melt_left = 0.01


func frame(ms: float) -> void:
	if _stamped_at >= 0.0 and time <= _stamped_at + 3.0:
		_frames.append(ms)


func check() -> Array[String]:
	var out: Array[String] = []
	if _stamped_at < 0.0:
		out.append("the batch was never stamped")
	if _frames.size() < 60:
		out.append("only %d frames measured; was the window hidden?" % _frames.size())
	elif percentile(_frames, 0.95) > BASELINE_P95_MS + ALLOWANCE_MS:
		out.append("frame cost p95 %.2f ms is over %.2f ms" % [percentile(_frames, 0.95), BASELINE_P95_MS + ALLOWANCE_MS])
	return out


func summary() -> String:
	var run := (world as Game).run
	return "stamped %s coins; frame cost median %.2f ms p95 %.2f ms over %d frames; most pickups %d" % [
		run.state.wallet.coins, percentile(_frames, 0.5), percentile(_frames, 0.95), _frames.size(), run.coin_pile.pickups.most_in_use]
