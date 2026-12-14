extends SelfPlayScenario
## Perf probe for the broom (step 2.1): fills the scrap field to its cap, lets it settle,
## then sweeps back and forth across the whole field for 6 seconds. Fails when push's p95
## passes 1 ms, or the frame cost p95 passes the baseline plus 2 ms. Also reports the scrap
## tick, which grows with how many swept pieces are sliding.

const START := 2.0
const SETTLE := 1.5
const SWEEP_FOR := 6.0
const BASELINE_P95_MS := 1.43  ## boot, step 1.4, M4 Mac
const PUSH_LIMIT_MS := 1.0
const FRAME_ALLOWANCE_MS := 2.0
const STROKE := 1.2

var _full_at := -1.0
var _pushes: Array[float] = []
var _ticks: Array[float] = []
var _frames: Array[float] = []
var _most_moving := 0
var _sent := 0


var _stamped_units := 0


func start() -> void:
	Events.coins_stamped.connect(func(batch: Dictionary[StringName, int], _coins: float, _at: Vector3) -> void:
		for id in batch:
			_stamped_units += batch[id])
	seconds = START + 6.0 + SETTLE + SWEEP_FOR


func step(_delta: float) -> void:
	var run := (world as Game).run
	if run == null or time < START:
		return
	var field := run.scrap_field
	if _full_at < 0.0:
		var metal := Catalog.metal(&"tin") if _sent % 120 else Catalog.metal(&"copper")
		field.burst(Vector3(run.rng.randf_range(-8.5, 8.5), 0, run.rng.randf_range(-5.5, 5.5)), metal, 12)
		_sent += 12
		if field.piece_count() >= field.cap:
			_full_at = time
		return
	var t := time - _full_at - SETTLE
	if t < 0.0 or t > SWEEP_FOR:
		Input.action_release("sweep")
		return
	if Input.is_action_pressed("sweep"):
		_pushes.append(field.last_push_usec / 1000.0)
		_ticks.append(field.last_tick_usec / 1000.0)
		_most_moving = maxi(_most_moving, field.moving_count())
	var lane := int(t / STROKE)
	var k := fmod(t, STROKE) / STROKE
	var x := lerpf(-9, 9, k) if lane % 2 == 0 else lerpf(9, -9, k)
	Controls.scripted_aim = Vector3(x, 0, -5 + (lane % 6) * 2.0)
	Input.action_press("sweep")


func frame(ms: float) -> void:
	if _full_at >= 0.0 and time > _full_at + SETTLE:
		_frames.append(ms)


func check() -> Array[String]:
	var out: Array[String] = []
	var field := (world as Game).run.scrap_field
	if _full_at < 0.0:
		out.append("never filled the field")
	# Scrap that lands in the conveyor's mouth goes on to the machine: still kept.
	var kept := (world as Game).run.scrap_units_held() + _stamped_units
	if kept != _sent:
		out.append("units lost: %d of %d (floor %d, the rest on the belt, in the machine or stamped)" % [kept, _sent, field.total_units()])
	if _pushes.size() < 60:
		out.append("only %d pushes measured" % _pushes.size())
	elif percentile(_pushes, 0.95) > PUSH_LIMIT_MS:
		out.append("push p95 %.3f ms is over %.1f ms" % [percentile(_pushes, 0.95), PUSH_LIMIT_MS])
	if _frames.size() < 60:
		out.append("only %d frames measured; was the window hidden?" % _frames.size())
	elif percentile(_frames, 0.95) > BASELINE_P95_MS + FRAME_ALLOWANCE_MS:
		out.append("frame cost p95 %.2f ms is over %.2f ms" % [percentile(_frames, 0.95), BASELINE_P95_MS + FRAME_ALLOWANCE_MS])
	return out


func summary() -> String:
	return "full at %.1f s; push median %.3f ms p95 %.3f ms over %d; scrap tick while sweeping median %.3f p95 %.3f ms, at most %d moving; frame cost p95 %.2f ms over %d frames" % [
		_full_at, percentile(_pushes, 0.5), percentile(_pushes, 0.95), _pushes.size(),
		percentile(_ticks, 0.5), percentile(_ticks, 0.95), _most_moving, percentile(_frames, 0.95), _frames.size()]
