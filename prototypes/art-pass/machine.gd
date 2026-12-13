extends Node2D
## The mint machine: one machine that melts scrap and stamps coins.
## Scrap goes in the hopper. A full batch starts melting by itself (or tap
## the machine to melt a partial batch). When the melt is done, the press
## slams down by itself and the coins pop out. Stamping is automatic: the
## stamp timing skill was cut after playtesting Prototype 2.

signal stamped(coins: int)
signal melt_started

const Art := preload("res://art.gd")

enum State { IDLE, MELTING, STAMPING }

@export_group("Batches")
## Scrap in one full batch. A full hopper starts melting by itself.
@export var batch_size := 20
## Coins per piece of scrap: a full batch of 20 makes 10 coins.
@export var coins_per_scrap := 0.5
## Scrap the hopper holds (never less than one batch). More than this spills.
@export var hopper_size := 40
## Seconds to melt a batch.
@export var melt_time := 7.0

## How high the press sits above the die, in pixels.
@export var press_travel := 27.5

var hopper := 0
var state := State.IDLE
var batch := 0
var _melt := 0.0          # 0 to 1 while melting.
var _stamp_anim := 0.0
var _time := 0.0

const STAMP_ANIM := 0.45
# Places on the machine's picture, relative to its feet (see tools/grid.py).
const HOPPER := Vector2(-75, -217)             # The hopper mouth.
const DIE := Vector2(62.5, -160)               # The die, under the press.
const GAUGE := Rect2(-85, -92.5, 95, 40)       # The window on the front.
const LAMP := Vector2(72.5, -77.5)             # The signal lamp.
const PIPE := Vector2(-47.5, -292)             # The top of the chimney pipe.


func _ready() -> void:
	material = Art.flash_material(Color8(255, 130, 40))


func hopper_point() -> Vector2:
	return to_global(HOPPER)


func die_point() -> Vector2:
	return to_global(DIE)


## True if a tap at this point counts as tapping the machine.
func is_tap(point: Vector2) -> bool:
	return Rect2(global_position + Vector2(-150, -300), Vector2(300, 310)).has_point(point)


## Tap the machine: starts melting a partial batch. Returns true if it did.
func tap() -> bool:
	if state == State.IDLE and hopper > 0:
		_start_melt()
		return true
	return false


## The most scrap the hopper holds.
func hopper_cap() -> int:
	return maxi(hopper_size, batch_size)


## How much more scrap fits in the hopper.
func room() -> int:
	return maxi(hopper_cap() - hopper, 0)


## Puts scrap in the hopper. Returns how many pieces did not fit.
func add_scrap(count: int) -> int:
	var fits := mini(count, room())
	hopper += fits
	return count - fits


func _start_melt() -> void:
	batch = mini(hopper, batch_size)
	hopper -= batch
	_melt = 0.0
	state = State.MELTING
	melt_started.emit()


func _stamp() -> void:
	state = State.STAMPING
	_stamp_anim = STAMP_ANIM
	stamped.emit(maxi(1, roundi(batch * coins_per_scrap)))


func _process(delta: float) -> void:
	_time += delta
	# The body glows orange as the batch melts.
	var heat := 0.0
	if state == State.MELTING:
		heat = pow(_melt, 1.5) * (0.85 + 0.15 * sin(_time * 12.0)) * 0.55
	elif state == State.STAMPING:
		heat = _stamp_anim / STAMP_ANIM * 0.55
	(material as ShaderMaterial).set_shader_parameter("flash", heat)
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
	shake = Art.snap(shake)

	Art.shadow(self, 330.0)
	# Puffs of smoke from the chimney while it melts.
	if state == State.MELTING:
		for i in 4:
			var k := fmod(_time * 0.8 + i * 0.25, 1.0)
			var at := PIPE + Vector2(sin(_time * 2.0 + i * 1.7) * 10.0 + k * 18.0, -k * 80.0)
			draw_circle(Art.snap(at), 5.0 + k * 11.0, Color8(252, 240, 214) if i % 2 == 0 else Color8(226, 206, 190))
	# The press ram rides up and down behind the frame.
	Art.draw(self, "ram", shake + DIE + Vector2(0, 5.0 - _press_height()))
	Art.draw(self, "machine", shake)

	# Melt gauge in the window on the front.
	var fill := _melt if state == State.MELTING else 0.0
	if fill > 0.0:
		var bar := GAUGE.grow(-Art.TEXEL)
		bar.position += shake
		bar.size.x = roundf(bar.size.x * fill / Art.TEXEL) * Art.TEXEL
		draw_rect(bar, Color8(240, 110, 40))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x, Art.TEXEL * 2.0)), Color8(255, 200, 90))

	# Signal lamp: amber while melting, green on the stamp.
	if state != State.IDLE:
		var lamp := Color8(255, 170, 50) if state == State.MELTING else Color8(120, 230, 110)
		draw_circle(shake + LAMP, 15.0, lamp)
		draw_circle(shake + LAMP + Vector2(-5, -5), 5.0, Color.WHITE)

	# How much scrap is waiting, above the hopper.
	var full := hopper >= hopper_cap()
	var waiting := "FULL %d" % hopper if full else "%d/%d" % [hopper, batch_size]
	Art.text(self, HOPPER + Vector2(0, -42), waiting, 8, Color8(255, 120, 90) if full else (Color8(255, 220, 120) if hopper > 0 else Color.WHITE))
