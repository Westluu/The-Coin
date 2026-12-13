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
## Seconds left soaked and stunned (Bubbles' WATER SPIT): it stands and drips.
var stunned := 0.0
var _path: Array[Vector2] = []
var _work_timer := 0.0
var _winding := false
var _throw_target := Vector2.ZERO
var _anim := 0.0
var _lunge := 0.0   # Biter: 1 right after a headbutt, springs back to 0.
var _spot := Vector2.ZERO   # Where it stands to work, relative to the tank.
var _facing := 1.0          # 1 = right, -1 = left.

## The start of each kind's picture names in art/: thrower_a, thrower_b,
## thrower_windup, thrower_asleep and so on.
const PICTURES := {Kind.THROWER: "thrower", Kind.BITER: "biter", Kind.SPONGE: "sponge", Kind.RUSTED: "rusted"}


func is_bot() -> bool:
	return true


func _ready() -> void:
	super()
	add_to_group("bots")
	movement = Movement.STILL
	sprite = PICTURES[kind] + "_a"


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
	if stunned > 0.0:
		stunned -= delta
		_winding = false
		_work_timer = maxf(_work_timer, 0.4)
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
				threw.emit(self, global_position + _rock_hand(), _throw_target)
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


## Where the thrower holds its rock, relative to its feet.
func _rock_hand() -> Vector2:
	return Vector2(-35.0 * _facing, -105.0)


func _draw() -> void:
	var picture: String = PICTURES[kind]
	var o := _body_offset + Vector2(0, -height)
	var stretch := Vector2(1.0 + _squash * 0.6, 1.0 - _squash)
	if asleep:
		_draw_asleep(picture, o, stretch)
		return
	_draw_shadow(picture + "_a")

	# Face the way it's going (or the bowl).
	var look := Vector2.ZERO
	if not _path.is_empty():
		look = _path[0] - position
	elif tank:
		look = tank.global_position - global_position
	if absf(look.x) > 8.0:
		_facing = signf(look.x)

	if (kind == Kind.BITER or kind == Kind.RUSTED) and tank:
		var toward := (tank.global_position - global_position).normalized()
		o += toward * (_lunge * 30.0 - (14.0 if _winding else 0.0))   # Lean back, then lunge.
	var pose := "_a"
	if job == Job.WALK:
		o.y -= absf(sin(_anim * 12.0)) * 6.0   # Waddle.
		pose = "_a" if int(_anim * 12.0 / PI) % 2 == 0 else "_b"
	elif _winding or (kind == Kind.SPONGE and tank and tank.state == 0):
		pose = "_windup"
	if kind == Kind.SPONGE:
		stretch *= 1.0 + drink * 0.3   # Swells as it drinks.

	var head := o + Vector2(0, -Art.size(picture + "_a").y * stretch.y)
	if kind == Kind.SPONGE and job == Job.WORK and tank and tank.state == 0:
		# A straw into the bowl, drawn behind the bot.
		var mouth := o + Vector2(_facing * 45.0, -50.0)
		var into := to_local(tank.bowl_point()) + Vector2(0, -20)
		draw_line(mouth, into, Art.OUTLINE, Art.TEXEL * 3.0)
		draw_line(mouth, into, Color8(230, 120, 130), Art.TEXEL)

	Art.draw(self, picture + pose, o, _facing < 0.0, stretch)
	_draw_damage(picture + "_a", o, stretch)

	if stunned > 0.0:
		# Soaked: drips fall off it.
		for i in 4:
			var fall := fmod(_anim * 1.6 + i * 0.27, 1.0)
			var drip := o + Vector2((i - 1.5) * 22.0, -Art.size(picture + "_a").y * (1.0 - fall * 0.8))
			draw_rect(Rect2(Art.snap(drip), Vector2(5, 7.5)), Color8(60, 205, 215))
	match kind:
		Kind.THROWER:
			if _winding:
				_draw_bang(head + Vector2(0, -30))
				_draw_arc_preview(to_local(_throw_target), 1.0 - _work_timer / windup_time)
		Kind.BITER:
			if _winding:
				_draw_bang(head)
		Kind.RUSTED:
			if _winding:
				_draw_bang(head, "bang_small")
		Kind.SPONGE:
			if job == Job.WORK and tank and tank.state == 0:
				# Drink meter: when it fills, the bowl takes a hit.
				var at := head + Vector2(0, -34)
				draw_circle(at, 20.0, Art.OUTLINE)
				draw_arc(at, 12.5, -PI / 2.0, -PI / 2.0 + TAU * drink, 24, Color8(240, 70, 50) if drink > 0.7 else Color8(60, 205, 215), 7.5)


## The red "!" warning, bobbing above a bot's head.
func _draw_bang(above: Vector2, picture := "bang") -> void:
	var bob := absf(sin(_anim * 14.0)) * 6.0
	Art.draw(self, picture, above + Vector2(0, -8.0 - bob))


## Asleep it sits there like junk with its eyes shut. Now and then it gives a
## tiny twitch; just before waking it shakes hard under a "!".
func _draw_asleep(picture: String, o: Vector2, stretch: Vector2) -> void:
	var warning := _on_floor and wake_in < twitch_time
	if warning:
		o += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 6.0
	elif fmod(_anim, 3.0) < 0.12:
		o += Vector2(sin(_anim * 90.0) * 2.5, 0)
	_draw_shadow(picture + "_asleep")
	Art.draw(self, picture + "_asleep", o, false, stretch)
	_draw_damage(picture + "_asleep", o, stretch)
	if warning:
		_draw_bang(Vector2(0, -height - Art.size(picture + "_asleep").y))


## Red dotted arc from the bot's hand to where the rock will land, plus a
## pulsing target ring. Fills in as the throw gets closer.
func _draw_arc_preview(target: Vector2, k: float) -> void:
	var from := _rock_hand()
	var dots := 16
	for i in dots:
		var t := float(i) / dots
		if t > k:
			break
		var p := from.lerp(target, t) + Vector2(0, -260.0 * 4.0 * t * (1.0 - t))
		draw_rect(Rect2(Art.snap(p) - Vector2(3.75, 3.75), Vector2(7.5, 7.5)), Color8(240, 70, 50))
	draw_set_transform(target, 0.0, Vector2(1.0, 0.45))
	draw_arc(Vector2.ZERO, 60.0 + 10.0 * sin(_anim * 20.0), 0.0, TAU, 32, Color8(240, 70, 50), 5.0)
	draw_set_transform(Vector2.ZERO)
