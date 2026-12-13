extends Node2D
## Bubbles' fishbowl on its stand, and Bubbles himself.
## The bowl has 3 hearts. Most attacks cost a heart, a rusted bot's tap costs
## half. Every hit cracks it; at 0 it shatters and the game is over: Bubbles
## flops on the floor yelling at you. Cracks don't mend on
## their own: pay to fix one with the sign under the stand (costs coins
## here, standing in for cash until there's a casino).

signal broke

const Art := preload("res://art.gd")

enum State { OK, BROKEN }

## Health is counted in half-hearts: 6 = 3 hearts.
@export var max_health := 6
@export var bowl_radius := 68.0

var health := 6
var state := State.OK
## 0 to 1: how far a sponge-bot has drunk toward its next hit. Lowers the water.
var drained := 0.0
## Shown on the repair sign. Set by triage.
var repair_cost := 25
## BUBBLE SHIELD upgrade: seconds the bubble takes to come back after it
## blocks a hit. 0 = no shield.
var shield_time := 0.0
## 1 = the bubble is up. Below 1 it is recharging.
var shield := 0.0
## True during the boss fight: the bowl is off its stool and rolls on the
## floor (boss_fight.gd moves it).
var rolling := false
## True once the boss is beaten: Bubbles lives in the aquarium.
var aquarium := false

var _time := 0.0
var _fish_position := Vector2.ZERO   # Local, once he's out of the bowl.
var _flop_vel := Vector2.ZERO
var _flop_height := 0.0
var _flop_vspeed := 0.0
var _hit_flash := 0.0
var _speech := ""
var _speech_left := 0.0
var _pleased := 0.0   # Seconds left of looking pleased with himself.
var _pop := 0.0       # 1 right after the bubble shield pops, fades to 0.
var _spit_to := Vector2.ZERO   # Local: where the water spit is flying to.
var _spit_fly := 0.0           # 1 as it leaves the bowl, 0 when it lands.
var _cracks: Array[PackedVector2Array] = []
## Extra hearts for this boss try only (see set_bonus_hearts).
var bonus_hearts := 0

const BOWL_CENTER := Vector2(0, -150)   # Local: bowl sits on a stool.
const BOWL_FEET := Vector2(0, -80)      # Local: where the bowl rests on the stool.
const SIGN_FEET := Vector2(105, 30)     # Local: the foot of the repair sign's post.
const SIGN := Rect2(55, -75, 100, 140)  # Local: what you click to pay for a repair.


func _ready() -> void:
	health = max_health
	for i in max_health:
		_cracks.append(_make_crack())


func bowl_point() -> Vector2:
	return to_global(BOWL_CENTER)


func is_on_bowl(point: Vector2) -> bool:
	return point.distance_to(bowl_point()) < bowl_radius + 20.0 or Rect2(global_position + Vector2(-50, -100), Vector2(100, 100)).has_point(point)


func can_repair() -> bool:
	return state == State.OK and health < max_health


func is_on_repair_sign(point: Vector2) -> bool:
	return can_repair() and not rolling and Rect2(global_position + SIGN.position, SIGN.size).grow(8.0).has_point(point)


func say(text: String, seconds := 2.5) -> void:
	_speech = text
	_speech_left = seconds


## Damage in half-hearts: 2 = a whole heart.
func hit(halves := 2) -> void:
	if state != State.OK:
		return
	health -= halves
	_hit_flash = 1.0
	if health <= 0:
		_break()


## The EXTRA HEART upgrade: the bowl gets more hearts, and the new one is full.
func set_hearts(hearts: int) -> void:
	var extra := hearts * 2 - max_health
	if extra <= 0:
		return
	max_health += extra
	health += extra
	for i in extra:
		_cracks.append(_make_crack())
	_pleased = 2.5


## Hearts that last for one boss try: the help after losing to it. Setting 0
## takes them away again.
func set_bonus_hearts(hearts: int) -> void:
	max_health += (hearts - bonus_hearts) * 2
	bonus_hearts = hearts
	while _cracks.size() < max_health:
		_cracks.append(_make_crack())
	health = max_health if hearts > 0 else mini(health, max_health)


## A blob of water flies from the bowl to a point (the WATER SPIT upgrade).
func spit_at(point: Vector2) -> void:
	_spit_to = to_local(point)
	_spit_fly = 1.0


func has_shield() -> bool:
	return state == State.OK and shield_time > 0.0 and shield >= 1.0


## The bubble takes a hit for the bowl and pops.
func pop_shield() -> void:
	shield = 0.0
	_pop = 1.0


## Good as new, after a lost boss fight.
func restore() -> void:
	state = State.OK
	health = max_health
	drained = 0.0
	_hit_flash = 0.0
	if shield_time > 0.0:
		shield = 1.0


## The prize for beating the boss: the aquarium, with one more heart.
func set_aquarium() -> void:
	aquarium = true
	set_hearts(max_health / 2 + 1)
	health = max_health


func repair_crack() -> void:
	if can_repair():
		health = mini(health + 2, max_health)   # A repair fixes a whole heart.
		_hit_flash = 0.0
		_pleased = 2.5


func _break() -> void:
	state = State.BROKEN
	drained = 0.0
	_fish_position = BOWL_CENTER + Vector2(40, 170)
	_flop_vspeed = 500.0
	_flop_height = 120.0
	broke.emit()


func _process(delta: float) -> void:
	_time += delta
	z_index = 0 if state == State.OK else 15
	_hit_flash = maxf(_hit_flash - delta * 4.0, 0.0)
	_speech_left = maxf(_speech_left - delta, 0.0)
	_pleased = maxf(_pleased - delta, 0.0)
	_pop = maxf(_pop - delta * 3.0, 0.0)
	_spit_fly = maxf(_spit_fly - delta * 5.0, 0.0)
	if shield_time > 0.0 and state == State.OK:
		shield = minf(shield + delta / shield_time, 1.0)
	if state == State.BROKEN:
		# Flop: little hops on the spot, forever. He's fine, just furious.
		_flop_vspeed -= 1600.0 * delta
		_flop_height += _flop_vspeed * delta
		_fish_position += _flop_vel * delta
		if _flop_height <= 0.0:
			_flop_height = 0.0
			_flop_vspeed = randf_range(250, 420)
			_flop_vel = Vector2(randf_range(-40, 40), randf_range(-20, 20))
		_fish_position = _fish_position.clamp(Vector2(-120, -20), Vector2(120, 80))
	queue_redraw()


## Hearts left, for text: 2.5 and so on.
func hearts_text() -> String:
	return str(health / 2) + (".5" if health % 2 == 1 else "")


func _make_crack() -> PackedVector2Array:
	var angle := randf() * TAU
	var p := BOWL_CENTER + Vector2.from_angle(angle) * bowl_radius * 0.95
	var line := PackedVector2Array([p])
	for i in 4:
		p += (BOWL_CENTER - p).normalized().rotated(randf_range(-0.7, 0.7)) * randf_range(12, 20)
		line.append(p)
	return line


func _draw() -> void:
	if rolling:
		Art.shadow(self, 150.0, BOWL_FEET)
	else:
		Art.shadow(self, 190.0 if aquarium else 150.0)
		if state == State.BROKEN:
			Art.draw_centered(self, "puddle", Vector2(10, 40))
		Art.draw(self, "aquarium" if aquarium and state == State.OK else "stool")

	if state == State.OK:
		# The bowl: full of water below the water line, empty glass above it.
		# A sponge-bot drinking lowers the line.
		var size := Art.tex("bowl").get_size()
		var line := 0.0 if drained <= 0.0 else roundf(lerpf(12.0, 46.0, drained))
		var tint := Color.WHITE.lerp(Color(1.0, 0.55, 0.5), _hit_flash)
		if not aquarium or rolling:
			draw_set_transform(Art.snap(BOWL_FEET), 0.0, Vector2(Art.TEXEL, Art.TEXEL))
			var corner := Vector2(-floorf(size.x * 0.5), -size.y)
			if line > 0.0:
				draw_texture_rect_region(Art.tex("bowl_empty"), Rect2(corner, Vector2(size.x, line)), Rect2(0, 0, size.x, line), tint)
			draw_texture_rect_region(Art.tex("bowl"), Rect2(corner + Vector2(0, line), Vector2(size.x, size.y - line)), Rect2(0, line, size.x, size.y - line), tint)
			draw_set_transform(Vector2.ZERO)
		var surface_y := BOWL_FEET.y - (size.y - line) * Art.TEXEL

		# Bubbles swims faster and panics as the bowl gets worse.
		var speed := 1.3 + (max_health - health) * 0.45
		var swim_y := maxf(cos(_time * 0.9) * 10.0, surface_y - BOWL_CENTER.y + 34.0)
		var scared := health <= 2 or _hit_flash > 0.0 or drained > 0.5
		var fish := BOWL_CENTER + Vector2(sin(_time * speed) * 20.0, swim_y + 12.0)
		var tail := "_a" if int(_time * (8.0 if scared else 3.5)) % 2 == 0 else "_b"
		var mood := "bubbles_smug" + tail
		if scared:
			mood = "bubbles_panic" + tail
		elif _speech_left > 0.0 and int(_time * 7.0) % 2 == 0:
			mood = "bubbles_talk"     # His mouth flaps while he's talking.
		elif _pleased > 0.0:
			mood = "bubbles_happy"
		Art.draw_centered(self, mood, fish, 0.0, Color.WHITE, cos(_time * speed) < 0.0)
		if aquarium and not rolling:
			# He beat the boss: a tiny crown.
			Art.draw_centered(self, "crown", fish + Vector2(8.0 if cos(_time * speed) < 0.0 else -8.0, -27.0))

		# A few air bubbles rising through the water.
		for i in 3:
			var rise := fmod(_time * (0.35 + i * 0.07) + i * 0.37, 1.0)
			var at := BOWL_CENTER + Vector2(-30.0 + i * 28.0 + sin(_time * 3.0 + i) * 4.0, 50.0 - rise * 85.0)
			if at.y > surface_y + 8.0:
				draw_rect(Rect2(Art.snap(at), Vector2(Art.TEXEL, Art.TEXEL) * (2.0 if i == 1 else 1.0)), Color(1, 1, 1, 0.9))

		for i in clampi(max_health - health, 0, max_health):
			draw_polyline(_cracks[i], Color.WHITE, Art.TEXEL)
		_draw_shield()
		# Hearts left, above the bowl.
		var hearts := max_health / 2
		for i in hearts:
			var at := BOWL_CENTER + Vector2((i - (hearts - 1) / 2.0) * 32.5, -bowl_radius - 22.0)
			if _hit_flash > 0.0:
				at += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 7.5 * _hit_flash   # They rattle on a hit.
			var filled := clampi(health - i * 2, 0, 2)
			Art.draw_centered(self, ["heart_empty", "heart_half", "heart_full"][filled], at)
		# Repair sign, once there's a crack.
		if can_repair() and not rolling:
			var bob := absf(sin(_time * 5.0)) * 5.0
			Art.draw(self, "sign", SIGN_FEET + Vector2(0, -bob))
			Art.draw_centered(self, "coin", SIGN_FEET + Vector2(-17, 22))
			Art.text(self, SIGN_FEET + Vector2(18, 31), str(repair_cost), 8, Color8(255, 220, 120))
	else:
		# Shattered: a puddle, the jagged bottom of the bowl, and Bubbles on the floor.
		Art.draw(self, "bowl_broken", BOWL_FEET + Vector2(0, 8))
		Art.shadow(self, 70.0, _fish_position)
		var flop := "bubbles_angry_a" if int(_time * 10.0) % 2 == 0 else "bubbles_angry_b"
		Art.draw_centered(self, flop, _fish_position + Vector2(0, -_flop_height - 30.0), 0.0, Color.WHITE, int(_time * 3.0) % 2 == 0)

	# A water spit on its way: a blob with a short tail, in an arc.
	if _spit_fly > 0.0:
		var from := BOWL_CENTER + Vector2(0, -bowl_radius)
		for i in 4:
			var t := clampf(1.0 - _spit_fly - i * 0.06, 0.0, 1.0)
			var at := from.lerp(_spit_to, t) + Vector2(0, -120.0 * 4.0 * t * (1.0 - t))
			var blob := (4 - i) * Art.TEXEL
			draw_rect(Rect2(Art.snap(at) - Vector2(blob, blob) * 0.5, Vector2(blob, blob)), Color8(60, 205, 215) if i > 0 else Color8(214, 246, 250))

	# Speech bubble.
	if _speech_left > 0.0:
		var anchor := BOWL_CENTER + Vector2(0, -bowl_radius - 48)
		if state == State.BROKEN:
			anchor = _fish_position + Vector2(0, -_flop_height - 95)
		_draw_speech(Art.snap(anchor))


## A white box with a dark edge and a little tail, and the words in it.
## The bubble shield: a big soap bubble round the bowl. While it recharges
## only part of the ring shows, growing back from the top.
func _draw_shield() -> void:
	if shield_time <= 0.0:
		return
	var r := bowl_radius + 20.0 + sin(_time * 3.0) * 2.5
	var sheen := Color8(214, 246, 250)
	if shield >= 1.0:
		draw_arc(BOWL_CENTER, r, 0.0, TAU, 40, Color(sheen, 0.9), Art.TEXEL * 2.0)
		draw_arc(BOWL_CENTER, r - 10.0, -2.4, -1.5, 8, Color(1, 1, 1, 0.9), Art.TEXEL * 2.0)
		draw_rect(Rect2(Art.snap(BOWL_CENTER + Vector2(r * 0.55, r * 0.55)), Vector2(5, 5)), Color(1, 1, 1, 0.9))
	else:
		draw_arc(BOWL_CENTER, r, -PI / 2.0, -PI / 2.0 + TAU * shield, 40, Color(sheen, 0.4), Art.TEXEL)
	if _pop > 0.0:
		# Popped: the ring flies apart in bits.
		for i in 10:
			var out := Vector2.from_angle(i * TAU / 10.0) * (r + (1.0 - _pop) * 70.0)
			draw_rect(Rect2(Art.snap(BOWL_CENTER + out), Vector2(7.5, 7.5)), Color(sheen, _pop))


func _draw_speech(anchor: Vector2) -> void:
	var t := Art.TEXEL
	var size := Vector2(Art.text_width(_speech) + 10.0 * t, 13.0 * t)
	var box := Rect2(anchor + Vector2(-roundf(size.x / (2.0 * t)) * t, -size.y - 5.0 * t), size)
	var paper := Color8(252, 240, 214)
	draw_rect(box.grow(t), Art.OUTLINE)
	# Clip the corners, so it reads as rounded.
	draw_rect(Rect2(box.position + Vector2(t, -t), Vector2(box.size.x - 2.0 * t, box.size.y + 2.0 * t)), Art.OUTLINE)
	draw_rect(box, paper)
	for corner in [box.position, box.position + Vector2(box.size.x - t, 0), box.position + Vector2(0, box.size.y - t), box.end - Vector2(t, t)]:
		draw_rect(Rect2(corner, Vector2(t, t)), Art.OUTLINE)
	# The tail.
	for i in 4:
		var w := (4 - i) * 2.0 * t
		draw_rect(Rect2(anchor + Vector2(-w / 2.0 - t, -5.0 * t + i * t), Vector2(w + 2.0 * t, t)), Art.OUTLINE)
		draw_rect(Rect2(anchor + Vector2(-w / 2.0, -5.0 * t + (i - 1) * t), Vector2(w, t)), paper)
	Art.text(self, box.get_center() + Vector2(0, 2.0 * t), _speech, 8, Art.OUTLINE, false)
