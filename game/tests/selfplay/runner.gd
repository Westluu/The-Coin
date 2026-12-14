extends Node
## Self-play: runs a scripted scenario in place of a person, then quits with a
## verdict. Does nothing unless the game is started with --selfplay:
##
##   godot --path game -- --selfplay=boot --seed=1 --speed=4 --shots=/some/folder
##
## Options (after the "--"):
##   --selfplay=<name>   a scenario in tests/selfplay/scenarios/<name>.gd
##   --seconds=N         how long to run, in game seconds (default: the scenario's own)
##   --seed=N            the run's random seed (default 1), so runs repeat exactly
##   --speed=N           run N times faster than real time
##   --shots=<folder>    save screenshots at the scenario's shot times
##   --sound             don't mute
##
## Prints "SELFPLAY PASS" or "SELFPLAY FAIL" with the scenario's summary and
## exits with code 0 or 1.

const TICKS_PER_SECOND := 60         ## Game ticks per game second, at every speed.

## The scenario has started and the clock runs: Game starts its run on this, so game
## time and scenario time begin on the same tick at every speed.
signal started

var active := false
## Money earned, by source, from Events.money_changed: the pacing report reads it.
var income: Dictionary[StringName, float] = {}
var run_seed := 1                        ## Read by Game when it starts a run.

## Counts engine and script errors (not warnings) while a scenario runs: any error fails it,
## because GDScript errors stop a function without failing anything on their own.
class ErrorWatch extends Logger:
	var errors: Array[String] = []
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		_lock.lock()
		if errors.size() < 1000:
			errors.append("%s (%s:%d in %s)" % [rationale if rationale != "" else code, file, line, function])
		_lock.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass

	func taken() -> Array[String]:
		_lock.lock()
		var out := errors.duplicate()
		_lock.unlock()
		return out


var _scenario: SelfPlayScenario
var _errors := ErrorWatch.new()
var _seconds := 0.0
var _time := 0.0
var _shots := ""
var _shot_index := 0
var _finished := false
var _wrong_ticks := 0                ## Ticks whose length wasn't 1/60 s.
var _frame_start_usec := 0
var _frame_start_frame := 0
var _last_tick_msec := 0  ## real time of the last tick that moved game time: the watchdog's clock
const STALL_SECONDS := 5.0  ## no tick for this long in real time fails the run
var _frame_logic_usec := 0


func _ready() -> void:
	var args := _args()
	if not args.has("selfplay"):
		set_physics_process(false)
		return
	active = true
	OS.add_logger(_errors)
	var path := "res://tests/selfplay/scenarios/%s.gd" % args["selfplay"]
	if not ResourceLoader.exists(path):
		push_error("no scenario " + path)
		get_tree().quit(1)
		return
	var script: GDScript = load(path)
	if script == null or not script.can_instantiate():
		print("SELFPLAY FAIL: scenario %s does not compile" % args["selfplay"])
		get_tree().quit(1)
		return
	_scenario = script.new()
	Events.money_changed.connect(func(_c: Price.Currency, _a: float, delta: float, source: StringName) -> void:
		if delta > 0.0:
			income[source] = income.get(source, 0.0) + delta)
	run_seed = int(args.get("seed", "1"))
	_shots = args.get("shots", "")
	# Faster than real time: more ticks per second, each still 1/60 s of game
	# time. Raising time_scale alone would lengthen each tick instead, and the
	# game would no longer repeat exactly.
	var speed := maxi(1, int(args.get("speed", "1")))
	Engine.physics_ticks_per_second = TICKS_PER_SECOND * speed
	Engine.time_scale = speed
	Engine.max_physics_steps_per_frame = maxi(8, speed * 2)
	get_tree().physics_frame.connect(_mark_frame_start)
	get_tree().process_frame.connect(_mark_frame_start)
	RenderingServer.frame_pre_draw.connect(_frame_logic_done)
	RenderingServer.frame_post_draw.connect(_frame_drawn)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	if not args.has("sound"):
		AudioServer.set_bus_mute(0, true)
	# macOS doesn't draw covered windows, and screenshots and frame costs need drawn
	# frames, so the self-play window stays on top while it runs.
	get_window().always_on_top = true
	# The real mouse passes through the window, so it can't mix with the scenario's input.
	get_window().mouse_passthrough = true
	DisplayServer.window_move_to_foreground()
	await get_tree().process_frame
	_scenario.world = get_tree().current_scene
	_scenario.start()
	_seconds = float(args.get("seconds", _scenario.seconds))
	started.emit()


## A frame's cost is its CPU work: game code, from the frame's first physics tick (or its
## process step) until drawing starts, plus the renderer's CPU time. Time between frames
## won't do: macOS holds vsync on at the driver and the wait for it happens inside drawing.
## Metal reports no GPU time, so the GPU is not counted.
func _mark_frame_start() -> void:
	# A mark left from an earlier frame means that frame was never drawn (a covered window):
	# start over, or the next drawn frame would be charged for the gap.
	if _frame_start_usec == 0 or Engine.get_process_frames() > _frame_start_frame + 1:
		_frame_start_usec = Time.get_ticks_usec()
		_frame_start_frame = Engine.get_process_frames()


func _frame_drawn() -> void:
	if _frame_start_usec == 0 or _finished or _scenario == null or _scenario.world == null:
		return
	var render_ms := RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid())
	_scenario.frame((_frame_logic_usec - _frame_start_usec) / 1000.0 + render_ms)
	_frame_start_usec = 0


func _frame_logic_done() -> void:
	_frame_logic_usec = Time.get_ticks_usec()


## Watchdog: if game time stops moving (a time scale left at 0), fail instead of hanging.
func _process(_delta: float) -> void:
	if _finished or _scenario == null or _last_tick_msec == 0:
		return
	if Time.get_ticks_msec() - _last_tick_msec > STALL_SECONDS * 1000.0:
		_finished = true
		print("SELFPLAY FAIL after %.1fs (seed %d): game time stopped for %.0f s (time scale %s)" % [
			_time, run_seed, STALL_SECONDS, Engine.time_scale])
		_quit(1)


## Stops the music and waits for the audio thread to let go of it before quitting.
func _quit(code: int) -> void:
	Music.stop()
	for i in 2:
		await get_tree().process_frame
	get_tree().quit(code)


func _physics_process(delta: float) -> void:
	if _finished or _scenario == null or _scenario.world == null:
		return
	if delta == 0.0:
		return  # hit-stop: time scale 0 still runs ticks, but no game time passes
	_last_tick_msec = Time.get_ticks_msec()
	if not is_equal_approx(delta, 1.0 / TICKS_PER_SECOND):
		_wrong_ticks += 1
	_time += delta
	_scenario.time = _time
	_scenario.step(delta)
	if _shots != "" and _shot_index < _scenario.shot_times.size() and _time >= _scenario.shot_times[_shot_index]:
		_shot_index += 1
		_snap("%s/%s-%02d.png" % [_shots, _scenario.get_script().resource_path.get_file().get_basename(), _shot_index])
	if _time >= _seconds:
		_finish()


func _finish() -> void:
	_finished = true
	var failures := _scenario.check()
	for problem in Catalog.problems:
		failures.append("data: " + problem)
	var errors := _errors.taken()
	if not errors.is_empty():
		failures.append("%d engine or script errors, first: %s" % [errors.size(), "; ".join(errors.slice(0, 3))])
	if _wrong_ticks > 0:
		failures.append("%d ticks were not 1/%d s long" % [_wrong_ticks, TICKS_PER_SECOND])
	var verdict := "PASS" if failures.is_empty() else "FAIL"
	if not income.is_empty():
		print("INCOME ", ", ".join(income.keys().map(func(k: StringName) -> String: return "%s: %s" % [k, Money.format(income[k])])))
	print("SELFPLAY %s after %.1fs (seed %d): %s" % [verdict, _time, run_seed, _scenario.summary()])
	for f in failures:
		print("  - ", f)
	await _quit(0 if failures.is_empty() else 1)


# Saves a screenshot, or gives up after 30 frames if the window isn't drawn.
func _snap(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var drawn := [false]
	var on_draw := func() -> void: drawn[0] = true
	RenderingServer.frame_post_draw.connect(on_draw, CONNECT_ONE_SHOT)
	for i in 30:
		await get_tree().process_frame
		if drawn[0]:
			get_viewport().get_texture().get_image().save_png(path)
			print("saved ", path)
			return
	if RenderingServer.frame_post_draw.is_connected(on_draw):
		RenderingServer.frame_post_draw.disconnect(on_draw)
	print("(window hidden: no screenshot ", path.get_file(), ")")


func _args() -> Dictionary:
	var out := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		out[kv[0]] = kv[1] if kv.size() > 1 else ""
	return out
