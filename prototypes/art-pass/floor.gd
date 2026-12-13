extends Node2D
## The floors and walls: one baked image of both rooms (see
## tools/make_background.py), plus the chute for the D comparison. The tray
## under the coin pile is part of the image. A flickering stove and a few
## flies are drawn on top, so the picture isn't completely still.

const Layout := preload("res://layout.gd")
const Art := preload("res://art.gd")

## Q5 comparison: when true, a chute runs from the doorway straight into the
## hopper. Main sets it when D is pressed.
var show_chute := false

# Places in the background image (in its pixels) that get a little life.
const STOVE_BARS := [Vector2(549, 52), Vector2(553, 52), Vector2(556, 52)]
const BIN_TOP := Vector2(244, 46)
const FIRE := [Color8(255, 220, 120), Color8(255, 170, 50), Color8(240, 110, 40)]

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## A point given in the background image's pixels, as a place in the world.
func _at(pixel: Vector2) -> Vector2:
	return Layout.BACKGROUND_ORIGIN + pixel * Art.TEXEL


func _draw() -> void:
	draw_set_transform(Layout.BACKGROUND_ORIGIN, 0.0, Vector2(Art.TEXEL, Art.TEXEL))
	draw_texture(Art.tex("background"), Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)

	# The stove's fire flickers behind its bars.
	for i in STOVE_BARS.size():
		var flame: Color = FIRE[int(_time * 7.0 + i * 1.3) % FIRE.size()]
		draw_rect(Rect2(_at(STOVE_BARS[i]), Vector2(2, 7) * Art.TEXEL), flame)
	# Flies circle the dustbin.
	for i in 3:
		var angle := _time * (2.6 + i * 0.7) + i * 2.1
		var fly := BIN_TOP + Vector2(cos(angle) * (7.0 + i * 2.0), sin(angle * 1.3) * 4.0 - i * 2.0)
		draw_rect(Rect2(_at(fly.round()), Vector2(Art.TEXEL, Art.TEXEL)), Art.OUTLINE)

	if show_chute:
		# A conveyor belt from the doorway up to the hopper: a dark belt with
		# slats that run toward the machine, between two brass rails.
		var from := Vector2(Layout.MINT.position.x - 10, 0)
		var to: Vector2 = Layout.MACHINE + Vector2(-75, -217)
		var step := (to - from).normalized()
		var side := step.orthogonal()
		var length := from.distance_to(to)
		draw_line(from + Vector2(20, 55), to + Vector2(0, 215), Art.SHADOW, 45.0)
		# Legs under the high end.
		for k in [0.45, 0.8]:
			var leg: Vector2 = Art.snap(from.lerp(to, k))
			draw_rect(Rect2(leg + Vector2(-5, 0), Vector2(10, 215.0 * k)), Art.OUTLINE)
			draw_rect(Rect2(leg + Vector2(-2.5, 0), Vector2(5, 215.0 * k - 2.5)), Color8(112, 100, 116))
		draw_line(from, to, Art.OUTLINE, 72.5)
		draw_line(from, to, Color8(74, 62, 76), 62.5)
		for i in int(length / 40.0) + 1:
			var p := from + step * fposmod(i * 40.0 + _time * 110.0, length)
			draw_line(p - side * 28.0, p + side * 28.0, Color8(112, 100, 116), 5.0)
		for edge in [-31.0, 31.0]:
			draw_line(from + side * edge, to + side * edge, Art.OUTLINE, 10.0)
			draw_line(from + side * edge, to + side * edge, Color8(226, 150, 60), 5.0)
