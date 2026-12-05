extends Node
## Prototype 3's new layer on top of Prototype 2: Bubbles' tank, junkbots,
## rocks and waves. Main forwards clicks, swipes and releases here first.
##
## Keys: W calls the next wave now. T lets you move the tank any time (by
## default only between waves).

const Layout := preload("res://layout.gd")
const Tank := preload("res://tank.gd")
const Bot := preload("res://bot.gd")
const Rock := preload("res://rock.gd")

enum Wave { CALM, SIREN, ATTACK }
enum Drag { NONE, FISH, TANK }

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
@export var repair_cost := 10
@export var failed_repair_cost := 20
@export var grumpy_time := 30.0
@export var failed_grumpy_time := 60.0

var tank: Node2D
var wave_state := Wave.CALM
var wave_number := 0
var move_any_time := false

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
var _said_steal := false
var _said_eat := false
var _alarm: ColorRect

const QUIPS := ["Don't drop me.", "Faster, minion.", "I deserve a bigger tank.", "Is that a coin? Mine.", "You missed a spot.", "Smash more. I'm watching."]
const GRUMPY_QUIPS := ["Hmph.", "Not talking to you.", "My bowl had a CRACK.", "...", "I'll remember this."]
const HIT_LINES := ["Watch the glass!", "HEY!", "Do something!", "Ow. Rude."]


func setup(main: Node, layer: Node2D, machine: Node2D, sfx: Node, camera: Camera2D) -> void:
	_main = main
	_layer = layer
	_machine = machine
	_sfx = sfx
	_camera = camera
	tank = Tank.new()
	tank.position = Layout.TANK
	tank.broke.connect(_on_tank_broke)
	tank.rescued.connect(_on_rescued)
	tank.rescue_failed.connect(_on_rescue_failed)
	_layer.add_child(tank)
	Bot.tank = tank
	Bot.machine = machine
	_timer = first_wave_delay
	_alarm = main.get_node("UI/Alarm")
	tank.say("Hello, minion. Protect me.", 3.0)


func is_dragging() -> bool:
	return _drag != Drag.NONE


func can_move_tank() -> bool:
	return move_any_time or wave_state == Wave.CALM


func _process(delta: float) -> void:
	Bot.coins_on_pile = _main.coins_made
	tank.mending = wave_state == Wave.CALM
	var hand: Node2D = _main.get_node("Hand")
	match _drag:
		Drag.FISH:
			tank.fish_position = hand.global_position
		Drag.TANK:
			tank.position = Layout.clamp_to_room(hand.global_position + Vector2(0, 120), 70.0)
	_update_wave(delta)
	_quip_timer -= delta
	if _quip_timer <= 0.0 and tank.state == Tank.State.OK:
		_quip_timer = randf_range(10.0, 16.0)
		tank.say((GRUMPY_QUIPS if tank.is_grumpy() else QUIPS).pick_random())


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
	_said_steal = false
	_said_eat = false
	_main._spawn_fx(Layout.TANK + Vector2(0, -320)).add_text("WAVE %d INCOMING!" % wave_number, Color(1, 0.4, 0.3), 52, 2.0)
	tank.say("Here they come. Protect me, obviously.", 3.0)


## Which bots a wave has. Gets harder each wave.
func _wave_bots(n: int) -> Array:
	var throwers := 1 + (n - 1) / 2
	var thieves := 1 if n < 4 else 2
	var eaters := 0 if n < 2 else (1 if n < 5 else 2)
	var list: Array = []
	for i in ceili(throwers * difficulty):
		list.append(Bot.Kind.THROWER)
	for i in ceili(thieves * difficulty):
		list.append(Bot.Kind.THIEF)
	for i in ceili(eaters * difficulty):
		list.append(Bot.Kind.EATER)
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
		Bot.Kind.THIEF:
			bot.color = Color(0.6, 0.4, 0.85)
			bot.max_health = 4
			bot.walk_speed = 170.0
		Bot.Kind.EATER:
			bot.color = Color(0.4, 0.78, 0.4)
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
	bot.stole.connect(_on_bot_stole)
	bot.ate.connect(_on_bot_ate)
	bot.escaped.connect(_on_bot_escaped)
	_layer.add_child(bot)
	return bot


# --- Input from main -------------------------------------------------------

## A click or tap. Returns true if triage used it (so main doesn't smash).
func on_press(point: Vector2, radius: float) -> bool:
	if tank.is_on_fish(point):
		_drag = Drag.FISH
		tank.fish_held = true
		_sfx.play("boing")
		return true
	for rock in get_tree().get_nodes_in_group("rocks"):
		if rock.is_hit_by(point, radius):
			_knock(rock, point)
			return true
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
	match _drag:
		Drag.FISH:
			_drag = Drag.NONE
			tank.release_fish()
			return true
		Drag.TANK:
			_drag = Drag.NONE
			_sfx.play("thud")
			return true
	return false


func handle_key(keycode: int) -> void:
	match keycode:
		KEY_W:
			if wave_state == Wave.CALM:
				_timer = 0.0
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
		tank.hit()
		_sfx.play("crack")
		_camera.add_trauma(0.4)
		fx.add_sparks(10, 500.0, Color(0.7, 0.9, 1.0))
		if tank.state == Tank.State.OK:
			tank.say(HIT_LINES.pick_random(), 1.5)
	else:
		_sfx.play("thud")


func on_explosion(point: Vector2, radius: float) -> void:
	if tank.state == Tank.State.OK and tank.global_position.distance_to(point) < radius + 50.0:
		tank.hit()
		_sfx.play("crack")
		if tank.state == Tank.State.OK:
			tank.say("Careful with the explosives!", 2.0)


func _on_tank_broke() -> void:
	_sfx.play("shatter")
	_sfx.play("splash")
	_camera.add_trauma(0.7)
	_main._hit_stop(0.15)
	var fx: Node2D = _main._spawn_fx(tank.bowl_point())
	fx.add_sparks(30, 900.0, Color(0.7, 0.9, 1.0))
	fx.add_dust(12, 120.0)
	tank.say("I CAN'T BREATHE! BUCKET! NOW!", 2.5)


func _on_rescued() -> void:
	_drag = Drag.NONE
	_sfx.play("splash")
	tank.say("...took you long enough.", 2.5)
	await get_tree().create_timer(2.0).timeout
	_repair(repair_cost, grumpy_time)


func _on_rescue_failed() -> void:
	_drag = Drag.NONE
	_sfx.play("boing")
	tank.say("I'll remember this.", 3.0)
	await get_tree().create_timer(1.5).timeout
	_repair(failed_repair_cost, failed_grumpy_time)


func _repair(cost: int, grumpy_seconds: float) -> void:
	var paid: int = _main.take_coins(cost, tank.bowl_point())
	tank.repair(grumpy_seconds)
	_sfx.play("clang", 0.8)
	_main._spawn_fx(tank.bowl_point() + Vector2(0, -90)).add_text("Repair: -%d coins" % paid, Color(1.0, 0.8, 0.4), 30, 1.4)


func _on_bot_stole(bot: Node2D) -> void:
	_main.take_coins(1, bot.global_position + Vector2(0, -40))
	if bot.carried % 3 == 1:
		_sfx.play("zip", 1.0 + bot.carried * 0.03)
	if not _said_steal:
		_said_steal = true
		tank.say("They're stealing OUR coins!", 2.0)


func _on_bot_ate(_bot: Node2D) -> void:
	var ate := false
	if _machine.hopper > 0:
		_machine.hopper -= 1
		ate = true
	elif _machine.state == 1 and _machine.batch > 1:   # Melting: it eats the molten batch.
		_machine.batch -= 1
		ate = true
	if ate:
		_sfx.play("chomp")
		if not _said_eat:
			_said_eat = true
			tank.say("Something's eating the scrap!", 2.0)


func _on_bot_escaped(bot: Node2D) -> void:
	if bot.carried > 0:
		_main._spawn_fx(bot.global_position + Vector2(0, -80)).add_text("Escaped with %d coins!" % bot.carried, Color(1, 0.5, 0.4), 30, 1.5)
		tank.say("They got away with %d coins!" % bot.carried, 2.0)


func on_junk_broken(junk: Node2D) -> void:
	if junk.has_method("is_bot") and junk.carried > 0:
		_main.add_coins(junk.carried, junk.global_position)
		_main._spawn_fx(junk.global_position + Vector2(0, -80)).add_text("+%d coins back!" % junk.carried, Color(1, 0.9, 0.5), 30, 1.2)


func status_text() -> String:
	var wave := ""
	match wave_state:
		Wave.CALM:
			wave = "Calm. Wave %d in %ds (W: call it now)" % [wave_number + 1, ceili(_timer)]
		Wave.SIREN:
			wave = "WAVE %d INCOMING in %ds!" % [wave_number, ceili(_timer)]
		Wave.ATTACK:
			wave = "WAVE %d: %d bots left" % [wave_number, get_tree().get_nodes_in_group("bots").size() + _to_spawn.size()]
	var bubbles := ""
	match tank.state:
		Tank.State.OK:
			bubbles = "Tank %d/%d" % [tank.health, tank.max_health] + ("  (grumpy)" if tank.is_grumpy() else "")
		Tank.State.FLOPPING:
			bubbles = "TANK BROKEN: drag Bubbles to the water! %.1fs" % maxf(tank.rescue_left, 0.0)
		_:
			bubbles = "Repairing the tank..."
	var move := "  Move tank: %s [T]" % ("any time" if move_any_time else "between waves")
	return "%s   ·   %s%s" % [wave, bubbles, move]
