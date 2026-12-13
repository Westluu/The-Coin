extends Node2D
## Short-lived effects: sparks, dust puffs and a shockwave ring on the floor.
## Frees itself when everything has faded.

var _sparks: Array[Dictionary] = []
var _dust: Array[Dictionary] = []
var _ring_age := -1.0
var _ring_life := 0.0
var _ring_radius := 0.0
var _ring_color := Color.WHITE
var _texts: Array[Dictionary] = []
var _pow_age := -1.0
var _pow_size := 0.0
var _pow_turn := 0.0
var _blast_age := -1.0
var _blast_radius := 0.0

const Art := preload("res://art.gd")
const POW_LIFE := 0.11
const BLAST_LIFE := 0.42
## A fireball's layers, outside in: how big, its colour, and how far through
## the blast it lasts.
const BLAST_LAYERS := [
	[1.0, Color8(74, 40, 38), 1.0],
	[0.86, Color8(196, 60, 40), 0.8],
	[0.68, Color8(240, 130, 40), 0.62],
	[0.46, Color8(255, 220, 120), 0.42],
	[0.24, Color.WHITE, 0.22],
]


## Floating text that rises and fades, like "PERFECT!".
func add_text(text: String, color := Color.WHITE, size := 40, life := 0.9) -> void:
	_texts.append({text = text, color = color, size = size, age = 0.0, life = life})


func add_sparks(count: int, speed: float, color := Color(1.0, 0.85, 0.35)) -> void:
	for i in count:
		var dir := Vector2.from_angle(randf_range(-PI * 0.95, -PI * 0.05))  # Mostly upward.
		var life := randf_range(0.15, 0.35)
		_sparks.append({p = Vector2.ZERO, v = dir * speed * randf_range(0.5, 1.2), life = life, max = life, color = color})


func add_dust(count: int, spread: float) -> void:
	for i in count:
		var life := randf_range(0.35, 0.6)
		var dir := Vector2.from_angle(randf() * TAU)
		_dust.append({p = dir * spread * 0.3 * Vector2(1, 0.5), v = dir * spread * randf_range(1.0, 2.5) * Vector2(1, 0.5),
			life = life, max = life, size = randf_range(10, 22)})


## A spiky cartoon star that pops for a moment where something was hit.
func add_pow(size: float) -> void:
	_pow_age = 0.0
	_pow_size = size
	_pow_turn = randf() * TAU


## A fireball that swells and burns out, for explosions.
func add_blast(radius: float) -> void:
	_blast_age = 0.0
	_blast_radius = radius


func add_ring(radius: float, life := 0.3, color := Color(1, 1, 1, 0.7)) -> void:
	_ring_age = 0.0
	_ring_life = life
	_ring_radius = radius
	_ring_color = color


func _process(delta: float) -> void:
	for s in _sparks:
		s.life -= delta
		s.v.y += 1400.0 * delta
		s.p += s.v * delta
	_sparks = _sparks.filter(func(s): return s.life > 0.0)
	for d in _dust:
		d.life -= delta
		d.v *= exp(-5.0 * delta)
		d.p += d.v * delta
	_dust = _dust.filter(func(d): return d.life > 0.0)
	if _ring_age >= 0.0:
		_ring_age += delta
		if _ring_age > _ring_life:
			_ring_age = -1.0
	for t in _texts:
		t.age += delta
	_texts = _texts.filter(func(t): return t.age < t.life)
	if _pow_age >= 0.0:
		_pow_age += delta
		if _pow_age > POW_LIFE:
			_pow_age = -1.0
	if _blast_age >= 0.0:
		_blast_age += delta
		if _blast_age > BLAST_LIFE:
			_blast_age = -1.0
	if _sparks.is_empty() and _dust.is_empty() and _ring_age < 0.0 and _texts.is_empty() and _pow_age < 0.0 and _blast_age < 0.0:
		queue_free()
	queue_redraw()


func _draw() -> void:
	for d in _dust:
		var k: float = d.life / d.max
		# Puffs shrink away rather than fade, which keeps the pixels solid.
		draw_circle(Art.snap(d.p), d.size * (0.35 + k * 0.75), Color8(226, 170, 124) if int(d.size) % 2 == 0 else Color8(244, 206, 160))
	if _ring_age >= 0.0:
		var k := _ring_age / _ring_life
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		var c := _ring_color
		c.a *= 1.0 - k
		draw_arc(Vector2.ZERO, _ring_radius * (0.3 + 0.7 * sqrt(k)), 0.0, TAU, 48, c, 10.0 * (1.0 - k) + 2.5)
		draw_set_transform(Vector2.ZERO)
	if _blast_age >= 0.0:
		var k := _blast_age / BLAST_LIFE
		var centre := Art.snap(Vector2(0, -_blast_radius * 0.35))
		for layer in BLAST_LAYERS:
			if k < layer[2]:
				draw_circle(centre, _blast_radius * (0.45 + 0.55 * sqrt(k)) * layer[0], layer[1])
	if _pow_age >= 0.0:
		var grow := 0.7 + 0.3 * _pow_age / POW_LIFE
		for layer in [[1.0, Art.OUTLINE], [0.82, Color8(255, 220, 120)], [0.5, Color.WHITE]]:
			var star := PackedVector2Array()
			for i in 16:
				var r: float = _pow_size * grow * layer[0] * (1.0 if i % 2 == 0 else 0.5)
				star.append(Vector2.from_angle(_pow_turn + i * TAU / 16.0) * r)
			draw_colored_polygon(star, layer[1])
	for t in _texts:
		var k: float = t.age / t.life
		var c: Color = t.color
		# It blinks out at the end rather than fading: see-through pixel text
		# shows its own outline through itself.
		if k > 0.8 and int(t.age * 30.0) % 2 == 0:
			continue
		var pop := 1.0 - maxf(0.0, 1.0 - k * 8.0)   # Jumps up as it appears.
		Art.text(self, Vector2(0, -k * 70.0 - pop * 14.0), t.text, 16 if t.size >= 40 else 8, c)
	for s in _sparks:
		var k: float = s.life / s.max
		var c: Color = s.color
		var p: Vector2 = Art.snap(s.p)
		var size := Art.TEXEL * (2.0 if k > 0.5 else 1.0)
		draw_rect(Rect2(p, Vector2(size, size)), c)
