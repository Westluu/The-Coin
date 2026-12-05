extends Node2D
## Bubbles' fishbowl on its stand, and Bubbles himself.
## Hits crack the bowl. When it breaks, Bubbles flops onto the floor and you
## have a few seconds to drag him into the water bucket. Nobody dies: if you
## don't make it, he flops back by himself, but he's grumpier for longer and
## the repair costs more. Small cracks mend slowly between waves.

signal broke
signal rescued
signal rescue_failed

const Layout := preload("res://layout.gd")

enum State { OK, FLOPPING, RESCUED, FAILED }

@export var max_health := 3
@export var bowl_radius := 62.0
## Seconds you have to get Bubbles into water.
@export var rescue_time := 5.0
## Seconds between mending one crack, while no wave is on.
@export var mend_time := 15.0

var health := 3
var state := State.OK
## Where Bubbles is when he's out of the bowl (global position).
var fish_position := Vector2.ZERO
var fish_held := false
var rescue_left := 0.0
var grumpy_left := 0.0
var mending := true

var _time := 0.0
var _flop_vel := Vector2.ZERO
var _flop_height := 0.0
var _flop_vspeed := 0.0
var _hit_flash := 0.0
var _mend_timer := 0.0
var _speech := ""
var _speech_left := 0.0
var _cracks: Array[PackedVector2Array] = []

const BOWL_CENTER := Vector2(0, -150)   # Local: bowl sits on a stand.


func _ready() -> void:
	health = max_health
	for i in max_health:
		_cracks.append(_make_crack())


func bowl_point() -> Vector2:
	return to_global(BOWL_CENTER)


func is_on_bowl(point: Vector2) -> bool:
	return point.distance_to(bowl_point()) < bowl_radius + 20.0 or Rect2(global_position + Vector2(-50, -100), Vector2(100, 100)).has_point(point)


func is_on_fish(point: Vector2) -> bool:
	return state == State.FLOPPING and point.distance_to(fish_position + Vector2(0, -_flop_height)) < 60.0


func say(text: String, seconds := 2.5) -> void:
	_speech = text
	_speech_left = seconds


func hit() -> void:
	if state != State.OK:
		return
	health -= 1
	_hit_flash = 1.0
	_mend_timer = 0.0
	if health <= 0:
		_break()


func _break() -> void:
	state = State.FLOPPING
	rescue_left = rescue_time
	fish_position = global_position + Vector2(50, 20)
	_flop_vspeed = 500.0
	_flop_height = 120.0
	_flop_vel = Vector2(randf_range(-80, 80), randf_range(-30, 60))
	broke.emit()


## Let go of Bubbles: in the bucket he's rescued, anywhere else he keeps flopping.
func release_fish() -> void:
	fish_held = false
	if state == State.FLOPPING and fish_position.distance_to(Layout.BUCKET) < 90.0:
		state = State.RESCUED
		fish_position = Layout.BUCKET
		rescued.emit()


## Glue the bowl back together and put Bubbles back in it.
func repair(grumpy_seconds: float) -> void:
	health = max_health
	state = State.OK
	fish_held = false
	grumpy_left = grumpy_seconds


func is_grumpy() -> bool:
	return grumpy_left > 0.0


func _process(delta: float) -> void:
	_time += delta
	# Out of the bowl, Bubbles is drawn on top of everything so he's never hidden.
	z_index = 0 if state == State.OK else 15
	_hit_flash = maxf(_hit_flash - delta * 4.0, 0.0)
	_speech_left = maxf(_speech_left - delta, 0.0)
	grumpy_left = maxf(grumpy_left - delta, 0.0)
	if state == State.OK and health < max_health and mending:
		_mend_timer += delta
		if _mend_timer >= mend_time:
			_mend_timer = 0.0
			health += 1
	if state == State.FLOPPING:
		rescue_left -= delta
		if not fish_held:
			# Flop: little hops in random directions.
			_flop_vspeed -= 1600.0 * delta
			_flop_height += _flop_vspeed * delta
			fish_position += _flop_vel * delta
			if _flop_height <= 0.0:
				_flop_height = 0.0
				_flop_vspeed = randf_range(250, 420)
				_flop_vel = Vector2(randf_range(-90, 90), randf_range(-50, 50))
			fish_position = Layout.clamp_to_room(fish_position, 30.0)
		else:
			_flop_height = 20.0
		if rescue_left <= 0.0:
			state = State.FAILED
			fish_held = false
			rescue_failed.emit()
	queue_redraw()


func _make_crack() -> PackedVector2Array:
	var angle := randf() * TAU
	var p := BOWL_CENTER + Vector2.from_angle(angle) * bowl_radius * 0.95
	var line := PackedVector2Array([p])
	for i in 4:
		p += (BOWL_CENTER - p).normalized().rotated(randf_range(-0.7, 0.7)) * randf_range(12, 20)
		line.append(p)
	return line


func _draw() -> void:
	# Stand: a little table.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 70.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-40, -88, 10, 88), Color(0.45, 0.3, 0.2))
	draw_rect(Rect2(30, -88, 10, 88), Color(0.45, 0.3, 0.2))
	draw_set_transform(Vector2(0, -88), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 60.0, Color(0.55, 0.38, 0.25))
	draw_set_transform(Vector2.ZERO)

	var broken := state != State.OK
	# The bowl: water and glass. Broken, it's an empty jagged shell.
	if not broken:
		var water := Color(0.35, 0.65, 0.95, 0.75).lerp(Color(1, 0.4, 0.4, 0.8), _hit_flash)
		draw_circle(BOWL_CENTER + Vector2(0, 8), bowl_radius - 6.0, water)
		if state == State.OK:
			_draw_fish(BOWL_CENTER + Vector2(sin(_time * 1.3) * 22.0, cos(_time * 0.9) * 8.0), sin(_time * 1.3 + 1.5) > 0.0, 1.0)
		draw_arc(BOWL_CENTER, bowl_radius, 0.0, TAU, 48, Color(0.85, 0.95, 1.0, 0.8), 4.0)
		draw_arc(BOWL_CENTER, bowl_radius * 0.8, -2.4, -1.6, 12, Color(1, 1, 1, 0.6), 4.0)
		for i in max_health - health:
			draw_polyline(_cracks[i], Color(1, 1, 1, 0.9), 3.0)
	else:
		var shards := PackedVector2Array()
		for i in 9:
			var a := PI + i * PI / 8.0
			var r := bowl_radius * (1.0 if i % 2 == 0 else 0.65)
			shards.append(BOWL_CENTER + Vector2.from_angle(a) * Vector2(r, r * 0.4) + Vector2(0, 30))
		draw_polyline(shards, Color(0.85, 0.95, 1.0, 0.8), 4.0)

	# Water bucket (only drawn by the tank so it moves with the scene; it stays put).
	var bucket := to_local(Layout.BUCKET)
	draw_set_transform(bucket, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 55.0, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(bucket + Vector2(-45, -70), Vector2(90, 70)), Color(0.55, 0.58, 0.62))
	draw_set_transform(bucket + Vector2(0, -70), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 45.0, Color(0.3, 0.55, 0.9))
	draw_set_transform(Vector2.ZERO)
	var font := ThemeDB.fallback_font
	draw_string(font, bucket + Vector2(-60, 28), "WATER", HORIZONTAL_ALIGNMENT_CENTER, 120, 20, Color(0.7, 0.85, 1.0, 0.8))

	# Bubbles out of the bowl.
	match state:
		State.FLOPPING:
			var p := to_local(fish_position) + Vector2(0, -_flop_height)
			draw_set_transform(to_local(fish_position), 0.0, Vector2(1.0, 0.4))
			draw_circle(Vector2.ZERO, 28.0, Color(0, 0, 0, 0.25))
			draw_set_transform(Vector2.ZERO)
			_draw_fish(p, int(_time * 6.0) % 2 == 0, 1.2, sin(_time * 20.0) * 0.5)
			# Rescue countdown ring and an arrow toward the water.
			var k := rescue_left / rescue_time
			draw_arc(p, 50.0, -PI / 2.0, -PI / 2.0 + TAU * k, 32, Color(1, 0.3, 0.3) if k < 0.4 else Color(1, 0.85, 0.3), 6.0)
			var to_bucket := (bucket - p).normalized()
			var tip := p + to_bucket * 85.0
			draw_line(p + to_bucket * 55.0, tip, Color(0.5, 0.8, 1.0), 6.0)
			draw_colored_polygon(PackedVector2Array([tip + to_bucket * 16.0, tip + to_bucket.orthogonal() * 12.0, tip - to_bucket.orthogonal() * 12.0]), Color(0.5, 0.8, 1.0))
			draw_string_outline(font, p + Vector2(-150, -70), "SAVE BUBBLES!", HORIZONTAL_ALIGNMENT_CENTER, 300, 30, 6, Color.BLACK)
			draw_string(font, p + Vector2(-150, -70), "SAVE BUBBLES!", HORIZONTAL_ALIGNMENT_CENTER, 300, 30, Color(1, 0.85, 0.3))
		State.RESCUED:
			_draw_fish(bucket + Vector2(sin(_time * 2.0) * 12.0, -78), sin(_time * 2.0 + 1.5) > 0.0, 0.8)
		State.FAILED:
			_draw_fish(BOWL_CENTER + Vector2(0, 30), true, 1.0, 0.8)

	# Speech bubble.
	if _speech_left > 0.0:
		var anchor := BOWL_CENTER + Vector2(0, -bowl_radius - 20)
		if state == State.FLOPPING:
			anchor = to_local(fish_position) + Vector2(0, -_flop_height - 110)
		elif state == State.RESCUED:
			anchor = bucket + Vector2(0, -140)
		var size := font.get_string_size(_speech, HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
		var box := Rect2(anchor + Vector2(-size.x / 2.0 - 12, -size.y - 14), size + Vector2(24, 18))
		draw_rect(box, Color(1, 1, 1, 0.95))
		draw_colored_polygon(PackedVector2Array([anchor + Vector2(-8, 4), anchor + Vector2(8, 4), anchor + Vector2(0, 18)]), Color(1, 1, 1, 0.95))
		draw_string(font, box.position + Vector2(12, size.y + 2), _speech, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.1, 0.1, 0.15))


## Bubbles: a smug orange goldfish with a half-closed eye. Grumpy, he scowls.
func _draw_fish(at: Vector2, facing_right: bool, size: float, tilt := 0.0) -> void:
	var dir := 1.0 if facing_right else -1.0
	draw_set_transform(at, tilt, Vector2(dir * size, size))
	var body := Color(1.0, 0.55, 0.15)
	draw_colored_polygon(PackedVector2Array([Vector2(-18, 0), Vector2(-36, -14), Vector2(-36, 14)]), body.darkened(0.15))
	draw_set_transform(at, tilt, Vector2(dir * size, size * 0.7))
	draw_circle(Vector2.ZERO, 22.0, body)
	draw_set_transform(at, tilt, Vector2(dir * size, size))
	draw_circle(Vector2(9, -4), 6.0, Color.WHITE)
	draw_circle(Vector2(10, -4), 3.0, Color.BLACK)
	if is_grumpy():
		draw_line(Vector2(2, -13), Vector2(15, -8), Color(0.3, 0.1, 0.0), 3.0)   # Angry brow.
	else:
		draw_line(Vector2(3, -8), Vector2(15, -8), body.darkened(0.3), 3.0)      # Smug half-lid.
	draw_line(Vector2(12, 6), Vector2(18, 5 if not is_grumpy() else 8), Color(0.4, 0.15, 0.0), 2.0)
	draw_set_transform(Vector2.ZERO)
