extends Node2D
## The mint machine: one machine that melts scrap and stamps coins.
## Scrap goes in the hopper. A full batch starts melting by itself (or tap
## the machine to melt a partial batch). After a few seconds it dings and the
## press starts swinging up and down: tap the machine so the press comes down
## at the bottom of its swing. The closer to the bottom, the better the coins.

signal stamped(grade: int, coins: int)
signal ready_to_stamp
signal melt_started

enum State { IDLE, MELTING, READY, STAMPING }
enum Grade { BAD, PASSABLE, PERFECT }

## Auto-stamper: stamps by itself, always Passable. Press A while playing to toggle.
static var auto_stamp := false
## The die glows as the press nears the bottom, to help learn the timing. Press G to toggle.
static var show_hint := true

@export_group("Batches")
## Scrap in one full batch. A full hopper starts melting by itself.
@export var batch_size := 20
## Scrap per coin: a full batch of 20 makes 10 coins.
@export var scrap_per_coin := 2
## Seconds to melt a batch.
@export var melt_time := 7.0

@export_group("Stamp timing")
## Seconds for one full swing of the press, top to bottom and back.
@export var swing_period := 1.1
## How close to the bottom counts as Perfect (0 = exactly the bottom, 1 = the top).
@export_range(0.0, 1.0) var perfect_window := 0.09
## How close to the bottom counts as Passable. Anything further is Bad.
@export_range(0.0, 1.0) var passable_window := 0.3
## How high the press swings, in pixels.
@export var press_travel := 90.0
## Seconds the auto-stamper waits before stamping.
@export var auto_delay := 0.5

var hopper := 0
var state := State.IDLE
var batch := 0
var last_grade := -1
var _melt := 0.0          # 0 to 1 while melting.
var _swing_time := 0.0
var _stamp_anim := 0.0
var _auto_wait := 0.0
var _time := 0.0

const STAMP_ANIM := 0.35
const HOPPER := Vector2(-70, -200)   # Local position of the hopper mouth.
const DIE := Vector2(65, -150)       # Local position of the die, under the press.


func hopper_point() -> Vector2:
	return to_global(HOPPER)


func die_point() -> Vector2:
	return to_global(DIE)


## True if a tap at this point counts as tapping the machine.
func is_tap(point: Vector2) -> bool:
	return Rect2(global_position + Vector2(-150, -330), Vector2(300, 360)).has_point(point)


## Tap the machine: starts melting a partial batch, or stamps when ready.
## Returns true if the tap did something.
func tap() -> bool:
	match state:
		State.IDLE:
			if hopper > 0:
				_start_melt()
				return true
		State.READY:
			_stamp(grade_now())
			return true
	return false


## How good a stamp would be right now.
func grade_now() -> int:
	var d := _distance_from_bottom()
	if d <= perfect_window:
		return Grade.PERFECT
	if d <= passable_window:
		return Grade.PASSABLE
	return Grade.BAD


func add_scrap(count: int) -> void:
	hopper += count


func _distance_from_bottom() -> float:
	var phase := fmod(_swing_time, swing_period) / swing_period
	return absf(phase - 0.5) * 2.0   # 0 at the bottom of the swing, 1 at the top.


func _start_melt() -> void:
	batch = mini(hopper, batch_size)
	hopper -= batch
	_melt = 0.0
	state = State.MELTING
	melt_started.emit()


func _stamp(grade: int) -> void:
	state = State.STAMPING
	_stamp_anim = STAMP_ANIM
	last_grade = grade
	stamped.emit(grade, maxi(1, batch / scrap_per_coin))


func _process(delta: float) -> void:
	_time += delta
	match state:
		State.IDLE:
			if hopper >= batch_size:
				_start_melt()
		State.MELTING:
			_melt += delta / melt_time
			if _melt >= 1.0:
				_melt = 1.0
				state = State.READY
				_swing_time = 0.0
				_auto_wait = auto_delay
				ready_to_stamp.emit()
		State.READY:
			_swing_time += delta
			if auto_stamp:
				_auto_wait -= delta
				if _auto_wait <= 0.0:
					_stamp(Grade.PASSABLE)
		State.STAMPING:
			_stamp_anim -= delta
			if _stamp_anim <= 0.0:
				state = State.IDLE
				batch = 0
	queue_redraw()


func _press_height() -> float:
	match state:
		State.READY:
			var phase := fmod(_swing_time, swing_period) / swing_period
			return press_travel * (0.5 + 0.5 * cos(TAU * phase))
		State.STAMPING:
			# Slams down instantly, holds, then lifts back up.
			var k := 1.0 - _stamp_anim / STAMP_ANIM
			return 0.0 if k < 0.4 else press_travel * (k - 0.4) / 0.6
	return press_travel


func _draw() -> void:
	var shake := Vector2.ZERO
	if state == State.MELTING:
		shake = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 3.0 * _melt
	elif state == State.STAMPING and _stamp_anim > STAMP_ANIM * 0.7:
		shake = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 5.0

	# Shadow.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 150.0, Color(0, 0, 0, 0.3))
	draw_set_transform(shake)

	# Body: grey steel, glowing orange as the batch melts.
	var heat := 0.0
	if state == State.MELTING:
		heat = pow(_melt, 1.5) * (0.85 + 0.15 * sin(_time * 12.0))
	elif state == State.READY:
		heat = 0.6 + 0.1 * sin(_time * 6.0)
	var body := Color(0.38, 0.40, 0.44).lerp(Color(1.0, 0.45, 0.15), heat)
	draw_rect(Rect2(-120, -150, 240, 150), body)
	draw_rect(Rect2(-120, -150, 240, 12), body.lightened(0.2))

	# Hopper funnel on the top left, with how much scrap is waiting.
	var funnel := PackedVector2Array([Vector2(-125, -225), Vector2(-15, -225), Vector2(-45, -150), Vector2(-95, -150)])
	draw_colored_polygon(funnel, Color(0.3, 0.32, 0.36))
	draw_set_transform(shake + Vector2(-70, -225), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 55.0, Color(0.12, 0.12, 0.14))
	draw_set_transform(shake)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(-125, -240), "%d/%d" % [hopper, batch_size], HORIZONTAL_ALIGNMENT_CENTER, 110, 26, Color.WHITE)

	# Melt gauge on the front.
	draw_rect(Rect2(-100, -100, 130, 24), Color(0.1, 0.1, 0.1))
	var fill := _melt if state in [State.MELTING, State.READY] else 0.0
	draw_rect(Rect2(-98, -98, 126 * fill, 20), Color(1.0, 0.6, 0.15))

	# Press frame on the top right: two posts and a crossbar.
	draw_rect(Rect2(14, -330, 14, 180), Color(0.25, 0.26, 0.3))
	draw_rect(Rect2(102, -330, 14, 180), Color(0.25, 0.26, 0.3))
	draw_rect(Rect2(14, -340, 102, 18), Color(0.25, 0.26, 0.3))

	# Die: where the sheet of coins sits. With the hint on, it glows green as
	# the press nears the bottom, and white in the Perfect zone.
	var die := Color(0.2, 0.2, 0.22)
	if state == State.READY:
		die = Color(0.85, 0.85, 0.9)  # The hot tin sheet waiting to be stamped.
		if show_hint:
			var d := _distance_from_bottom()
			if d <= perfect_window:
				die = Color(1, 1, 1)
			else:
				die = die.lerp(Color(0.3, 1.0, 0.4), clampf(1.0 - d / passable_window, 0.0, 1.0) * 0.8)
	draw_rect(Rect2(28, -158, 74, 10), die)

	# The press block, riding up and down between the posts.
	var press_y := -158.0 - 44.0 - _press_height()
	draw_rect(Rect2(32, -322, 66, press_y + 322), Color(0.5, 0.52, 0.56))  # Piston rod.
	draw_rect(Rect2(24, press_y, 82, 44), Color(0.55, 0.57, 0.62).lerp(Color.WHITE, 0.0))
	draw_rect(Rect2(24, press_y + 36, 82, 8), Color(0.35, 0.36, 0.4))

	# Status light and the "stamp now" prompt.
	var light := Color(0.3, 0.3, 0.3)
	match state:
		State.MELTING: light = Color(1.0, 0.6, 0.15)
		State.READY: light = Color(0.3, 1.0, 0.4) if fmod(_time, 0.5) < 0.3 else Color(0.1, 0.4, 0.15)
	draw_circle(Vector2(80, -88), 12.0, light)
	if state == State.READY and not auto_stamp:
		draw_string(font, Vector2(-120, -365), "STAMP!", HORIZONTAL_ALIGNMENT_CENTER, 240, 34, Color(1, 1, 1, 0.6 + 0.4 * sin(_time * 10.0)))
	if auto_stamp:
		draw_string(font, Vector2(-120, -10), "AUTO", HORIZONTAL_ALIGNMENT_CENTER, 240, 20, Color(0.6, 0.9, 1.0))
