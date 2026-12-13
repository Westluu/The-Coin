extends Node2D
## A signpost with a green arrow: it stands by anything that can be upgraded.
## Click it and that thing's upgrades open (see upgrades.gd). It hops while
## there is something here you can afford.

const Art := preload("res://art.gd")

var station := ""
## True while something at this sign can be bought right now.
var lively := false
## True while this sign's panel is open.
var open := false
## What it is for, written under it while the hand is near.
var label := ""
var near := false

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## The world rect a click has to land in.
func click_rect() -> Rect2:
	return Rect2(global_position + Vector2(-52, -100), Vector2(104, 110))


func is_hit(point: Vector2) -> bool:
	return visible and click_rect().has_point(point)


func _draw() -> void:
	Art.shadow(self, 60.0)
	var hop := absf(sin(_time * 5.0)) * 7.5 if lively and not open else 0.0
	Art.draw(self, "sign_up", Vector2(0, -hop), false, Vector2.ONE, Color.WHITE if lively or open else Color(0.78, 0.74, 0.74))
	if near or open:
		Art.text(self, Vector2(0, 22), label, 8, Color8(150, 240, 120))
