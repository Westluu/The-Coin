extends Node3D
## Bubbles' bowl, the one thing to protect. Glass with water, gravel and weed
## on a striped stand, with Bubbles swimming laps inside. hit() costs health
## (in half hearts) and leaves a crack; at 0 it breaks.

const BubblesScript := preload("res://actors/bubbles.gd")
const WATER := preload("res://art/shaders/water.gdshader")

@export var config: BowlConfig = preload("res://data/bowl.tres")

var health := 6

var _glass_root: Node3D   # the glass ball and everything in it; shakes on a hit
var _bubbles: Node3D
var _cracks: Node3D
var _centre := Vector3.ZERO
var _swim := 0.0
var _shake := 0.0
var _panic := 0.0


func _ready() -> void:
	health = config.max_health
	var r := config.radius
	_centre = Vector3(0, 0.35 + r, 0)
	_build_stand()
	_glass_root = Node3D.new()
	_glass_root.position = _centre
	add_child(_glass_root)
	_build_inside(r)
	_bubbles = BubblesScript.new()
	_glass_root.add_child(_bubbles)
	_build_glass(r)
	_cracks = Node3D.new()
	_glass_root.add_child(_cracks)


func _process(delta: float) -> void:
	_panic = maxf(_panic - delta / config.panic_time, 0.0)
	_bubbles.panic = _panic
	_swim += delta * (1.2 + _panic * 3.0)
	var lap := config.radius * 0.33
	_bubbles.position = Vector3(cos(_swim) * lap, sin(_swim * 2.3) * 0.05 + 0.02, sin(_swim) * lap * 0.75)
	_bubbles.rotation.y = -_swim - PI * 0.5 + sin(_swim * 9.0) * 0.08 * (1.0 + _panic)
	_shake = maxf(_shake - delta * 4.0, 0.0)
	var t := Time.get_ticks_msec()
	_glass_root.position = _centre + Vector3(sin(t * 0.07), 0, cos(t * 0.09)) * _shake * 0.06


## Takes `amount` half hearts. Returns true if this broke the bowl.
func hit(amount := 2) -> bool:
	if health <= 0:
		return false
	health = maxi(health - amount, 0)
	_shake = 1.0
	_panic = 1.0
	_add_crack()
	Sfx.play("crack")
	Events.bowl_hit.emit(health, config.max_health)
	Events.shake_requested.emit(0.3)
	if health == 0:
		Sfx.play("shatter")
		Events.bowl_broken.emit()
		return true
	return false


func repair() -> void:
	health = config.max_health
	for c in _cracks.get_children():
		c.queue_free()
	Events.bowl_repaired.emit(health, config.max_health)


## The middle of the glass ball, in world space (bots aim at this).
func centre() -> Vector3:
	return global_position + _centre


func _build_stand() -> void:
	Shapes.part(self, Shapes.tube(0.78, 0.32, 16), Color(0.36, 0.38, 0.44), Vector3(0, 0.16, 0))
	Shapes.part(self, Shapes.tube(0.8, 0.1, 16), Color(0.98, 0.76, 0.2), Vector3(0, 0.22, 0))
	Shapes.part(self, Shapes.tube(0.62, 0.08, 16), Color(0.28, 0.29, 0.34), Vector3(0, 0.36, 0))


func _build_inside(r: float) -> void:
	var level := r * 0.5   # water line above the centre
	var water := MeshInstance3D.new()
	water.mesh = Shapes.ball(r * 0.95, 16, 24)
	var wm := ShaderMaterial.new()
	wm.shader = WATER
	wm.set_shader_parameter("level", level)
	wm.render_priority = 1
	water.material_override = wm
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glass_root.add_child(water)
	# The surface must be see-through, or a high camera can't see the fish.
	var surface := MeshInstance3D.new()
	surface.mesh = Shapes.tube(sqrt(pow(r * 0.95, 2) - level * level), 0.01, 24)
	var sm := StandardMaterial3D.new()
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(0.7, 0.95, 1.0, 0.18)
	sm.roughness = 0.05
	sm.render_priority = 1
	surface.material_override = sm
	surface.position = Vector3(0, level, 0)
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glass_root.add_child(surface)
	var gravel := Shapes.part(_glass_root, Shapes.ball(r * 0.75, 4, 12), Color(0.93, 0.84, 0.62), Vector3(0, -r * 0.78, 0))
	gravel.scale = Vector3(1, 0.3, 1)
	Models.spawn("survival-kit/rock-a", _glass_root, Vector3(-0.32, -0.6, -0.15), 0, 0.5)
	Models.spawn("survival-kit/rock-c", _glass_root, Vector3(0.34, -0.6, -0.2), 40, 0.45)
	for at: Vector3 in [Vector3(-0.35, -0.55, -0.2), Vector3(0.38, -0.55, 0.18), Vector3(0.05, -0.55, -0.4)]:
		for i in 3:
			var blade := Shapes.part(_glass_root, Shapes.capsule(0.035, 0.3), Color(0.3, 0.72, 0.32), at + Vector3(i * 0.05 - 0.05, 0.12, 0))
			blade.rotation_degrees = Vector3(randf_range(-15, 15), 0, randf_range(-20, 20))


func _build_glass(r: float) -> void:
	# Drawn after the water (render_priority) so both show.
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.85, 0.96, 1.0, 0.16)
	glass.roughness = 0.04
	glass.metallic_specular = 0.9
	glass.rim_enabled = true
	glass.rim = 0.6
	glass.rim_tint = 0.2
	glass.render_priority = 2
	var ball := MeshInstance3D.new()
	ball.mesh = Shapes.ball(r, 16, 24)
	ball.material_override = glass
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glass_root.add_child(ball)
	var lip := MeshInstance3D.new()
	lip.mesh = Shapes.ring(r * 0.55, r * 0.62, 24, 6)
	lip.material_override = glass
	lip.position = Vector3(0, r * 0.8, 0)
	_glass_root.add_child(lip)


func _add_crack() -> void:
	# A jagged white line on the glass, on the side facing the camera.
	var crack := Node3D.new()
	var dir := Vector3(randf_range(-0.8, 0.8), randf_range(-0.3, 0.6), 1.0).normalized()
	crack.position = dir * (config.radius + 0.005)
	_cracks.add_child(crack)
	crack.look_at(crack.global_position + dir, Vector3.UP)
	var at := Vector2.ZERO
	var angle := randf() * TAU
	for i in 4:
		var length := randf_range(0.08, 0.16)
		var seg := Shapes.part(crack, Shapes.box(length, 0.012, 0.004), Color.WHITE, Vector3.ZERO, 0.4)
		var step := Vector2.from_angle(angle) * length
		seg.position = Vector3(at.x + step.x * 0.5, at.y + step.y * 0.5, 0)
		seg.rotation.z = angle
		at += step
		angle += randf_range(-0.9, 0.9)
