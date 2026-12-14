class_name Fx
extends Node3D
## One-off juice in the world, decided here from Events (architecture 7.19): hit-stop,
## dust at the impact, sparks and sound. Nothing in here changes game state; with every
## switch off in Debug, a self-play run gives the same result.

const HIT_STOP := 0.05
const BREAK_STOP := 0.12
const POOL_SIZE := 32

var dust_pool: Pool
var spark_pool: Pool
var _broke_this_tick := false
var _frozen_until_ms := 0
var _scale_before_freeze := 1.0
var _freeze_id := 0
var _thawed_id := 0


func _ready() -> void:
	dust_pool = Pool.new(_make_dust, POOL_SIZE)
	spark_pool = Pool.new(_make_sparks, POOL_SIZE)
	Events.junk_hit.connect(_on_junk_hit)
	Events.smashed.connect(_on_smashed)
	Events.scrap_burst.connect(func(_at: Vector3, _m: MetalDef, _u: int) -> void: Sfx.play("clunk", 1.2))
	Events.bot_woke.connect(func(_k: StringName, _at: Vector3) -> void: Sfx.play("boing", 1.3))
	Events.bot_warning.connect(func(_k: StringName, _at: Vector3) -> void: Sfx.play("zap", 1.4))
	Events.bot_attacked.connect(func(_k: StringName, _at: Vector3) -> void: Sfx.play("clang", 0.9))
	Events.bot_broken.connect(func(_k: StringName, at: Vector3, was_asleep: bool) -> void:
		_broke_this_tick = true  # a bot breaking gets the long hit-stop, like junk
		_spark(at + Vector3(0, 0.5, 0), 20)
		Sfx.play("break", 0.8)
		if was_asleep:
			Sfx.play("sparkle"))
	Events.tank_hit.connect(func(_h: int, _m: int) -> void: Sfx.play("crack"))
	Events.tank_broken.connect(func() -> void: Sfx.play("shatter"))
	Events.fenced.connect(func(_coins: float, _cash: float) -> void: Sfx.play("collect", 0.7))
	Events.delivery_landed.connect(func(_o: OrderDef, _at: Vector3) -> void: Sfx.play("thud", 0.8))


func _physics_process(_delta: float) -> void:
	_broke_this_tick = false


## Freed mid-freeze (a new run starting) must not leave game time stopped.
func _exit_tree() -> void:
	if _freeze_id != _thawed_id:
		Engine.time_scale = _scale_before_freeze
		_thawed_id = _freeze_id


func _on_junk_hit(_kind: StringName, at: Vector3, broke: bool) -> void:
	_broke_this_tick = _broke_this_tick or broke
	_spark(at + Vector3(0, 0.4, 0), 16 if broke else 6)
	if broke:
		Sfx.play("break")
	else:
		Sfx.play("hit")


func _on_smashed(at: Vector3, things_hit: int, _combo: int) -> void:
	_puff(at)
	if things_hit > 0:
		_hit_stop(BREAK_STOP if _broke_this_tick else HIT_STOP)
	else:
		Sfx.play("thud", 1.3)


## Freezes game time for a moment on a real-time clock, then puts back the time scale it
## found (self-play's --speed, or 1). A longer freeze that starts during one replaces it;
## only the latest freeze ends it.
func _hit_stop(seconds: float) -> void:
	if not Debug.on(&"hitstop"):
		return
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	if until <= _frozen_until_ms:
		return
	if _freeze_id == _thawed_id:
		_scale_before_freeze = Engine.time_scale
	_frozen_until_ms = until
	_freeze_id += 1
	var mine := _freeze_id
	Engine.time_scale = 0.0
	await get_tree().create_timer(seconds, true, false, true).timeout
	if mine == _freeze_id:
		Engine.time_scale = _scale_before_freeze
		_thawed_id = mine


func _puff(at: Vector3) -> void:
	if not Debug.on(&"dust"):
		return
	var dust := dust_pool.take() as Node3D
	if dust == null:
		return
	dust.position = at + Vector3(0, 0.05, 0)
	dust.visible = true
	var ring := dust.get_child(0) as MeshInstance3D
	var puffs := dust.get_child(1) as CPUParticles3D
	ring.scale = Vector3(0.6, 0.05, 0.6)
	var m := ring.material_override as StandardMaterial3D
	m.albedo_color.a = 0.8
	puffs.restart()
	var tw := create_tween().set_parallel()
	tw.tween_property(ring, "scale", Vector3(1.8, 0.05, 1.8), 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.3)
	tw.chain().tween_interval(0.3)
	tw.chain().tween_callback(func() -> void:
		dust.visible = false
		dust_pool.give(dust))


func _spark(at: Vector3, count: int) -> void:
	if not Debug.on(&"dust"):
		return
	var sparks := spark_pool.take() as CPUParticles3D
	if sparks == null:
		return
	sparks.position = at
	sparks.amount = count
	sparks.restart()
	get_tree().create_timer(sparks.lifetime + 0.1, false).timeout.connect(func() -> void: spark_pool.give(sparks))


func _make_dust() -> Node3D:
	var root := Node3D.new()
	root.visible = false
	var ring := MeshInstance3D.new()
	ring.mesh = Shapes.ring(0.6, 0.75, 24, 4)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1, 0.95, 0.85, 0.0)
	ring.material_override = m
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)
	var puffs := CPUParticles3D.new()
	puffs.emitting = false
	puffs.one_shot = true
	puffs.explosiveness = 1.0
	puffs.amount = 8
	puffs.lifetime = 0.4
	puffs.mesh = Shapes.ball(0.12, 4, 6)
	puffs.direction = Vector3.UP
	puffs.spread = 80.0
	puffs.initial_velocity_min = 1.2
	puffs.initial_velocity_max = 2.2
	puffs.gravity = Vector3(0, -3, 0)
	puffs.scale_amount_curve = _fade_curve()
	puffs.color = Color(0.85, 0.8, 0.74)
	puffs.material_override = _particle_material()
	root.add_child(puffs)
	add_child(root)
	return root


func _make_sparks() -> CPUParticles3D:
	var sparks := CPUParticles3D.new()
	sparks.emitting = false
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.lifetime = 0.35
	sparks.mesh = Shapes.box(0.06, 0.06, 0.18)
	sparks.direction = Vector3.UP
	sparks.spread = 70.0
	sparks.initial_velocity_min = 4.0
	sparks.initial_velocity_max = 7.0
	sparks.gravity = Vector3(0, -18, 0)
	sparks.particle_flag_align_y = true
	sparks.scale_amount_curve = _fade_curve()
	sparks.color = Color(1.0, 0.85, 0.4)
	var m := _particle_material()
	m.emission_enabled = true
	m.emission = Color(1.0, 0.7, 0.2)
	m.emission_energy_multiplier = 2.0
	sparks.material_override = m
	add_child(sparks)
	return sparks


static func _fade_curve() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0))
	return c


static func _particle_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m
