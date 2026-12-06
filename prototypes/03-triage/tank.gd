extends Node2D
## Bubbles' fishbowl on its stand, and Bubbles himself.
## The bowl has 3 hearts. Most attacks cost a heart, a rusted bot's tap costs
## half. Every hit cracks it; at 0 it shatters and the game is over: Bubbles
## flops on the floor yelling at you. Cracks don't mend on
## their own: pay to fix one with the sign under the stand (costs coins
## here, standing in for cash until there's a casino).

signal broke

enum State { OK, BROKEN }

## Health is counted in half-hearts: 6 = 3 hearts.
@export var max_health := 6
@export var bowl_radius := 62.0

var health := 6
var state := State.OK
## 0 to 1: how far a sponge-bot has drunk toward its next hit. Lowers the water.
var drained := 0.0
## Shown on the repair sign. Set by triage.
var repair_cost := 25

var _time := 0.0
var _fish_position := Vector2.ZERO   # Local, once he's out of the bowl.
var _flop_vel := Vector2.ZERO
var _flop_height := 0.0
var _flop_vspeed := 0.0
var _hit_flash := 0.0
var _speech := ""
var _speech_left := 0.0
var _cracks: Array[PackedVector2Array] = []

const BOWL_CENTER := Vector2(0, -150)   # Local: bowl sits on a stand.
const SIGN := Rect2(-90, 16, 180, 40)  # Local: the repair sign under the stand.


func _ready() -> void:
	health = max_health
	for i in max_health:
		_cracks.append(_make_crack())


func bowl_point() -> Vector2:
	return to_global(BOWL_CENTER)


func is_on_bowl(point: Vector2) -> bool:
	return point.distance_to(bowl_point()) < bowl_radius + 20.0 or Rect2(global_position + Vector2(-50, -100), Vector2(100, 100)).has_point(point)


func can_repair() -> bool:
	return state == State.OK and health < max_health


func is_on_repair_sign(point: Vector2) -> bool:
	return can_repair() and Rect2(global_position + SIGN.position, SIGN.size).grow(8.0).has_point(point)


func say(text: String, seconds := 2.5) -> void:
	_speech = text
	_speech_left = seconds


## Damage in half-hearts: 2 = a whole heart.
func hit(halves := 2) -> void:
	if state != State.OK:
		return
	health -= halves
	_hit_flash = 1.0
	if health <= 0:
		_break()


func repair_crack() -> void:
	if can_repair():
		health = mini(health + 2, max_health)   # A repair fixes a whole heart.
		_hit_flash = 0.0


func _break() -> void:
	state = State.BROKEN
	drained = 0.0
	_fish_position = BOWL_CENTER + Vector2(40, 170)
	_flop_vspeed = 500.0
	_flop_height = 120.0
	broke.emit()


func _process(delta: float) -> void:
	_time += delta
	z_index = 0 if state == State.OK else 15
	_hit_flash = maxf(_hit_flash - delta * 4.0, 0.0)
	_speech_left = maxf(_speech_left - delta, 0.0)
	if state == State.BROKEN:
		# Flop: little hops on the spot, forever. He's fine, just furious.
		_flop_vspeed -= 1600.0 * delta
		_flop_height += _flop_vspeed * delta
		_fish_position += _flop_vel * delta
		if _flop_height <= 0.0:
			_flop_height = 0.0
			_flop_vspeed = randf_range(250, 420)
			_flop_vel = Vector2(randf_range(-40, 40), randf_range(-20, 20))
		_fish_position = _fish_position.clamp(Vector2(-120, -20), Vector2(120, 80))
	queue_redraw()


func _half_dot(at: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 13:
		pts.append(at + Vector2.from_angle(PI / 2.0 + PI * i / 12.0) * r)
	return pts


## Hearts left, for text: 2.5 and so on.
func hearts_text() -> String:
	return str(health / 2) + (".5" if health % 2 == 1 else "")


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

	var font := ThemeDB.fallback_font
	if state == State.OK:
		# Water: a sponge-bot drinking lowers it.
		var water := Color(0.35, 0.65, 0.95, 0.75).lerp(Color(1, 0.4, 0.4, 0.8), _hit_flash)
		var level := 1.0 - drained * 0.6
		var r := bowl_radius - 6.0
		var surface_y := BOWL_CENTER.y + 8.0 + r - 2.0 * r * level
		var c := BOWL_CENTER + Vector2(0, 8)
		if drained <= 0.0:
			draw_circle(c, r, water)
		else:
			# The part of the circle below the water line: an arc closed by a chord.
			var a0 := asin(clampf((surface_y - c.y) / r, -1.0, 1.0))
			var pts := PackedVector2Array()
			for i in 25:
				pts.append(c + Vector2.from_angle(lerpf(a0, PI - a0, i / 24.0)) * r)
			draw_colored_polygon(pts, water)
		# Bubbles swims faster and panics as the bowl gets worse.
		var speed := 1.3 + (max_health - health) * 0.45
		var swim_y := minf(cos(_time * 0.9) * 8.0, surface_y - BOWL_CENTER.y + 14.0)
		_draw_fish(BOWL_CENTER + Vector2(sin(_time * speed) * 22.0, swim_y), sin(_time * speed + 1.5) > 0.0, 1.0)
		draw_arc(BOWL_CENTER, bowl_radius, 0.0, TAU, 48, Color(0.85, 0.95, 1.0, 0.8), 4.0)
		draw_arc(BOWL_CENTER, bowl_radius * 0.8, -2.4, -1.6, 12, Color(1, 1, 1, 0.6), 4.0)
		for i in clampi(max_health - health, 0, max_health):
			draw_polyline(_cracks[i], Color(1, 1, 1, 0.9), 3.0)
		# Hearts left, as little glass dots above the bowl; a half heart is half a dot.
		var hearts := max_health / 2
		for i in hearts:
			var at := BOWL_CENTER + Vector2((i - (hearts - 1) / 2.0) * 26.0, -bowl_radius - 18.0)
			draw_circle(at, 9.0, Color(0.3, 0.3, 0.35, 0.6))
			var filled := clampi(health - i * 2, 0, 2)
			if filled == 2:
				draw_circle(at, 9.0, Color(0.6, 0.9, 1.0))
			elif filled == 1:
				draw_colored_polygon(_half_dot(at, 9.0), Color(0.6, 0.9, 1.0))
		# Repair sign, once there's a crack.
		if can_repair():
			var pulse := 0.85 + 0.15 * sin(_time * 5.0)
			draw_rect(SIGN, Color(0.95, 0.8, 0.3) * pulse)
			draw_rect(SIGN, Color(0.3, 0.2, 0.05), false, 3.0)
			draw_string(font, SIGN.position + Vector2(0, 28), "FIX CRACK: %d" % repair_cost, HORIZONTAL_ALIGNMENT_CENTER, SIGN.size.x, 24, Color(0.2, 0.1, 0.0))
	else:
		# Shattered: an empty jagged shell and a puddle.
		var shards := PackedVector2Array()
		for i in 9:
			var a := PI + i * PI / 8.0
			var rr := bowl_radius * (1.0 if i % 2 == 0 else 0.65)
			shards.append(BOWL_CENTER + Vector2.from_angle(a) * Vector2(rr, rr * 0.4) + Vector2(0, 30))
		draw_polyline(shards, Color(0.85, 0.95, 1.0, 0.8), 4.0)
		draw_set_transform(Vector2(0, 40), 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, 120.0, Color(0.35, 0.6, 0.95, 0.45))
		draw_set_transform(Vector2.ZERO)
		draw_set_transform(_fish_position, 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, 28.0, Color(0, 0, 0, 0.25))
		draw_set_transform(Vector2.ZERO)
		_draw_fish(_fish_position + Vector2(0, -_flop_height), int(_time * 6.0) % 2 == 0, 1.2, sin(_time * 20.0) * 0.5)

	# Speech bubble.
	if _speech_left > 0.0:
		var anchor := BOWL_CENTER + Vector2(0, -bowl_radius - 34)
		if state == State.BROKEN:
			anchor = _fish_position + Vector2(0, -_flop_height - 50)
		var size := font.get_string_size(_speech, HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
		var box := Rect2(anchor + Vector2(-size.x / 2.0 - 12, -size.y - 14), size + Vector2(24, 18))
		draw_rect(box, Color(1, 1, 1, 0.95))
		draw_colored_polygon(PackedVector2Array([anchor + Vector2(-8, 4), anchor + Vector2(8, 4), anchor + Vector2(0, 18)]), Color(1, 1, 1, 0.95))
		draw_string(font, box.position + Vector2(12, size.y + 2), _speech, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.1, 0.1, 0.15))


## Bubbles: a smug orange goldfish with a half-closed eye. Out of the bowl, he's furious.
func _draw_fish(at: Vector2, facing_right: bool, size: float, tilt := 0.0) -> void:
	var dir := 1.0 if facing_right else -1.0
	var angry := state == State.BROKEN
	draw_set_transform(at, tilt, Vector2(dir * size, size))
	var body := Color(1.0, 0.55, 0.15)
	draw_colored_polygon(PackedVector2Array([Vector2(-18, 0), Vector2(-36, -14), Vector2(-36, 14)]), body.darkened(0.15))
	draw_set_transform(at, tilt, Vector2(dir * size, size * 0.7))
	draw_circle(Vector2.ZERO, 22.0, body)
	draw_set_transform(at, tilt, Vector2(dir * size, size))
	draw_circle(Vector2(9, -4), 6.0, Color.WHITE)
	draw_circle(Vector2(10, -4), 3.0, Color.BLACK)
	if angry:
		draw_line(Vector2(2, -13), Vector2(15, -8), Color(0.3, 0.1, 0.0), 3.0)   # Angry brow.
	else:
		draw_line(Vector2(3, -8), Vector2(15, -8), body.darkened(0.3), 3.0)      # Smug half-lid.
	draw_line(Vector2(12, 6), Vector2(18, 8 if angry else 5), Color(0.4, 0.15, 0.0), 2.0)
	draw_set_transform(Vector2.ZERO)
