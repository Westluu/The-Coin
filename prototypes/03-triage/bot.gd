extends "res://junk.gd"
## A junkbot: junk that woke up. It's smashed like any junk (same hits,
## juice and scrap burst, but more scrap), and on top it has a job:
## - THROWER walks into range of Bubbles' tank, winds up (the warning: a red
##   arc shows where the rock will land), and throws a rock at it.
## - THIEF drives to the coin pile, sucks up coins and runs for the exit.
##   Smash it to spill the coins back.
## - EATER climbs onto the mint machine and eats the scrap in the hopper.

signal threw(bot: Node2D, from: Vector2, to: Vector2)
signal stole(bot: Node2D)
signal ate(bot: Node2D)
signal escaped(bot: Node2D)

const Layout := preload("res://layout.gd")

enum Kind { THROWER, THIEF, EATER }
enum Job { WALK, WORK, LEAVE }

@export var kind := Kind.THROWER
@export var walk_speed := 150.0
## Thrower: seconds of wind-up before each throw. This is the warning.
@export var windup_time := 0.9
@export var throw_cooldown := 2.2
@export var throw_range := 380.0
## Thief: seconds per coin stolen, and how many it can carry.
@export var steal_interval := 0.25
@export var carry_capacity := 15
## Eater: seconds per scrap eaten.
@export var eat_interval := 0.5

## Set by main each frame so bots know where things are.
static var tank: Node2D
static var machine: Node2D
static var coins_on_pile := 0

var carried := 0
var job := Job.WALK
var _path: Array[Vector2] = []
var _work_timer := 0.0
var _winding := false
var _throw_target := Vector2.ZERO
var _anim := 0.0


func is_bot() -> bool:
	return true


func _ready() -> void:
	super()
	add_to_group("bots")
	movement = Movement.STILL


func _process(delta: float) -> void:
	super(delta)
	_anim += delta
	if not _on_floor or height > 0.0:
		return
	match job:
		Job.WALK:
			if _path.is_empty():
				_plan_route()
			if _walk(delta):
				job = Job.WORK
				_work_timer = 0.6
		Job.WORK:
			_work(delta)
		Job.LEAVE:
			if _walk(delta, 0.85):
				escaped.emit(self)
				queue_free()


## Bots walk their own routes (through the doorway too), so they skip
## junk's wandering and its junkyard fence.
func _move(_delta: float) -> void:
	pass


func _plan_route() -> void:
	match kind:
		Kind.THROWER:
			var aim: Vector2 = tank.global_position if tank else Vector2.ZERO
			var dir := (global_position - aim).normalized()
			if dir == Vector2.ZERO:
				dir = Vector2.LEFT
			_path = Layout.path(global_position, Layout.clamp_to_room(aim + dir * throw_range, 60.0))
		Kind.THIEF:
			_path = Layout.path(global_position, Layout.COIN_PILE + Vector2(-60, -20))
		Kind.EATER:
			_path = Layout.path(global_position, machine.global_position + Vector2(-70, 15))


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
		Kind.THIEF:
			if _work_timer <= 0.0:
				_work_timer = steal_interval
				if coins_on_pile > 0 and carried < carry_capacity:
					carried += 1
					stole.emit(self)
				else:
					job = Job.LEAVE
					_path = Layout.path(global_position, Vector2(Layout.JUNKYARD.position.x + 10, randf_range(-200, 200)))
		Kind.EATER:
			if _work_timer <= 0.0:
				_work_timer = eat_interval
				ate.emit(self)


func _draw() -> void:
	# Shadow.
	var shadow_scale := clampf(1.0 - height / 800.0, 0.3, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45) * shadow_scale)
	draw_circle(Vector2.ZERO, radius * 1.1, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)

	var o := _body_offset + Vector2(0, -height)
	if job == Job.WALK or job == Job.LEAVE:
		o.y -= absf(sin(_anim * 12.0)) * 6.0   # Waddle.
	var sx := 1.0 + _squash * 0.6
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
	elif kind == Kind.THROWER and tank:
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
		Kind.THIEF:
			# Flashing siren on top, and a sack showing the coins it carries.
			var on := fmod(_anim, 0.4) < 0.2
			draw_circle(head + Vector2(0, -10), 10.0, Color(1, 0.9, 0.2) if on else Color(0.5, 0.4, 0.1))
			if carried > 0:
				var sack := o + Vector2(-r * 1.1, -body_height * 0.4)
				draw_circle(sack, 12.0 + carried * 1.2, Color(0.65, 0.55, 0.35))
				draw_string(font, sack + Vector2(-20, 8), str(carried), HORIZONTAL_ALIGNMENT_CENTER, 40, 20, Color.WHITE)
		Kind.EATER:
			# Big jaw. Chomps while eating.
			var open := 0.5 + 0.5 * sin(_anim * 14.0) if job == Job.WORK else 0.2
			var mouth := o + Vector2(0, -body_height * 0.25)
			draw_rect(Rect2(mouth + Vector2(-r * 0.6, -4), Vector2(r * 1.2, 8 + open * 16.0)), Color(0.15, 0.05, 0.05))
			for i in 4:
				var x := -r * 0.5 + i * r * 0.33
				draw_colored_polygon(PackedVector2Array([mouth + Vector2(x, -4), mouth + Vector2(x + 8, -4), mouth + Vector2(x + 4, 4)]), Color.WHITE)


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
