extends Node3D
## The low-poly 3D workshop: the junkyard seen from a tilted camera, Bubbles'
## bowl in the middle, scrap bots rolling in from the edges, and you as a giant
## glove with a mallet. Click to smash bots; sweep the glove over coins to
## collect them. If the bowl breaks, click to start again.
##
## Scripted runs (no mouse needed), for checks and screenshots:
##   LP_PLAY=<seconds>  an auto-player smashes bots for that long, then quits
##   LP_SHOT=<folder>   also saves screenshots there while it plays
##   LP_CAM=x,y,z,tx,ty,tz  moves the camera, for close-ups

const SPAWN_POINTS := [Vector3(-9.0, 0, -2.0), Vector3(9.0, 0, -1.0), Vector3(-9.0, 0, 3.0), Vector3(9.0, 0, 3.5), Vector3(-4.0, 0, 5.8), Vector3(3.5, 0, 5.8), Vector3(-1.0, 0, -5.4)]

var coins := 0
var smashed := 0

var _camera: Camera3D
var _yard: Node3D
var _bowl: Node3D
var _hand: Node3D
var _hud: CanvasLayer
var _bots: Array[Node3D] = []
var _spawn_wait := 2.0
var _time := 0.0
var _trauma := 0.0
var _over := false
var _music: AudioStreamPlayer
var _auto := -1.0          # seconds of scripted play left, < 0 = off
var _shots := ""
var _shot_times := [2.5, 9.0, 16.0, 24.0]


func _ready() -> void:
	randomize()
	_environment()
	_camera = Camera3D.new()
	_camera.fov = 34.0
	_camera.position = Vector3(0, 11.5, 11.0)
	add_child(_camera)
	_camera.look_at(Vector3(0, 0, -0.2))
	var cam := OS.get_environment("LP_CAM")   # "x,y,z,tx,ty,tz": a close-up for checks
	if cam != "":
		var v := cam.split_floats(",")
		_camera.position = Vector3(v[0], v[1], v[2])
		_camera.look_at(Vector3(v[3], v[4], v[5]))
	_yard = preload("res://yard.gd").new()
	add_child(_yard)
	_bowl = preload("res://bowl.gd").new()
	_bowl.position = Vector3(0, 0, 0.4)
	add_child(_bowl)
	_bowl.broken.connect(_on_broken)
	_hand = preload("res://hand.gd").new()
	add_child(_hand)
	_hand.slammed.connect(_on_slam)
	_hud = preload("res://hud.gd").new()
	add_child(_hud)
	_hud.set_health(_bowl.health, _bowl.max_health)
	_music = AudioStreamPlayer.new()
	_music.stream = load("res://music/workshop.ogg")
	_music.volume_db = -12.0
	add_child(_music)
	_music.play()
	_music.finished.connect(_music.play)
	if OS.get_environment("LP_PLAY") != "":
		_auto = float(OS.get_environment("LP_PLAY"))
		_shots = OS.get_environment("LP_SHOT")
		if OS.get_environment("LP_SOUND") == "":
			AudioServer.set_bus_mute(0, true)
		# Keep the window drawn: macOS skips drawing covered windows.
		get_window().always_on_top = true
		DisplayServer.window_move_to_foreground()


func _environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.36, 0.6, 0.92)
	sky_mat.sky_horizon_color = Color(0.75, 0.86, 0.95)
	sky_mat.ground_horizon_color = Color(0.75, 0.8, 0.85)
	sky_mat.ground_bottom_color = Color(0.45, 0.5, 0.55)
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.4
	env.ssao_enabled = true
	env.ssao_radius = 0.8
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.05
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.05
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 40.0
	sun.rotation_degrees = Vector3(-55, -35, 0)
	add_child(sun)


func _process(delta: float) -> void:
	_time += delta
	if _auto >= 0.0:
		_auto_play(delta)
	elif not _over:
		_hand.target = _ground_under(get_viewport().get_mouse_position())
	_shake(delta)
	_bots = _bots.filter(func(b): return is_instance_valid(b))
	if _over:
		return
	_spawn_wait -= delta
	var most := 3 + int(_time / 20.0)
	if _spawn_wait <= 0.0 and _bots.size() < most:
		_spawn_wait = maxf(3.2 - _time * 0.03, 1.1) * randf_range(0.8, 1.2)
		_spawn()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _over:
			get_tree().reload_current_scene()
		else:
			_hand.swing()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_M:
		AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))


func _ground_under(screen: Vector2) -> Vector3:
	var from := _camera.project_ray_origin(screen)
	var dir := _camera.project_ray_normal(screen)
	if absf(dir.y) < 0.001:
		return _hand.target
	var p := from + dir * (-from.y / dir.y)
	return Vector3(clampf(p.x, -9.5, 9.5), 0, clampf(p.z, -6.0, 6.2))


func _spawn() -> void:
	var bot: Node3D = preload("res://bot.gd").new()
	var roll := randf()
	var kind: int = 0 if roll < 0.35 else (1 if roll < 0.85 or _time < 30.0 else 2)
	add_child(bot)
	bot.setup(kind, _bowl)
	bot.position = SPAWN_POINTS.pick_random() + Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5))
	bot.died.connect(_on_bot_died)
	_bots.append(bot)
	Sfx.play("boing", 0.8)


func _on_slam(at: Vector3) -> void:
	_trauma = minf(_trauma + 0.35, 1.0)
	_dust(at)
	var hit_any := false
	for b in _bots:
		if not is_instance_valid(b):
			continue
		var d: Vector3 = b.global_position - at
		d.y = 0
		if d.length() < _hand.reach + 0.25 * b.scale.x:
			hit_any = true
			b.smash(at)
	Sfx.play("hit" if hit_any else "thud")
	if hit_any:
		_trauma = minf(_trauma + 0.25, 1.0)


func _on_bot_died(bot: Node3D) -> void:
	smashed += 1
	_trauma = minf(_trauma + 0.3, 1.0)
	Sfx.play("break")
	Debris.burst(self, bot.global_position, bot.STYLE[bot.kind].body)
	for i in bot.coins:
		var c: Node3D = preload("res://coin.gd").new()
		c.hand = _hand
		c.position = bot.global_position + Vector3(0, 0.6, 0)
		add_child(c)
		c.collected.connect(_on_coin)


func _on_coin() -> void:
	coins += 1
	_hud.set_coins(coins)


func _on_broken() -> void:
	_over = true
	_hud.set_health(0, _bowl.max_health)
	_hud.show_message("THE BOWL BROKE!\nBubbles is flopping about, furious.\n\nClick to try again.")
	for b in _bots:
		if is_instance_valid(b):
			b.set_process(false)


func _physics_process(_delta: float) -> void:
	_hud.set_health(_bowl.health, _bowl.max_health)


func _shake(delta: float) -> void:
	_trauma = maxf(_trauma - delta * 2.2, 0.0)
	var k := _trauma * _trauma
	_camera.h_offset = sin(_time * 53.0) * k * 0.18
	_camera.v_offset = cos(_time * 47.0) * k * 0.18


func _dust(at: Vector3) -> void:
	# A flat ring that spreads out, and puffs of dust.
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.6
	torus.outer_radius = 0.75
	torus.rings = 24
	torus.ring_segments = 4
	ring.mesh = torus
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1, 0.95, 0.85, 0.8)
	ring.material_override = m
	ring.position = at + Vector3(0, 0.05, 0)
	ring.scale = Vector3(0.6, 0.05, 0.6)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	var tw := create_tween().set_parallel()
	tw.tween_property(ring, "scale", Vector3(1.8, 0.05, 1.8), 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.3)
	tw.chain().tween_callback(ring.queue_free)
	for i in 8:
		var puff := Kit.part(self, Kit.ball(0.12, 4, 6), Color(0.85, 0.8, 0.74))
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0 + randf() * 0.4)
		puff.position = at + dir * 0.5 + Vector3(0, 0.1, 0)
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var t := create_tween().set_parallel()
		t.tween_property(puff, "position", puff.position + dir * randf_range(0.5, 0.9) + Vector3(0, 0.35, 0), 0.4).set_ease(Tween.EASE_OUT)
		t.tween_property(puff, "scale", Vector3.ONE * 0.05, 0.4).set_ease(Tween.EASE_IN)
		t.chain().tween_callback(puff.queue_free)


# --- Scripted play -----------------------------------------------------------

var _auto_wait := 0.0
var _shot_index := 0


func _auto_play(delta: float) -> void:
	_auto -= delta
	if _shots != "" and _shot_index < _shot_times.size() and _time >= _shot_times[_shot_index]:
		_shot_index += 1
		_snap("%s/%02d.png" % [_shots, _shot_index])
	if _auto <= 0.0:
		print("scripted run: %.0fs, smashed %d bots, %d coins, bowl %d/%d, over=%s" % [_time, smashed, coins, _bowl.health, _bowl.max_health, _over])
		get_tree().quit()
		return
	if _over:
		return
	# Go for the bot nearest the bowl; sweep over coins on the way.
	var goal := Vector3(0, 0, 2.5)
	var best := INF
	for b in _bots:
		if is_instance_valid(b):
			var d: float = b.global_position.distance_to(_bowl.global_position)
			if d < best:
				best = d
				goal = b.global_position
	if best == INF:
		for c in get_children():
			if c.get_script() == preload("res://coin.gd"):
				goal = c.global_position
				break
	goal.y = 0
	_hand.target = _hand.target.move_toward(goal, delta * 14.0)
	_auto_wait -= delta
	if best > 3.2 and best < INF:
		goal = (goal + _bowl.global_position) * 0.5   # wait for it, nearer the bowl
		goal.y = 0
	if best <= 3.2 and _hand.target.distance_to(goal) < 0.4 and _auto_wait <= 0.0:
		_auto_wait = 0.45
		_hand.swing()


func _snap(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path)
