extends "res://junk.gd"
## A junkbot: junk that woke up. It's smashed like any junk (same hits,
## juice and scrap burst, but more scrap), and on top it has a job. Every
## bot goes for Bubbles' bowl, each in its own way:
## - THROWER walks into range, winds up (the warning: a red arc shows where
##   the rock will land) and throws a rock at the bowl.
## - BITER runs up to the bowl, winds up with a red "!" and headbutts it.
## - RUSTED is slow, breaks in one hit and only taps the bowl for half a
##   heart. It comes in the free trickle of junk, so it's always around.
## - SPONGE latches onto the bowl and drinks. If it finishes a drink, that's
##   a hit. Smash it first to squeeze the water back.
## Bots from junk orders arrive asleep, looking like junk. They twitch now
## and then (a tell for sharp eyes), shake hard with a "!" just before
## waking (the warning), then get to work. Smashed asleep: double scrap.

signal threw(bot: Node2D, from: Vector2, to: Vector2)
signal bit(bot: Node2D)
signal drank(bot: Node2D)
signal woke(bot: Node2D)

const Layout := preload("res://layout.gd")

enum Kind { THROWER, BITER, SPONGE, RUSTED }
enum Job { WALK, WORK }

@export var kind := Kind.THROWER
@export var walk_speed := 150.0
## Thrower: seconds of wind-up before each throw. This is the warning.
@export var windup_time := 0.9
@export var throw_cooldown := 2.2
@export var throw_range := 380.0
## Biter: seconds of wind-up before each headbutt (the warning), and the rest after.
@export var bite_windup := 1.1
@export var bite_cooldown := 2.5
## Biter and rusted: damage per hit, in half-hearts (2 = a whole heart).
@export var bite_damage := 2
## Sponge: seconds to drink enough water to cost the bowl a hit.
@export var drink_time := 4.0
## Seconds of hard shaking before a sleeping bot wakes. This is the warning.
@export var twitch_time := 1.2

## Set by triage so bots know where the bowl is.
static var tank: Node2D

var job := Job.WALK
var asleep := false
var wake_in := 0.0   # Seconds until it wakes, counted once it has landed.
var napped := false  # Smashed while asleep.
var from_order := false
var drink := 0.0   # Sponge: 0 to 1 toward the next hit.
var _path: Array[Vector2] = []
var _work_timer := 0.0
var _winding := false
var _throw_target := Vector2.ZERO
var _anim := 0.0
var _lunge := 0.0   # Biter: 1 right after a headbutt, springs back to 0.
var _spot := Vector2.ZERO   # Where it stands to work, relative to the tank.


func is_bot() -> bool:
	return true


func _ready() -> void:
	super()
	add_to_group("bots")
	movement = Movement.STILL


func _process(delta: float) -> void:
	super(delta)
	_anim += delta
	_lunge = maxf(_lunge - delta * 4.0, 0.0)
	if not _on_floor or height > 0.0:
		return
	if asleep:
		wake_in -= delta
		if wake_in <= 0.0:
			asleep = false
			woke.emit(self)
		return
	match job:
		Job.WALK:
			if _path.is_empty():
				_plan_route()
			if _walk(delta):
				job = Job.WORK
				_work_timer = 0.6
		Job.WORK:
			if kind != Kind.THROWER and tank and position.distance_to(tank.global_position + _spot) > 30.0:
				job = Job.WALK   # The tank was moved: follow it.
				_winding = false
				return
			_work(delta)


## Bots walk their own routes (through the doorway too), so they skip
## junk's wandering and its junkyard fence.
func _move(_delta: float) -> void:
	pass


## Smashed while still asleep: double scrap.
func hit(damage := 1) -> bool:
	if asleep and damage >= health:
		napped = true
		scrap_count *= 2
	return super(damage)


func _plan_route() -> void:
	match kind:
		Kind.THROWER:
			var aim: Vector2 = tank.global_position if tank else Vector2.ZERO
			var dir := (global_position - aim).normalized()
			if dir == Vector2.ZERO:
				dir = Vector2.LEFT
			_path = Layout.path(global_position, Layout.clamp_to_room(aim + dir * throw_range, 60.0))
		Kind.BITER, Kind.SPONGE, Kind.RUSTED:
			# Stand right beside the bowl, on whichever side it came from.
			var side := -1.0 if global_position.x < tank.global_position.x else 1.0
			_spot = Vector2(side * (80.0 if kind == Kind.SPONGE else 95.0), -5.0 if kind == Kind.SPONGE else 25.0)
			if kind == Kind.RUSTED:
				_spot += Vector2(0, randf_range(-40, 40))   # Several can crowd round.
			_path = Layout.path(global_position, tank.global_position + _spot)


## Walks along the path. Returns true on arriving.
func _walk(delta: float, speed_scale := 1.0) -> bool:
	if _path.is_empty():
		return true
	var to := _path[0] - position
	var step := walk_speed * speed_scale * delta
	if to.length() <= step:
		position = _path[0]
		_path.pop_front()
		return _path.is_empty()
	position += to.normalized() * step
	return false


func _work(delta: float) -> void:
	_work_timer -= delta
	match kind:
		Kind.THROWER:
			if tank == null or tank.state != 0:   # Tank broken: nothing to throw at.
				_winding = false
				return
			if not _winding and _work_timer <= 0.0:
				_winding = true
				_work_timer = windup_time
				_throw_target = tank.global_position
			elif _winding and _work_timer <= 0.0:
				_winding = false
				_work_timer = throw_cooldown
				threw.emit(self, global_position + Vector2(0, -radius * 1.6), _throw_target)
		Kind.BITER, Kind.RUSTED:
			if tank == null or tank.state != 0:
				_winding = false
				return
			if not _winding and _work_timer <= 0.0:
				_winding = true
				_work_timer = bite_windup
			elif _winding and _work_timer <= 0.0:
				_winding = false
				_work_timer = bite_cooldown
				_lunge = 1.0
				bit.emit(self)
		Kind.SPONGE:
			if tank == null or tank.state != 0:
				return
			drink += delta / drink_time
			tank.drained = maxf(tank.drained, drink)
			if drink >= 1.0:
				drink = 0.0
				tank.drained = 0.0
				drank.emit(self)


## Smashed: a sponge squeezes its water back into the bowl.
func _exit_tree() -> void:
	if kind == Kind.SPONGE and tank and is_instance_valid(tank):
		tank.drained = 0.0


func _draw() -> void:
	if asleep:
		_draw_asleep()
		return
	# Shadow.
	var shadow_scale := clampf(1.0 - height / 800.0, 0.3, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45) * shadow_scale)
	draw_circle(Vector2.ZERO, radius * 1.1, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)

	var o := _body_offset + Vector2(0, -height)
	if (kind == Kind.BITER or kind == Kind.RUSTED) and tank:
		var toward := (tank.global_position - global_position).normalized()
		o += toward * (_lunge * 30.0 - (14.0 if _winding else 0.0))   # Lean back, then lunge.
	if job == Job.WALK:
		o.y -= absf(sin(_anim * 12.0)) * 6.0   # Waddle.
	var puff := 1.0 + drink * 0.35 if kind == Kind.SPONGE else 1.0   # Swells as it drinks.
	var sx := (1.0 + _squash * 0.6) * puff
	var sy := 1.0 - _squash
	var r := radius * sx
	var body_height := radius * 1.3 * sy
	var body := color.darkened(0.1).lerp(Color.WHITE, _flash)
	var top := color.lightened(0.2).lerp(Color.WHITE, _flash)

	# Little legs.
	var step := sin(_anim * 12.0) * 6.0 if job != Job.WORK else 0.0
	draw_line(o + Vector2(-r * 0.4, 0), o + Vector2(-r * 0.4 + step, 10), Color(0.2, 0.2, 0.22), 5.0)
	draw_line(o + Vector2(r * 0.4, 0), o + Vector2(r * 0.4 - step, 10), Color(0.2, 0.2, 0.22), 5.0)

	draw_rect(Rect2(o + Vector2(-r, -body_height), Vector2(r * 2, body_height)), body)
	draw_set_transform(o, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, r, body)
	draw_set_transform(o + Vector2(0, -body_height), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, r, top)
	draw_set_transform(Vector2.ZERO)

	# Cracks from damage, as on junk.
	if flash_cracks_enabled:
		var shown := (max_health - maxi(health, 0)) * 2
		for i in mini(shown, _cracks.size()):
			var line := PackedVector2Array()
			for p in _cracks[i]:
				line.append(o + Vector2(p.x * r * 0.95, -p.y * body_height))
			draw_polyline(line, crack_color, 3.0)

	# Googly eyes, looking where it's going (or at the tank).
	var look := Vector2.RIGHT
	if not _path.is_empty():
		look = (_path[0] - position).normalized()
	elif tank:
		look = (tank.global_position - global_position).normalized()
	var eye_y := -body_height * 0.62
	for side in [-1.0, 1.0]:
		var e: Vector2 = o + Vector2(side * r * 0.38, eye_y)
		draw_circle(e, r * 0.26, Color.WHITE)
		draw_circle(e + look * r * 0.1, r * 0.12, Color.BLACK)

	var font := ThemeDB.fallback_font
	var head := o + Vector2(0, -body_height)
	match kind:
		Kind.THROWER:
			# Arm with a rock. Winding up: arm back, big red "!" and the arc.
			var arm_angle := -2.4 if _winding else -0.6
			var shoulder := o + Vector2(r * 0.9, -body_height * 0.7)
			var hand := shoulder + Vector2.from_angle(arm_angle) * r * 1.1
			draw_line(shoulder, hand, Color(0.3, 0.3, 0.32), 7.0)
			if _winding or (job == Job.WORK and _work_timer < 0.3):
				draw_circle(hand, 14.0, Color(0.45, 0.4, 0.35))
			if _winding:
				var k := 1.0 - _work_timer / windup_time
				draw_string_outline(font, head + Vector2(-20, -24), "!", HORIZONTAL_ALIGNMENT_CENTER, 40, 48, 6, Color.BLACK)
				draw_string(font, head + Vector2(-20, -24), "!", HORIZONTAL_ALIGNMENT_CENTER, 40, 48, Color(1, 0.25, 0.2))
				_draw_arc_preview(to_local(_throw_target), k)
		Kind.BITER:
			# A hard helmet and a grumpy brow. Winding up: red "!".
			draw_set_transform(head, 0.0, Vector2(1.0, 0.45))
			draw_circle(Vector2.ZERO, r * 1.05, Color(0.35, 0.35, 0.4))
			draw_set_transform(Vector2.ZERO)
			for side in [-1.0, 1.0]:
				draw_line(o + Vector2(side * r * 0.62, -body_height * 0.85), o + Vector2(side * r * 0.15, -body_height * 0.75), Color(0.1, 0.1, 0.1), 4.0)
			if _winding:
				draw_string_outline(font, head + Vector2(-20, -24), "!", HORIZONTAL_ALIGNMENT_CENTER, 40, 48, 6, Color.BLACK)
				draw_string(font, head + Vector2(-20, -24), "!", HORIZONTAL_ALIGNMENT_CENTER, 40, 48, Color(1, 0.25, 0.2))
		Kind.RUSTED:
			# Rust spots and a bent antenna. Winding up: a small "!".
			for p in [Vector2(-0.45, 0.3), Vector2(0.4, 0.55), Vector2(0.1, 0.2)]:
				draw_circle(o + Vector2(p.x * r, -body_height * p.y), r * 0.14, Color(0.55, 0.3, 0.15))
			draw_line(head, head + Vector2(6, -16), Color(0.3, 0.3, 0.3), 3.0)
			draw_line(head + Vector2(6, -16), head + Vector2(16, -20), Color(0.3, 0.3, 0.3), 3.0)
			if _winding:
				draw_string_outline(font, head + Vector2(-15, -20), "!", HORIZONTAL_ALIGNMENT_CENTER, 30, 34, 5, Color.BLACK)
				draw_string(font, head + Vector2(-15, -20), "!", HORIZONTAL_ALIGNMENT_CENTER, 30, 34, Color(1, 0.6, 0.2))
		Kind.SPONGE:
			# Holes like a sponge, and a straw into the bowl while drinking.
			for p in [Vector2(-0.5, 0.35), Vector2(0.45, 0.25), Vector2(-0.1, 0.15), Vector2(0.3, 0.5)]:
				draw_circle(o + Vector2(p.x * r, -body_height * p.y), r * 0.1, color.darkened(0.35))
			if job == Job.WORK and tank and tank.state == 0:
				var straw_top := head + Vector2(0, -8)
				var into := to_local(tank.bowl_point()) + Vector2(0, 10)
				draw_line(straw_top, into, Color(1, 0.4, 0.5), 5.0)
				# Drink meter: when it fills, the bowl takes a hit.
				var k := drink
				draw_arc(head + Vector2(0, -36), 18.0, -PI / 2.0, -PI / 2.0 + TAU * k, 24, Color(1, 0.3, 0.3) if k > 0.7 else Color(0.4, 0.75, 1.0), 6.0)


## Asleep it's drawn as plain junk in a dull version of its colour. Now and
## then it gives a tiny twitch; just before waking it shakes hard under a "!".
func _draw_asleep() -> void:
	var real_color := color
	var real_offset := _body_offset
	color = color.lerp(Color(0.55, 0.6, 0.68), 0.8)
	var warning := _on_floor and wake_in < twitch_time
	if warning:
		_body_offset += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 6.0
	elif fmod(_anim, 3.0) < 0.12:
		_body_offset += Vector2(sin(_anim * 90.0) * 2.5, 0)
	super._draw()
	color = real_color
	_body_offset = real_offset
	if warning:
		var font := ThemeDB.fallback_font
		var top := Vector2(0, -height - radius * 1.2 - 30)
		draw_string_outline(font, top + Vector2(-20, 0), "!", HORIZONTAL_ALIGNMENT_CENTER, 40, 48, 6, Color.BLACK)
		draw_string(font, top + Vector2(-20, 0), "!", HORIZONTAL_ALIGNMENT_CENTER, 40, 48, Color(1, 0.25, 0.2))


## Red dotted arc from the bot's hand to where the rock will land, plus a
## pulsing target ring. Fills in as the throw gets closer.
func _draw_arc_preview(target: Vector2, k: float) -> void:
	var from := Vector2(0, -radius * 1.6)
	var dots := 16
	for i in dots:
		var t := float(i) / dots
		if t > k:
			break
		var p := from.lerp(target, t) + Vector2(0, -260.0 * 4.0 * t * (1.0 - t))
		draw_circle(p, 5.0, Color(1, 0.25, 0.2, 0.8))
	draw_set_transform(target, 0.0, Vector2(1.0, 0.45))
	draw_arc(Vector2.ZERO, 60.0 + 10.0 * sin(_anim * 20.0), 0.0, TAU, 32, Color(1, 0.25, 0.2, 0.9), 5.0)
	draw_set_transform(Vector2.ZERO)
