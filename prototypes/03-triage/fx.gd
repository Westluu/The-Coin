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
	if _sparks.is_empty() and _dust.is_empty() and _ring_age < 0.0 and _texts.is_empty():
		queue_free()
	queue_redraw()


func _draw() -> void:
	for d in _dust:
		var k: float = d.life / d.max
		draw_circle(d.p, d.size * (1.6 - k * 0.6), Color(0.75, 0.72, 0.66, 0.5 * k))
	if _ring_age >= 0.0:
		var k := _ring_age / _ring_life
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		var c := _ring_color
		c.a *= 1.0 - k
		draw_arc(Vector2.ZERO, _ring_radius * (0.3 + 0.7 * sqrt(k)), 0.0, TAU, 48, c, 10.0 * (1.0 - k) + 1.0)
		draw_set_transform(Vector2.ZERO)
	var font := ThemeDB.fallback_font
	for t in _texts:
		var k: float = t.age / t.life
		var c: Color = t.color
		c.a = 1.0 - k * k
		var pop := 1.0 + 0.4 * maxf(0.0, 1.0 - k * 8.0)  # Pops in big, then settles.
		var size := int(t.size * pop)
		var pos := Vector2(-200, -k * 80.0)
		draw_string_outline(font, pos, t.text, HORIZONTAL_ALIGNMENT_CENTER, 400, size, 8, Color(0, 0, 0, c.a))
		draw_string(font, pos, t.text, HORIZONTAL_ALIGNMENT_CENTER, 400, size, c)
	for s in _sparks:
		var k: float = s.life / s.max
		var c: Color = s.color
		c.a = k
		draw_line(s.p, s.p - s.v * 0.035, c, 3.0)
