extends SelfPlayScenario
## Perf probe for the scrap field: bursts 25 times a second until the cap and on past
## it, so pieces keep moving and merging, for 10 seconds. Fails when the field's tick p95
## passes 1 ms, or the frame cost p95 passes the empty workshop's baseline plus 2 ms.

const START := 2.0
const BASELINE_P95_MS := 1.43  ## boot, step 1.4, M4 Mac
const TICK_LIMIT_MS := 1.0
const FRAME_ALLOWANCE_MS := 2.0

var _ticks: Array[float] = []
var _frames: Array[float] = []
var _next_burst := START
var _reached_cap_at := -1.0
var _bursts := 0
var _sent := 0
var _most_moving := 0


var _stamped_units := 0


func start() -> void:
	Events.coins_stamped.connect(func(batch: Dictionary[StringName, int], _coins: float, _at: Vector3) -> void:
		for id in batch:
			_stamped_units += batch[id])
	seconds = START + 10.0
	shot_times = [START + 9.0]


func step(_delta: float) -> void:
	var run := (world as Game).run
	if run == null or time < START:
		return
	var field := run.scrap_field
	_ticks.append(field.last_tick_usec / 1000.0)
	_most_moving = maxi(_most_moving, field.moving_count())
	while time >= _next_burst:
		_next_burst += 0.04
		var metal := Catalog.metal(&"tin") if _bursts % 3 else Catalog.metal(&"copper")
		var at := Vector3(run.rng.randf_range(-8, 8), 0, run.rng.randf_range(-5, 5))
		field.burst(at, metal, 60)
		_sent += 60
		_bursts += 1
	if _reached_cap_at < 0.0 and field.piece_count() >= field.cap:
		_reached_cap_at = time


func frame(ms: float) -> void:
	if _reached_cap_at >= 0.0:
		_frames.append(ms)


func check() -> Array[String]:
	var out: Array[String] = []
	var field := (world as Game).run.scrap_field
	if _reached_cap_at < 0.0:
		out.append("never reached the cap of %d pieces" % field.cap)
	# Scrap that lands in the conveyor's mouth goes on to the machine: still kept.
	var kept := (world as Game).run.scrap_units_held() + _stamped_units
	if kept != _sent:
		out.append("units lost: %d of %d (floor %d, the rest on the belt, in the machine or stamped)" % [kept, _sent, field.total_units()])
	if field.piece_count() > field.cap:
		out.append("%d pieces, over the cap" % field.piece_count())
	var tick_p95 := percentile(_ticks, 0.95)
	if tick_p95 > TICK_LIMIT_MS:
		out.append("scrap tick p95 %.3f ms is over %.1f ms" % [tick_p95, TICK_LIMIT_MS])
	if _frames.size() < 60:
		out.append("only %d frames measured; was the window hidden?" % _frames.size())
	elif percentile(_frames, 0.95) > BASELINE_P95_MS + FRAME_ALLOWANCE_MS:
		out.append("frame cost p95 %.2f ms is over %.2f ms" % [percentile(_frames, 0.95), BASELINE_P95_MS + FRAME_ALLOWANCE_MS])
	return out


func summary() -> String:
	var field := (world as Game).run.scrap_field
	return "cap reached at %.1f s; %d pieces, %d units; at most %d moving; scrap tick median %.3f ms p95 %.3f ms; frame cost median %.2f ms p95 %.2f ms over %d frames" % [
		_reached_cap_at, field.piece_count(), field.total_units(), _most_moving, percentile(_ticks, 0.5), percentile(_ticks, 0.95),
		percentile(_frames, 0.5), percentile(_frames, 0.95), _frames.size()]
