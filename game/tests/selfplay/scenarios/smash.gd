extends SelfPlayScenario
## Smashing through real input: six pieces of junk, and the glove aims at each in turn and
## presses smash until it breaks. Passes when every piece broke, junk_hit fired once per
## hit the junk could take, and the scrap that burst out adds up.

const START := 2.0          ## After the arrival
const SWING_EVERY := 0.3
const PIECES := [
	[&"tin_bucket", Vector3(-4, 0, 2)], [&"old_cog", Vector3(-2, 0, -2.5)],
	[&"bent_pipe", Vector3(3, 0, 2.5)], [&"tin_bucket", Vector3(4.5, 0, -1.5)],
	[&"old_cog", Vector3(-5.5, 0, -1)], [&"bent_pipe", Vector3(1.5, 0, -3.5)],
]

var _junk: Array[Junk] = []
var _hits_expected := 0
var _units_expected := 0
var _junk_hits := 0
var _next_swing := START
var _frames: Array[float] = []

const BASELINE_P95_MS := 1.43  ## boot, step 1.4, M4 Mac
const JUICE_ALLOWANCE_MS := 3.0


func start() -> void:
	seconds = 11.0
	shot_times = [START + 0.08, START + 0.38, START + 4.0]  # first hit, first break, later
	Events.junk_hit.connect(func(_kind: StringName, _at: Vector3, _broke: bool) -> void: _junk_hits += 1)


func step(_delta: float) -> void:
	var game := world as Game
	if _junk.is_empty() and time >= START - 0.2 and game.run:
		for p: Array in PIECES:
			var def := Catalog.junk(p[0])
			_junk.append(game.run.yard.spawn(def, p[1]))
			_hits_expected += def.hits
			_units_expected += def.scrap_units
	if Input.is_action_pressed("smash"):
		Input.action_release("smash")
		return
	var target := _first_unbroken()
	if target and time >= _next_swing:
		Controls.scripted_aim = target.position
		Input.action_press("smash")
		_next_swing += SWING_EVERY


func frame(ms: float) -> void:
	if time >= START:
		_frames.append(ms)


func check() -> Array[String]:
	var out: Array[String] = []
	var run := (world as Game).run
	var left := 0
	for j in _junk:
		if is_instance_valid(j) and not j.is_broken():
			left += 1
	if _junk.size() != PIECES.size() or left > 0:
		out.append("%d of %d pieces still unbroken" % [left, _junk.size()])
	if _junk_hits != _hits_expected:
		out.append("junk_hit fired %d times, expected %d" % [_junk_hits, _hits_expected])
	if run.scrap_field.moving_count() > 0:
		out.append("%d scrap pieces still moving at the end" % run.scrap_field.moving_count())
	if run.scrap_field.total_units() != _units_expected:
		out.append("scrap burst %d units, expected %d" % [run.scrap_field.total_units(), _units_expected])
	if _frames.size() < 60:
		out.append("only %d frames measured; was the window hidden?" % _frames.size())
	elif percentile(_frames, 0.95) > BASELINE_P95_MS + JUICE_ALLOWANCE_MS:
		out.append("frame cost p95 %.2f ms is over %.2f ms" % [percentile(_frames, 0.95), BASELINE_P95_MS + JUICE_ALLOWANCE_MS])
	return out


func summary() -> String:
	var run := (world as Game).run
	return "%d junk_hit events, %d scrap units; scrap state %d; frame cost p95 %.2f ms over %d frames; most dust %d/%d, sparks %d/%d" % [
		_junk_hits, run.scrap_field.total_units(), run.scrap_field.state_hash(), percentile(_frames, 0.95), _frames.size(),
		run.fx.dust_pool.most_in_use, run.fx.dust_pool.size, run.fx.spark_pool.most_in_use, run.fx.spark_pool.size]


func _first_unbroken() -> Junk:
	for j in _junk:
		if is_instance_valid(j) and not j.is_broken():
			return j
	return null
