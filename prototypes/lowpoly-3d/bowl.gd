extends Node3D
## Bubbles in his bowl, the thing the player protects. A glass sphere with
## water, gravel and weed in it, on a striped stand. Bots that reach it tap the
## glass: each tap costs half a heart and leaves a crack.

signal broken

const RADIUS := 0.8
const CENTRE := Vector3(0, 1.15, 0)

var max_health := 6   ## In half hearts: 6 = 3 hearts.
var health := 6

var _fish: Node3D
var _tail: Node3D
var _glass: MeshInstance3D
var _glass_mat: StandardMaterial3D
var _cracks: Node3D
var _swim := 0.0
var _shake := 0.0
var _panic := 0.0


func _ready() -> void:
	# Stand.
	Kit.part(self, Kit.tube(0.78, 0.32, 16), Color(0.36, 0.38, 0.44), Vector3(0, 0.16, 0))
	Kit.part(self, Kit.tube(0.8, 0.1, 16), Color(0.98, 0.76, 0.2), Vector3(0, 0.22, 0))
	Kit.part(self, Kit.tube(0.62, 0.08, 16), Color(0.28, 0.29, 0.34), Vector3(0, 0.36, 0))

	var bowl := Node3D.new()
	bowl.name = "Bowl"
	bowl.position = CENTRE
	add_child(bowl)
	# Water, gravel, rocks and weed.
	var water := MeshInstance3D.new()
	water.mesh = Kit.ball(RADIUS * 0.95, 16, 24)
	var wm := ShaderMaterial.new()
	wm.shader = preload("res://water.gdshader")
	wm.set_shader_parameter("level", RADIUS * 0.5)
	wm.render_priority = 1
	water.material_override = wm
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bowl.add_child(water)
	var surface := MeshInstance3D.new()
	surface.mesh = Kit.tube(sqrt(pow(RADIUS * 0.95, 2) - pow(RADIUS * 0.5, 2)), 0.01, 24)
	var sm := StandardMaterial3D.new()
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(0.7, 0.95, 1.0, 0.18)
	sm.roughness = 0.05
	sm.render_priority = 1
	surface.material_override = sm
	surface.position = Vector3(0, RADIUS * 0.5, 0)
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bowl.add_child(surface)
	var gravel := Kit.part(bowl, Kit.ball(0.6, 4, 12), Color(0.93, 0.84, 0.62), Vector3(0, -0.62, 0))
	gravel.scale = Vector3(1, 0.3, 1)
	Kit.spawn("survival-kit/rock-a", bowl, Vector3(-0.32, -0.6, -0.15), 0, 0.5)
	Kit.spawn("survival-kit/rock-c", bowl, Vector3(0.34, -0.6, -0.2), 40, 0.45)
	for w in [Vector3(-0.35, -0.55, -0.2), Vector3(0.38, -0.55, 0.18), Vector3(0.05, -0.55, -0.4)]:
		for i in 3:
			var blade := Kit.part(bowl, Kit.capsule(0.035, 0.3), Color(0.3, 0.72, 0.32), w + Vector3(i * 0.05 - 0.05, 0.12, 0))
			blade.rotation_degrees = Vector3(randf_range(-15, 15), 0, randf_range(-20, 20))

	_fish = _make_fish()
	bowl.add_child(_fish)

	# Glass, drawn after the water so both show.
	_glass = MeshInstance3D.new()
	_glass.mesh = Kit.ball(RADIUS, 16, 24)
	_glass_mat = StandardMaterial3D.new()
	_glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass_mat.albedo_color = Color(0.85, 0.96, 1.0, 0.16)
	_glass_mat.roughness = 0.04
	_glass_mat.metallic_specular = 0.9
	_glass_mat.rim_enabled = true
	_glass_mat.rim = 0.6
	_glass_mat.rim_tint = 0.2
	_glass_mat.render_priority = 2
	_glass.material_override = _glass_mat
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bowl.add_child(_glass)
	# The opening at the top.
	var rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = RADIUS * 0.55
	torus.outer_radius = RADIUS * 0.62
	torus.rings = 24
	torus.ring_segments = 6
	rim.mesh = torus
	rim.material_override = _glass_mat
	rim.position = Vector3(0, RADIUS * 0.8, 0)
	bowl.add_child(rim)
	_cracks = Node3D.new()
	bowl.add_child(_cracks)


func _process(delta: float) -> void:
	_panic = maxf(_panic - delta * 0.4, 0.0)
	_swim += delta * (1.2 + _panic * 3.0)
	var r := 0.26
	_fish.position = Vector3(cos(_swim) * r, sin(_swim * 2.3) * 0.05 + 0.02, sin(_swim) * r * 0.75)
	_fish.rotation.y = -_swim - PI * 0.5 + sin(_swim * 9.0) * 0.08 * (1.0 + _panic)
	_tail.rotation.y = sin(Time.get_ticks_msec() * 0.012 * (1.0 + _panic * 1.5)) * 0.5
	_shake = maxf(_shake - delta * 4.0, 0.0)
	var bowl: Node3D = $Bowl
	bowl.position = CENTRE + Vector3(sin(Time.get_ticks_msec() * 0.07), 0, cos(Time.get_ticks_msec() * 0.09)) * _shake * 0.06


## A bot tapped the glass. Returns true if the bowl broke.
func hit(amount := 1) -> bool:
	if health <= 0:
		return false
	health = maxi(health - amount, 0)
	_shake = 1.0
	_panic = 1.0
	_add_crack()
	Sfx.play("crack")
	if health == 0:
		Sfx.play("shatter")
		broken.emit()
		return true
	return false


func repair() -> void:
	health = max_health
	for c in _cracks.get_children():
		c.queue_free()


func world_centre() -> Vector3:
	return global_position + CENTRE


func _add_crack() -> void:
	# A jagged white line on the glass, on the side facing the camera.
	var crack := Node3D.new()
	var dir := Vector3(randf_range(-0.8, 0.8), randf_range(-0.3, 0.6), 1.0).normalized()
	crack.position = dir * (RADIUS + 0.005)
	_cracks.add_child(crack)
	crack.look_at(crack.global_position + crack.global_position - world_centre(), Vector3.UP)
	var at := Vector2.ZERO
	var angle := randf() * TAU
	for i in 4:
		var length := randf_range(0.08, 0.16)
		var seg := Kit.part(crack, Kit.box(length, 0.012, 0.004), Color(1, 1, 1), Vector3.ZERO, 0.4)
		var step := Vector2.from_angle(angle) * length
		seg.position = Vector3(at.x + step.x * 0.5, at.y + step.y * 0.5, 0)
		seg.rotation.z = angle
		at += step
		angle += randf_range(-0.9, 0.9)


func _make_fish() -> Node3D:
	# Bubbles: a chunky orange goldfish with big eyes, facing +X. The tail is
	# its own node so it can wag.
	var fish := Node3D.new()
	var orange := Color(1.0, 0.5, 0.12)
	var body := Kit.part(fish, Kit.ball(0.2, 6, 10), orange)
	body.scale = Vector3(1.25, 1.0, 0.85)
	var belly := Kit.part(fish, Kit.ball(0.15, 5, 8), Color(1.0, 0.78, 0.45), Vector3(0.03, -0.07, 0))
	belly.scale = Vector3(1.3, 0.8, 0.95)
	var top_fin := Kit.part(fish, Kit.ball(0.12, 4, 6), Color(1.0, 0.36, 0.1), Vector3(-0.04, 0.2, 0))
	top_fin.scale = Vector3(1.4, 0.9, 0.25)
	top_fin.rotation_degrees.z = -20
	for side in [-1, 1]:
		var side_fin := Kit.part(fish, Kit.ball(0.07, 4, 6), Color(1.0, 0.36, 0.1), Vector3(0.0, -0.09, side * 0.16))
		side_fin.scale = Vector3(1.3, 0.4, 0.9)
		var eye := Kit.part(fish, Kit.ball(0.085, 6, 10), Color(1, 1, 1), Vector3(0.14, 0.06, side * 0.11))
		Kit.part(eye, Kit.ball(0.045, 4, 8), Color(0.08, 0.08, 0.12), Vector3(0.045, 0.005, side * 0.03))
		Kit.part(eye, Kit.ball(0.015, 3, 4), Color(1, 1, 1), Vector3(0.075, 0.025, side * 0.035), 0.5)
	var mouth := Kit.part(fish, Kit.box(0.02, 0.025, 0.07), Color(0.55, 0.12, 0.1), Vector3(0.25, -0.03, 0))
	mouth.rotation_degrees.y = 0
	_tail = Node3D.new()
	_tail.position = Vector3(-0.22, 0.01, 0)
	fish.add_child(_tail)
	for up in [-1, 1]:
		var lobe := Kit.part(_tail, Kit.ball(0.12, 4, 6), Color(1.0, 0.36, 0.1), Vector3(-0.1, up * 0.07, 0))
		lobe.scale = Vector3(1.2, 0.6, 0.2)
		lobe.rotation_degrees.z = up * 30
	fish.scale = Vector3.ONE * 1.1
	return fish
