extends Node
## Self-play: runs a scripted scenario instead of a person, then quits with a
## summary. Does nothing unless the game is started with --selfplay:
##
##   godot --path game -- --selfplay=look --seconds=12 --shots=/some/folder
##
## Options (after the "--"):
##   --selfplay=<name>   a scenario in tests/selfplay/scenarios/<name>.gd
##   --seconds=N         how long to run (default: the scenario's own)
##   --shots=<folder>    save screenshots at the scenario's shot times
##   --cam=x,y,z,tx,ty,tz  move the camera (close-ups)
##   --sound             don't mute
##
## Prints "SELFPLAY PASS" or "SELFPLAY FAIL" with the scenario's summary, and
## exits with code 0 or 1, so it can run in a script or CI.

var _scenario: SelfPlayScenario
var _seconds := 0.0
var _time := 0.0
var _shots := ""
var _shot_index := 0
var _finished := false


func _ready() -> void:
	var args := _args()
	if not args.has("selfplay"):
		set_process(false)
		return
	var path := "res://tests/selfplay/scenarios/%s.gd" % args["selfplay"]
	if not ResourceLoader.exists(path):
		push_error("no scenario " + path)
		get_tree().quit(1)
		return
	_scenario = load(path).new()
	_shots = args.get("shots", "")
	if not args.has("sound"):
		AudioServer.set_bus_mute(0, true)
	# macOS doesn't draw covered windows, so keep this one on top.
	get_window().always_on_top = true
	DisplayServer.window_move_to_foreground()
	await get_tree().process_frame
	var world := get_tree().current_scene
	if args.has("cam"):
		var v: PackedFloat64Array = String(args["cam"]).split_floats(",")
		var cam := world.get_node("Camera") as Camera3D
		cam.position = Vector3(v[0], v[1], v[2])
		cam.look_at(Vector3(v[3], v[4], v[5]))
	_scenario.world = world
	_scenario.start()
	_seconds = float(args.get("seconds", _scenario.seconds))


func _process(delta: float) -> void:
	if _finished or _scenario == null or _scenario.world == null:
		return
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
	var verdict := "PASS" if failures.is_empty() else "FAIL"
	print("SELFPLAY %s after %.1fs: %s" % [verdict, _time, _scenario.summary()])
	for f in failures:
		print("  - ", f)
	get_tree().quit(0 if failures.is_empty() else 1)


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
