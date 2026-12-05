extends Node2D
## One piece of junk (a tin can for now). Drops in from above, may wander or
## hop away from the hand, takes hits, shakes, and bursts into scrap when its
## health runs out. Explosive junk blows up and damages its neighbours.

signal broken(junk: Node2D)
signal landed(junk: Node2D)

const Scrap := preload("res://scrap.gd")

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
@export var radius := 52.0            ## Hit area and drawn size.
@export var color := Color(0.55, 0.6, 0.68)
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
@export var crack_color := Color(0.12, 0.12, 0.15)
## A swipe can't hit the same junk again until this many seconds pass.
@export var swipe_cooldown := 0.18

@export_group("Burst")
@export var scrap_count := 16
@export var chunk_count := 3                        ## Bigger pieces of the can (lid, sides).
@export var scrap_speed := Vector2(150, 450)        ## Min/max sideways speed of scrap.
@export var scrap_launch := Vector2(450, 950)       ## Min/max upward speed of scrap.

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


func _ready() -> void:
	health = max_health
	height = drop_height
	add_to_group("junk")
	for i in max_health - 1:
		_cracks.append_array(_make_crack())


## Junk in the air (dropping in or mid-hop) can't be hit.
func can_be_hit() -> bool:
	return height < radius * 0.5


func is_hit_by(point: Vector2, hit_radius: float) -> bool:
	return can_be_hit() and global_position.distance_to(point) <= radius + hit_radius


func is_swiped_by(from: Vector2, to: Vector2, hit_radius: float) -> bool:
	if not can_be_hit() or Time.get_ticks_msec() - _last_hit_ticks < swipe_cooldown * 1000.0:
		return false
	var closest := Geometry2D.get_closest_point_to_segment(global_position, from, to)
	return global_position.distance_to(closest) <= radius + hit_radius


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


## A jagged crack starting at the can's edge and running inward, plus one
## branch. Points are in "can space": x from -1 (left) to 1 (right),
## y from 0 (floor) to 1 (rim), so they stretch along with squash.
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
		scrap.color = color.lightened(randf_range(-0.2, 0.2))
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
	# Shadow on the floor, smaller the higher the junk is.
	var shadow_scale := clampf(1.0 - height / 800.0, 0.3, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45) * shadow_scale)
	draw_circle(Vector2.ZERO, radius * 1.1, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)

	# Placeholder tin can: a body with an oval lid, seen from an angle.
	# Squash scales it from the floor up, keeping its volume roughly the same.
	var o := _body_offset + Vector2(0, -height)
	var sx := 1.0 + _squash * 0.6
	var sy := 1.0 - _squash
	var r := radius * sx
	var body_height := radius * 1.2 * sy

	# The flash tints everything toward white.
	var body := color.darkened(0.15).lerp(Color.WHITE, _flash)
	var lid := color.lightened(0.15).lerp(Color.WHITE, _flash)
	draw_rect(Rect2(o + Vector2(-r, -body_height), Vector2(r * 2, body_height)), body)
	draw_set_transform(o, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, r, body)
	draw_set_transform(Vector2.ZERO)

	if explosive:
		# Hazard stripe around the middle (the fuse is drawn after the lid).
		var stripe := Color(1.0, 0.85, 0.2).lerp(Color.WHITE, _flash)
		draw_rect(Rect2(o + Vector2(-r, -body_height * 0.6), Vector2(r * 2, body_height * 0.2)), stripe)

	draw_set_transform(o + Vector2(0, -body_height), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, r, lid)
	draw_set_transform(Vector2.ZERO)
	if explosive:
		var fuse_base := o + Vector2(0, -body_height)
		draw_line(fuse_base, fuse_base + Vector2(8, -22), Color(0.2, 0.15, 0.1), 4.0)
		draw_circle(fuse_base + Vector2(8, -24), 6.0 + sin(Time.get_ticks_msec() * 0.03) * 2.0, Color(1.0, 0.6, 0.1))

	if flash_cracks_enabled:
		# Cracks appear in proportion to damage taken, two lines (a crack and
		# its branch) per crack.
		var shown := (max_health - maxi(health, 0)) * 2
		for i in mini(shown, _cracks.size()):
			var line := PackedVector2Array()
			for p in _cracks[i]:
				line.append(o + Vector2(p.x * r * 0.95, -p.y * body_height))
			draw_polyline(line, crack_color.lerp(Color.WHITE, _flash), 3.0 if i % 2 == 0 else 2.0)
	else:
		# Old placeholder health dots, for comparing.
		for i in max_health:
			var pip := o + Vector2((i - (max_health - 1) / 2.0) * 16.0, -radius * 1.2 - radius * 0.45 - 16.0)
			draw_circle(pip, 5.0, Color.WHITE if i < health else Color(1, 1, 1, 0.2))
