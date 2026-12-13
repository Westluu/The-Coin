extends Node2D
## The Compactor, the boss: only its picture. Everything it does is decided
## by boss_fight.gd, which sets the pose and moves it about.

const Art := preload("res://art.gd")

## idle, windup, slam, open, charge or dead: the end of a picture's name in art/.
var pose := "idle"
## Which way it faces: 1 as drawn, -1 mirrored.
var facing := 1.0
## Height above the floor, for dropping in out of the sky.
var drop := 0.0
## 0 to 1: bounces it in time with the music.
var bob := 0.0
## 1 = white, right after it is hurt. Fades by itself.
var flash := 0.0
## Rattles it about, in pixels. Fades by itself.
var shake := 0.0
## True while its mouth is open and it can be hurt: shows where to dash.
var open := false

var _time := 0.0


func _ready() -> void:
	material = Art.flash_material(Color.WHITE)


## The glowing core in its mouth: what a dash has to reach.
func core_point() -> Vector2:
	return global_position + Vector2(0, -85)


func _process(delta: float) -> void:
	_time += delta
	flash = maxf(flash - delta * 4.0, 0.0)
	shake = maxf(shake - delta * 40.0, 0.0)
	(material as ShaderMaterial).set_shader_parameter("flash", flash)
	queue_redraw()


func _draw() -> void:
	Art.shadow(self, 320.0 * clampf(1.0 - drop / 1400.0, 0.25, 1.0))
	var o := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake + Vector2(0, -drop - bob * 10.0)
	var stretch := Vector2(1.0 + bob * 0.03, 1.0 - bob * 0.03)
	Art.draw(self, "boss_" + pose, Art.snap(o), facing < 0.0, stretch)
	if open and drop <= 0.0:
		# A bouncing arrow over its head: now is the time.
		var hop := absf(sin(_time * 9.0)) * 12.0
		Art.text(self, Vector2(0, -290.0 - hop), "DASH IN!", 16, Color8(255, 220, 120))
