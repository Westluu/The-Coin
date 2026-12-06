extends Node
## Prototype 3's new layer on top of Prototype 2: Bubbles' tank, junkbots,
## rocks and waves. Main forwards clicks, swipes and releases here first.
##
## Every bot goes for Bubbles' bowl. It takes 3 hits; the third shatters it
## and you lose (R starts again). Cracks don't mend: click the sign under the
## stand to pay for a fix.
##
## Keys: W calls the next wave now. T lets you move the tank any time (by
## default only between waves). R restarts after losing.

const Layout := preload("res://layout.gd")
const Tank := preload("res://tank.gd")
const Bot := preload("res://bot.gd")
const Rock := preload("res://rock.gd")

enum Wave { CALM, SIREN, ATTACK }
enum Drag { NONE, TANK }

@export_group("Waves")
@export var first_wave_delay := 30.0
@export var calm_time := 35.0
## Seconds of siren before the bots arrive: time to get ready.
@export var siren_time := 10.0
## Seconds between bots dropping in during a wave.
@export var spawn_gap := 1.2
## Multiplies how many bots each wave has.
@export var difficulty := 1.0

@export_group("Repairs")
## Coins per crack fixed (standing in for cash until there's a casino).
@export var repair_cost := 25

var tank: Node2D
var wave_state := Wave.CALM
var wave_number := 0
var move_any_time := false
var lost := false

var _main: Node
var _layer: Node2D
var _machine: Node2D
var _sfx: Node
var _camera: Camera2D
var _timer := 0.0
var _to_spawn: Array = []
var _spawn_timer := 0.0
var _siren_timer := 0.0
var _drag := Drag.NONE
var _quip_timer := 12.0
var _said_drink := false
var _alarm: ColorRect
var _lose_label: Label

const QUIPS := ["Don't drop me.", "Faster, minion.", "I deserve a bigger tank.", "Is that a coin? Mine.", "You missed a spot.", "Smash more. I'm watching."]
const WORRIED_QUIPS := ["Fix my bowl. Now.", "I can see a CRACK.", "Is that a leak?", "Pay for the glass, minion."]
const HIT_LINES := ["Watch the glass!", "HEY!", "Do something!", "Ow. Rude."]
const LAST_HIT_LINES := ["ONE MORE AND I'M OUT!", "THE GLASS! FIX IT!", "I'm too pretty for the floor!"]


func setup(main: Node, layer: Node2D, machine: Node2D, sfx: Node, camera: Camera2D) -> void:
	_main = main
	_layer = layer
	_machine = machine
	_sfx = sfx
	_camera = camera
	tank = Tank.new()
	tank.position = Layout.TANK
	tank.repair_cost = repair_cost
	tank.broke.connect(_on_tank_broke)
	_layer.add_child(tank)
	Bot.tank = tank
	_timer = first_wave_delay
	_alarm = main.get_node("UI/Alarm")
	_lose_label = main.get_node("UI/Lose")
	_lose_label.visible = false
	tank.say("Hello, minion. Protect me.", 3.0)


func is_dragging() -> bool:
	return _drag != Drag.NONE


func can_move_tank() -> bool:
	return move_any_time or wave_state == Wave.CALM


func _process(delta: float) -> void:
	if lost:
		return
	var hand: Node2D = _main.get_node("Hand")
	if _drag == Drag.TANK:
		# Keep the tank in the junkyard: bots fight there.
		var p := hand.global_position + Vector2(0, 120)
		p.x = minf(p.x, Layout.JUNKYARD.end.x - 90.0)
		tank.position = Layout.clamp_to_room(p, 70.0)
	_update_wave(delta)
	_quip_timer -= delta
	if _quip_timer <= 0.0:
		_quip_timer = randf_range(10.0, 16.0)
		tank.say((WORRIED_QUIPS if tank.can_repair() else QUIPS).pick_random())


func _update_wave(delta: float) -> void:
	_timer -= delta
	match wave_state:
		Wave.CALM:
			_alarm.color.a = 0.0
			if _timer <= 0.0:
				_start_siren()
		Wave.SIREN:
			_alarm.color.a = 0.12 + 0.1 * sin(Time.get_ticks_msec() * 0.012)
			_siren_timer -= delta
			if _siren_timer <= 0.0:
				_siren_timer = 2.0
				_sfx.play("siren")
			if _timer <= 0.0:
				wave_state = Wave.ATTACK
				_to_spawn = _wave_bots(wave_number)
				_spawn_timer = 0.0
		Wave.ATTACK:
			_alarm.color.a = 0.0
			_spawn_timer -= delta
			if not _to_spawn.is_empty() and _spawn_timer <= 0.0:
				_spawn_timer = spawn_gap
				_spawn_bot(_to_spawn.pop_front())
			if _to_spawn.is_empty() and get_tree().get_nodes_in_group("bots").is_empty():
				wave_state = Wave.CALM
				_timer = calm_time
				_main._spawn_fx(Layout.TANK + Vector2(0, -320)).add_text("WAVE %d CLEARED" % wave_number, Color(0.6, 1.0, 0.7), 48, 1.6)
				tank.say("Adequate.")


func _start_siren() -> void:
	wave_number += 1
	wave_state = Wave.SIREN
	_timer = siren_time
	_siren_timer = 0.0
	_said_drink = false
	_main._spawn_fx(Layout.TANK + Vector2(0, -320)).add_text("WAVE %d INCOMING!" % wave_number, Color(1, 0.4, 0.3), 52, 2.0)
	tank.say("Here they come. Protect me, obviously.", 3.0)


## Which bots a wave has. Gets harder each wave.
func _wave_bots(n: int) -> Array:
	var throwers := 1 + (n - 1) / 2
	var biters := 1 if n < 4 else 2
	var sponges := 0 if n < 2 else (1 if n < 5 else 2)
	var list: Array = []
	for i in ceili(throwers * difficulty):
		list.append(Bot.Kind.THROWER)
	for i in ceili(biters * difficulty):
		list.append(Bot.Kind.BITER)
	for i in ceili(sponges * difficulty):
		list.append(Bot.Kind.SPONGE)
	list.shuffle()
	return list


func _spawn_bot(kind: int) -> Node2D:
	var bot := Bot.new()
	bot.kind = kind
	bot.radius = 40.0
	bot.scrap_count = 30
	bot.chunk_count = 4
	match kind:
		Bot.Kind.THROWER:
			bot.color = Color(0.95, 0.55, 0.2)
			bot.max_health = 3
		Bot.Kind.BITER:
			bot.color = Color(0.85, 0.3, 0.35)
			bot.max_health = 4
			bot.walk_speed = 170.0
		Bot.Kind.SPONGE:
			bot.color = Color(0.95, 0.85, 0.35)
			bot.max_health = 2
			bot.walk_speed = 130.0
	# Drop in somewhere in the far half of the junkyard, away from the tank.
	var spot := Vector2.ZERO
	for attempt in 10:
		spot = Vector2(randf_range(Layout.JUNKYARD.position.x + 80, -500), randf_range(-330, 330))
		if spot.distance_to(tank.position) > 320.0:
			break
	bot.position = spot
	bot.broken.connect(_main._on_junk_broken)
	bot.landed.connect(_main._on_junk_landed)
	bot.threw.connect(_on_bot_threw)
	bot.bit.connect(_on_bot_bit)
	bot.drank.connect(_on_bot_drank)
	_layer.add_child(bot)
	return bot


# --- Input from main -------------------------------------------------------

## A click or tap. Returns true if triage used it (so main doesn't smash).
func on_press(point: Vector2, radius: float) -> bool:
	if lost:
		return false
	if tank.is_on_repair_sign(point):
		_buy_repair()
		return true
	for rock in get_tree().get_nodes_in_group("rocks"):
		if rock.is_hit_by(point, radius):
			_knock(rock, point)
			return true
	# Bots right next to the bowl get smashed, not the bowl dragged.
	for bot in get_tree().get_nodes_in_group("bots"):
		if bot.is_hit_by(point, radius):
			return false
	if tank.state == Tank.State.OK and tank.is_on_bowl(point):
		if can_move_tank():
			_drag = Drag.TANK
			return true
		tank.say("Not during a fight!", 1.5)
		return true
	if Layout.in_mint_room(point):
		var hits: Array = []
		for bot in get_tree().get_nodes_in_group("bots"):
			if bot.is_hit_by(point, radius):
				hits.append(bot)
		if not hits.is_empty():
			_main._hit_all(hits)
			return true
	return false


func on_swipe(from: Vector2, to: Vector2, radius: float) -> void:
	for rock in get_tree().get_nodes_in_group("rocks"):
		if rock.is_swiped_by(from, to, radius):
			_knock(rock, from)
	if Layout.in_mint_room(to):
		var hits: Array = []
		for bot in get_tree().get_nodes_in_group("bots"):
			if bot.is_swiped_by(from, to, radius):
				hits.append(bot)
		_main._hit_all(hits)


## Returns true if a drag ended (so main doesn't treat it as a net release).
func on_release(_point: Vector2) -> bool:
	if _drag == Drag.TANK:
		_drag = Drag.NONE
		_sfx.play("thud")
		return true
	return false


func handle_key(keycode: int) -> void:
	match keycode:
		KEY_W:
			if wave_state == Wave.CALM:
				_timer = 0.0
		KEY_R:
			if lost:
				Engine.time_scale = 1.0
				get_tree().reload_current_scene()
		KEY_T:
			move_any_time = not move_any_time
			print("Move tank: ", "any time" if move_any_time else "between waves only")


# --- Events ------------------------------------------------------------------

func _knock(rock: Node2D, from: Vector2) -> void:
	rock.knock_away(from)
	_sfx.play("clang", 1.4)
	var fx: Node2D = _main._spawn_fx(rock.global_position + Vector2(0, -rock.height()))
	fx.add_sparks(12, 700.0)
	fx.add_text("BLOCKED!", Color(0.7, 0.9, 1.0), 30, 0.6)
	_camera.add_trauma(0.25)
	_main._hit_stop(0.05)
	if randf() < 0.3:
		tank.say(["Nice.", "Acceptable.", "Again. Do that again."].pick_random(), 1.5)


func _on_bot_threw(_bot: Node2D, from: Vector2, to: Vector2) -> void:
	var rock := Rock.new()
	rock.start = from
	rock.target = to
	rock.landed.connect(_on_rock_landed)
	_layer.add_child(rock)
	_sfx.play("whoosh")


func _on_rock_landed(rock: Node2D) -> void:
	var fx: Node2D = _main._spawn_fx(rock.global_position)
	fx.add_dust(6, 40.0)
	if tank.state == Tank.State.OK and rock.global_position.distance_to(tank.global_position) < 90.0:
		_hit_tank()
	else:
		_sfx.play("thud")


func on_explosion(point: Vector2, radius: float) -> void:
	if tank.state == Tank.State.OK and tank.global_position.distance_to(point) < radius + 50.0:
		_hit_tank()


## Every kind of attack costs the bowl one hit.
func _hit_tank() -> void:
	if tank.state != Tank.State.OK:
		return
	tank.hit()
	_camera.add_trauma(0.4)
	_main._spawn_fx(tank.bowl_point()).add_sparks(10, 500.0, Color(0.7, 0.9, 1.0))
	if tank.state == Tank.State.OK:
		_sfx.play("crack")
		tank.say((LAST_HIT_LINES if tank.health == 1 else HIT_LINES).pick_random(), 1.8)


func _on_tank_broke() -> void:
	lost = true
	_drag = Drag.NONE
	_sfx.play("shatter")
	_sfx.play("splash")
	_camera.add_trauma(0.8)
	_main._hit_stop(0.2)
	var fx: Node2D = _main._spawn_fx(tank.bowl_point())
	fx.add_sparks(30, 900.0, Color(0.7, 0.9, 1.0))
	fx.add_dust(12, 120.0)
	tank.say("YOU HAD ONE JOB!", 100.0)
	# Everything stops: the bots got what they came for.
	for node in get_tree().get_nodes_in_group("bots") + get_tree().get_nodes_in_group("rocks"):
		node.set_process(false)
	_alarm.color.a = 0.0
	var how_far := "Before the first wave, even." if wave_number == 0 else "You made it to wave %d." % wave_number
	_lose_label.text = "BUBBLES IS OUT!\n%s\nPress R to try again." % how_far
	_lose_label.visible = true


func _buy_repair() -> void:
	if _main.coins_made < repair_cost:
		_sfx.play("clunk")
		_main._spawn_fx(tank.global_position + Vector2(0, -20)).add_text("Need %d coins" % repair_cost, Color(1, 0.5, 0.4), 28, 1.0)
		tank.say("You're broke? Mint more coins!", 1.8)
		return
	_main.take_coins(repair_cost, tank.bowl_point())
	tank.repair_crack()
	_sfx.play("clang", 0.8)
	_main._spawn_fx(tank.bowl_point() + Vector2(0, -90)).add_text("Fixed! -%d coins" % repair_cost, Color(1.0, 0.8, 0.4), 30, 1.2)
	tank.say(["Better.", "About time.", "Good as new. Almost."].pick_random(), 1.5)


func _on_bot_bit(bot: Node2D) -> void:
	_sfx.play("clang", 0.6)
	_main._spawn_fx(tank.bowl_point() + (bot.global_position - tank.global_position).normalized() * 50.0).add_text("BONK!", Color(1, 0.5, 0.4), 30, 0.6)
	_hit_tank()


func _on_bot_drank(_bot: Node2D) -> void:
	_sfx.play("chomp", 0.7)
	_hit_tank()
	if not _said_drink:
		_said_drink = true
		tank.say("It's drinking my WATER!", 2.0)


func on_junk_broken(junk: Node2D) -> void:
	if junk.has_method("is_bot") and junk.kind == Bot.Kind.SPONGE and junk.drink > 0.2 and not lost:
		_sfx.play("splash", 1.3)
		_main._spawn_fx(junk.global_position + Vector2(0, -80)).add_text("SQUEEZED!", Color(0.5, 0.8, 1.0), 30, 0.8)


func status_text() -> String:
	var wave := ""
	match wave_state:
		Wave.CALM:
			wave = "Calm. Wave %d in %ds (W: call it now)" % [wave_number + 1, ceili(_timer)]
		Wave.SIREN:
			wave = "WAVE %d INCOMING in %ds!" % [wave_number, ceili(_timer)]
		Wave.ATTACK:
			wave = "WAVE %d: %d bots left" % [wave_number, get_tree().get_nodes_in_group("bots").size() + _to_spawn.size()]
	if lost:
		return "BUBBLES IS OUT. Press R to try again."
	var bubbles := "Bowl: %d/%d hits left" % [tank.health, tank.max_health]
	if tank.can_repair():
		bubbles += " (fix: %d coins)" % repair_cost
	var move := "  Move tank: %s [T]" % ("any time" if move_any_time else "between waves")
	return "%s   ·   %s%s" % [wave, bubbles, move]
