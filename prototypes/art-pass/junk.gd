extends Node2D
## One piece of junk. Drops in from above, may wander or hop away from the
## hand, takes hits, shakes, and bursts into scrap when its health runs out.
## Explosive junk blows up and damages its neighbours.

signal broken(junk: Node2D)
signal landed(junk: Node2D)

const Scrap := preload("res://scrap.gd")
const Art := preload("res://art.gd")

enum Movement { STILL, WANDER, HOP }

## Squash and stretch on hit. Press S while playing to toggle.
static var squash_enabled := true
## White flash and cracks. Press F while playing to toggle (off shows health dots).
static var flash_cracks_enabled := true
## Where the hand's shadow is. Set by main every frame, so hoppers can dodge it.
static var hand_position := Vector2.INF
## The inside of the yard fence. Junk stays inside it.
static var yard: Rect2 = preload("res://layout.gd").JUNKYARD

@export_group("Size and health")
@export var max_health := 3
@export var radius := 52.0            ## Hit area.
## Which picture in art/ it is drawn with.
@export var sprite := "junk_can"
## The colour of the scrap it bursts into.
@export var color := Color(0.9, 0.87, 0.84)
@export var explosive := false        ## Blows up when broken, damaging nearby junk.

@export_group("Movement")
@export var movement := Movement.STILL
@export var wander_speed := 50.0
## Hoppers jump away when the hand gets this close (beyond their own radius).
@export var hop_alert_distance := 110.0
@export var hop_speed := 380.0
@export var hop_cooldown := 1.0
@export var drop_height := 500.0      ## How high above the floor new junk appears.
@export var gravity := 2200.0

@export_group("Hit feedback")
@export var shake_strength := 8.0     ## How far it jolts when hit.
@export var shake_time := 0.15
@export_range(0.0, 0.8) var squash_amount := 0.35   ## How flat it gets (0.35 = 35% shorter).
@export var squash_stiffness := 600.0               ## How fast it springs back.
@export var squash_damping := 14.0                  ## Lower = more wobble.
@export var flash_time := 0.08                      ## How long the white flash takes to fade.
@export var crack_color := Color8(43, 24, 28)
## A swipe can't hit the same junk again until this many seconds pass.
@export var swipe_cooldown := 0.18

@export_group("Burst")
@export var scrap_count := 16
@export var chunk_count := 3                        ## Bigger pieces of the can (lid, sides).
@export var scrap_speed := Vector2(150, 450)        ## Min/max sideways speed of scrap.
@export var scrap_launch := Vector2(450, 950)       ## Min/max upward speed of scrap.

## Shiny junk: gold, twinkling, and it bursts straight into coins (main pays).
var shiny := false
var health: int
var height := 0.0
var _vertical_speed := 0.0
var _velocity := Vector2.ZERO
var _on_floor := false
var _wander_turn_in := 0.0
var _hop_wait := 0.0
var _shake_left := 0.0
var _body_offset := Vector2.ZERO
var _squash := 0.0          # Positive = squished flat, negative = stretched tall.
var _squash_speed := 0.0
var _flash := 0.0           # 1 = fully white, fades to 0.
var _cracks: Array[PackedVector2Array] = []
var _last_hit_ticks := -100000

## A darker steel mixed into every burst, so a pile isn't one flat colour.
const DARK_STEEL := Color(0.68, 0.64, 0.62)
const STEEL := Color(0.9, 0.87, 0.84)


func _ready() -> void:
	health = max_health
	height = drop_height
	add_to_group("junk")
	material = Art.flash_material()
	for i in max_health - 1:
		_cracks.append_array(_make_crack())


## Junk in the air (dropping in or mid-hop) can't be hit.
func can_be_hit() -> bool:
	return height < radius * 0.5


## The middle of what you aim at: a little above its feet, because the
## picture stands up from the floor.
func hit_point() -> Vector2:
	return global_position + Vector2(0, -Art.size(sprite).y * 0.3)


func is_hit_by(point: Vector2, hit_radius: float) -> bool:
	return can_be_hit() and hit_point().distance_to(point) <= radius + hit_radius


func is_swiped_by(from: Vector2, to: Vector2, hit_radius: float) -> bool:
	if not can_be_hit() or Time.get_ticks_msec() - _last_hit_ticks < swipe_cooldown * 1000.0:
		return false
	var centre := hit_point()
	var closest := Geometry2D.get_closest_point_to_segment(centre, from, to)
	return centre.distance_to(closest) <= radius + hit_radius


## Returns true if this hit broke it.
func hit(damage := 1) -> bool:
	if health <= 0:
		return false
	_last_hit_ticks = Time.get_ticks_msec()
	health -= damage
	if health <= 0:
		_burst()
		return true
	_shake_left = shake_time
	if flash_cracks_enabled:
		_flash = 1.0
	if squash_enabled:
		_squash = squash_amount
		_squash_speed = 0.0
	return false


func _process(delta: float) -> void:
	_fall(delta)
	_move(delta)

	_flash = maxf(_flash - delta / flash_time, 0.0)
	(material as ShaderMaterial).set_shader_parameter("flash", _flash)
	# Damped spring pulling the squash back to 0. It overshoots into a
	# stretch, which is what makes it feel springy rather than just shrinking.
	# Stepped in small slices so a slow frame can't make it explode.
	var left := delta
	while left > 0.0:
		var step := minf(left, 1.0 / 240.0)
		_squash_speed += (-squash_stiffness * _squash - squash_damping * _squash_speed) * step
		_squash += _squash_speed * step
		left -= step
	if _shake_left > 0.0:
		_shake_left -= delta
		var strength := shake_strength * (_shake_left / shake_time)
		_body_offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength
	else:
		_body_offset = Vector2.ZERO
	queue_redraw()


func _fall(delta: float) -> void:
	if height <= 0.0 and _vertical_speed <= 0.0:
		_on_floor = true
		return
	_vertical_speed -= gravity * delta
	height += _vertical_speed * delta
	if height <= 0.0:
		var impact := -_vertical_speed
		height = 0.0
		_vertical_speed = 0.0
		_velocity = Vector2.ZERO
		if squash_enabled:
			_squash = clampf(impact / 2500.0, 0.0, 0.45)
			_squash_speed = 0.0
		if not _on_floor:
			_on_floor = true
			landed.emit(self)


func _move(delta: float) -> void:
	if not _on_floor:
		return
	match movement:
		Movement.WANDER:
			if height == 0.0:
				_wander_turn_in -= delta
				if _wander_turn_in <= 0.0:
					_wander_turn_in = randf_range(1.5, 3.0)
					_velocity = Vector2.from_angle(randf() * TAU) * wander_speed
		Movement.HOP:
			_hop_wait = maxf(_hop_wait - delta, 0.0)
			var near := global_position.distance_to(hand_position) < radius + hop_alert_distance
			if height == 0.0 and _hop_wait == 0.0 and near:
				var away := (global_position - hand_position).normalized()
				if away == Vector2.ZERO:
					away = Vector2.RIGHT
				away = away.rotated(randf_range(-0.6, 0.6))
				_velocity = away * hop_speed
				_vertical_speed = 650.0
				height = 0.01
				_hop_wait = hop_cooldown
	position += _velocity * delta
	# Bounce off the fence.
	var inside := yard.grow(-radius)
	if position.x < inside.position.x or position.x > inside.end.x:
		_velocity.x = -_velocity.x
	if position.y < inside.position.y or position.y > inside.end.y:
		_velocity.y = -_velocity.y
	position = position.clamp(inside.position, inside.end)


## A jagged crack starting near the edge and running inward, plus one
## branch. Points are in "body space": x from -1 (left) to 1 (right),
## y from 0 (floor) to 1 (top), so they stretch along with squash.
func _make_crack() -> Array[PackedVector2Array]:
	var side := -1.0 if randf() < 0.5 else 1.0
	var point := Vector2(side, randf_range(0.25, 0.85))
	var main := PackedVector2Array([point])
	for i in randi_range(4, 6):
		point += Vector2(-side * randf_range(0.12, 0.25), randf_range(-0.15, 0.15))
		point.y = clampf(point.y, 0.05, 0.95)
		main.append(point)
	var start := main[randi_range(1, main.size() - 2)]
	var branch := PackedVector2Array([start, start + Vector2(-side * 0.15, randf_range(0.12, 0.2) * (1 if randf() < 0.5 else -1))])
	return [main, branch]


func _burst() -> void:
	for i in scrap_count:
		var scrap := Scrap.new()
		scrap.position = global_position + Vector2(randf_range(-0.5, 0.5), randf_range(-0.5, 0.5)) * radius
		scrap.velocity = Vector2.from_angle(randf() * TAU) * randf_range(scrap_speed.x, scrap_speed.y)
		scrap.vertical_speed = randf_range(scrap_launch.x, scrap_launch.y)
		scrap.height = radius * 0.6
		scrap.spin = randf_range(-12, 12)
		# Mostly bare steel, with a hint of what it came from.
		scrap.color = (DARK_STEEL if randf() < 0.3 else color.lerp(STEEL, 0.6)).lightened(randf_range(-0.1, 0.1))
		if shiny:
			scrap.color = Color8(255, 214, 96).lightened(randf_range(-0.1, 0.15))
		scrap.piece_size = randf_range(6, 12)
		get_parent().add_child(scrap)
	for i in chunk_count:
		var chunk := Scrap.new()
		chunk.position = global_position
		chunk.velocity = Vector2.from_angle(randf() * TAU) * randf_range(100, 300)
		chunk.vertical_speed = randf_range(600, 900)
		chunk.height = radius
		chunk.spin = randf_range(-8, 8)
		chunk.color = color.darkened(randf_range(0.0, 0.25))
		chunk.piece_size = minf(radius * randf_range(0.35, 0.5), 30.0)
		get_parent().add_child(chunk)
	broken.emit(self)
	queue_free()


func _draw() -> void:
	var o := _body_offset + Vector2(0, -height)
	var stretch := Vector2(1.0 + _squash * 0.6, 1.0 - _squash)
	_draw_shadow(sprite)
	Art.draw(self, sprite, o, false, stretch, Color(1.0, 0.8, 0.3) if shiny else Color.WHITE)
	if shiny:
		# Twinkles: little white crosses that wink on and off around it.
		var size := Art.size(sprite)
		var now := Time.get_ticks_msec() * 0.001
		for i in 4:
			var wink := fposmod(now * 1.3 + i * 0.37, 1.0)
			if wink > 0.45:
				continue
			var slot := int(now * 1.3 + i * 0.37) * 7 + i * 13
			var at := o + Vector2((fposmod(slot * 0.618, 1.0) - 0.5) * size.x, -fposmod(slot * 0.371, 1.0) * size.y)
			var arm := Art.TEXEL * (2.0 if wink < 0.25 else 1.0)
			draw_rect(Rect2(Art.snap(at) - Vector2(arm, Art.TEXEL * 0.5), Vector2(arm * 2.0, Art.TEXEL)), Color.WHITE)
			draw_rect(Rect2(Art.snap(at) - Vector2(Art.TEXEL * 0.5, arm), Vector2(Art.TEXEL, arm * 2.0)), Color.WHITE)
	if explosive:
		# A flickering spark on the end of the fuse.
		var tip := o + Vector2(Art.size(sprite).x * 0.36, -Art.size(sprite).y * 0.97) * stretch
		var flicker := sin(Time.get_ticks_msec() * 0.03)
		draw_circle(tip, 7.5 + flicker * 2.5, Color8(240, 70, 50))
		draw_circle(tip, 4.0 + flicker * 1.5, Color8(255, 220, 120))
	_draw_damage(sprite, o, stretch)


## Shadow on the floor, smaller the higher the junk is.
func _draw_shadow(sprite_name: String) -> void:
	var shadow_scale := clampf(1.0 - height / 800.0, 0.3, 1.0)
	Art.shadow(self, Art.size(sprite_name).x * 1.05 * shadow_scale)


func _draw_damage(sprite_name: String, o: Vector2, stretch: Vector2) -> void:
	var size := Art.size(sprite_name)
	if flash_cracks_enabled:
		# Cracks appear in proportion to damage taken, two lines (a crack and
		# its branch) per crack. They stay in the middle of the picture, so
		# they don't stick out past its edge.
		var shown := (max_health - maxi(health, 0)) * 2
		for i in mini(shown, _cracks.size()):
			var line := PackedVector2Array()
			for p in _cracks[i]:
				line.append(o + Vector2(p.x * size.x * 0.36, -(0.12 + p.y * 0.62) * size.y) * stretch)
			draw_polyline(line, crack_color, Art.TEXEL)
	else:
		# Old placeholder health dots, for comparing.
		for i in max_health:
			var pip := o + Vector2((i - (max_health - 1) / 2.0) * 16.0, -size.y - 16.0)
			draw_circle(pip, 5.0, Color.WHITE if i < health else Color(1, 1, 1, 0.2))
