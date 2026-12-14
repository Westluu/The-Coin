extends SelfPlayScenario
## Perf probe for bots: 30 awake bots roll at the tank (it is kept topped up so play goes
## on). Fails when the frame cost p95 passes the baseline plus 2 ms.

const START := 2.0
const COUNT := 30

var _frames: Array[float] = []
var _spawned := false


func start() -> void:
	seconds = START + 10.0


func step(_delta: float) -> void:
	var run := (world as Game).run
	if run == null or time < START:
		return
	if not _spawned:
		_spawned = true
		var def := Catalog.bot(&"rusted_bot")
		for i in COUNT:
			var a := TAU * i / COUNT
			var bot := run.bots.spawn(def, Vector3(cos(a) * 6.5, 0, sin(a) * 4.5))
			bot.timer = 0.01  # wake at once
	if run.tank.hearts() < 3:
		run.tank.repair_free()


func frame(ms: float) -> void:
	if time >= START + 1.0:
		_frames.append(ms)


func check() -> Array[String]:
	var out: Array[String] = []
	if (world as Game).run.bots.awake_count() < COUNT:
		out.append("only %d of %d bots awake" % [(world as Game).run.bots.awake_count(), COUNT])
	if _frames.size() < 60:
		out.append("only %d frames measured; was the window hidden?" % _frames.size())
	elif percentile(_frames, 0.95) > BASELINE_P95_MS + 2.0:
		out.append("frame cost p95 %.2f ms is over %.2f ms" % [percentile(_frames, 0.95), BASELINE_P95_MS + 2.0])
	return out


func summary() -> String:
	return "%d bots awake; frame cost median %.2f ms p95 %.2f ms over %d frames" % [
		(world as Game).run.bots.awake_count(), percentile(_frames, 0.5), percentile(_frames, 0.95), _frames.size()]
