extends SelfPlayScenario
## The game starts: Flow reaches Playing within 3 s with a Run in the tree. Then the empty
## workshop's frame times are measured for 5 s: the baseline for later steps.

const PLAYING_BY := 3.0
const MEASURE_SECONDS := 5.0
const P95_LIMIT_MS := 8.0

var _playing_at := -1.0
var _frames: Array[float] = []


func start() -> void:
	seconds = PLAYING_BY + MEASURE_SECONDS
	shot_times = [PLAYING_BY]


func step(_delta: float) -> void:
	if _playing_at < 0.0 and _game().flow.state == Flow.State.PLAYING:
		_playing_at = time


func frame(ms: float) -> void:
	if time >= PLAYING_BY:
		_frames.append(ms)


func check() -> Array[String]:
	var out: Array[String] = []
	var game := _game()
	if _playing_at < 0.0 or _playing_at > PLAYING_BY:
		out.append("Flow reached Playing at %.2f s, expected by %.1f s" % [_playing_at, PLAYING_BY])
	if game.flow.state != Flow.State.PLAYING:
		out.append("Flow ended in %s, expected PLAYING" % Flow.State.keys()[game.flow.state])
	if game.run == null or not game.run.is_inside_tree():
		out.append("no Run in the tree")
	if Catalog.metals().is_empty():
		out.append("Catalog has no metals")
	if _frames.size() < 60:
		out.append("only %d frames measured; was the window hidden?" % _frames.size())
	elif percentile(_frames, 0.95) > P95_LIMIT_MS:
		out.append("frame cost p95 %.2f ms is over %.1f ms" % [percentile(_frames, 0.95), P95_LIMIT_MS])
	return out


func summary() -> String:
	return "Playing at %.2f s; baseline frame cost over %d frames: median %.2f ms, p95 %.2f ms" % [
		_playing_at, _frames.size(), percentile(_frames, 0.5), percentile(_frames, 0.95)]


func _game() -> Game:
	return world as Game
