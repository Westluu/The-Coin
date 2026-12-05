extends Node2D
## The mint machine: one machine that melts scrap and stamps coins.
## Scrap goes in the hopper. A full batch starts melting by itself (or tap
## the machine to melt a partial batch). When the melt is done, the press
## slams down by itself and the coins pop out. Stamping is automatic: the
## stamp timing skill was cut after playtesting Prototype 2.

signal stamped(coins: int)
signal melt_started

enum State { IDLE, MELTING, STAMPING }

@export_group("Batches")
## Scrap in one full batch. A full hopper starts melting by itself.
@export var batch_size := 20
## Scrap per coin: a full batch of 20 makes 10 coins.
@export var scrap_per_coin := 2
## Seconds to melt a batch.
@export var melt_time := 7.0

## How high the press sits above the die, in pixels.
@export var press_travel := 90.0

var hopper := 0
var state := State.IDLE
var batch := 0
var _melt := 0.0          # 0 to 1 while melting.
var _stamp_anim := 0.0
var _time := 0.0

const STAMP_ANIM := 0.45
const HOPPER := Vector2(-70, -200)   # Local position of the hopper mouth.
const DIE := Vector2(65, -150)       # Local position of the die, under the press.


func hopper_point() -> Vector2:
	return to_global(HOPPER)


func die_point() -> Vector2:
	return to_global(DIE)


## True if a tap at this point counts as tapping the machine.
func is_tap(point: Vector2) -> bool:
	return Rect2(global_position + Vector2(-150, -330), Vector2(300, 360)).has_point(point)


## Tap the machine: starts melting a partial batch. Returns true if it did.
func tap() -> bool:
	if state == State.IDLE and hopper > 0:
		_start_melt()
		return true
	return false


func add_scrap(count: int) -> void:
	hopper += count


func _start_melt() -> void:
	batch = mini(hopper, batch_size)
	hopper -= batch
	_melt = 0.0
	state = State.MELTING
	melt_started.emit()


func _stamp() -> void:
	state = State.STAMPING
	_stamp_anim = STAMP_ANIM
	stamped.emit(maxi(1, batch / scrap_per_coin))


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
				_stamp()
		State.STAMPING:
			_stamp_anim -= delta
			if _stamp_anim <= 0.0:
				state = State.IDLE
				batch = 0
	queue_redraw()


func _press_height() -> float:
	match state:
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
	elif state == State.STAMPING:
		heat = _stamp_anim / STAMP_ANIM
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
	var fill := _melt if state == State.MELTING else 0.0
	draw_rect(Rect2(-98, -98, 126 * fill, 20), Color(1.0, 0.6, 0.15))

	# Press frame on the top right: two posts and a crossbar.
	draw_rect(Rect2(14, -330, 14, 180), Color(0.25, 0.26, 0.3))
	draw_rect(Rect2(102, -330, 14, 180), Color(0.25, 0.26, 0.3))
	draw_rect(Rect2(14, -340, 102, 18), Color(0.25, 0.26, 0.3))

	# Die: where the sheet of coins sits. Glows as the melt finishes.
	var die := Color(0.2, 0.2, 0.22).lerp(Color(1.0, 0.7, 0.3), _melt if state == State.MELTING else 0.0)
	draw_rect(Rect2(28, -158, 74, 10), die)

	# The press block, riding up and down between the posts.
	var press_y := -158.0 - 44.0 - _press_height()
	draw_rect(Rect2(32, -322, 66, press_y + 322), Color(0.5, 0.52, 0.56))  # Piston rod.
	draw_rect(Rect2(24, press_y, 82, 44), Color(0.55, 0.57, 0.62).lerp(Color.WHITE, 0.0))
	draw_rect(Rect2(24, press_y + 36, 82, 8), Color(0.35, 0.36, 0.4))

	# Status light.
	var light := Color(0.3, 0.3, 0.3)
	match state:
		State.MELTING: light = Color(1.0, 0.6, 0.15)
		State.STAMPING: light = Color(0.3, 1.0, 0.4)
	draw_circle(Vector2(80, -88), 12.0, light)
