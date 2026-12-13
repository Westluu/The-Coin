extends Node
## Prototype 3's new layer on top of Prototype 2: Bubbles' tank, junkbots,
## rocks and junk orders. Main forwards clicks, swipes and releases here first.
##
## Bots come in the junk you order. Each order drops a pile of junk with a
## few sleeping bots hidden in it. A few seconds after landing they twitch
## (the warning), wake up and go for Bubbles' bowl. Smash one while it's
## still asleep for double scrap. Nothing arrives unless you order it. The
## rusted heap is free (it recharges) and has rusted bots: slow, one hit to
## break, and they only tap for half a heart. Paid orders bring the
## dangerous ones, so you choose when they come.
##
## The bowl has 3 hearts; at 0 it shatters and the game is over (R starts
## again). Cracks don't mend: click the sign under the stand to pay.
##
## Keys: 1 and 2 order junk. T lets you move the tank any time (by default
## only while no bot is awake). R restarts after losing.

const Layout := preload("res://layout.gd")
const Tank := preload("res://tank.gd")
const Bot := preload("res://bot.gd")
const Rock := preload("res://rock.gd")
const Art := preload("res://art.gd")

enum Drag { NONE, TANK }

@export_group("Orders")
## Coins you start with, so you can try an order straight away.
@export var starting_coins := 20
## Seconds before the free rusted heap can be ordered again.
@export var rusted_recharge := 20.0
@export var used_cost := 10
@export var premium_cost := 30
## Seconds after landing before a sleeping bot wakes (random in this range).
@export var wake_delay := Vector2(4.0, 9.0)
## With main's auto_trickle on: chance a piece of it is a sleeping rusted bot.
@export var rusted_chance := 0.2

@export_group("Repairs")
## Coins per crack fixed (standing in for cash until there's a casino).
@export var repair_cost := 25

@export_group("Bubbles' upgrades")
## WATER SPIT: seconds between spits. 0 = he can't spit yet.
@export var spit_time := 0.0
## How close a bot has to be for Bubbles to spit at it, and how long it is stunned.
@export var spit_range := 330.0
@export var spit_stun := 3.0
## AUTO ORDER: the free rusted heap is ordered by itself when the yard has
## this little junk left, and no bot is awake.
@export var auto_order_below := 3

## The orders you can place. Bots are picked from "bots", plus "extra" more
## chosen at random from the same list half the time.
var ORDERS := {
	"rusted": {"name": "Rusted heap", "junk": 4, "bots": [[Bot.Kind.RUSTED]], "extra": 1},
	"used": {"name": "Used junk", "junk": 5, "bots": [[Bot.Kind.THROWER, Bot.Kind.BITER]], "extra": 1},
	"premium": {"name": "Premium crate", "junk": 7, "bots": [[Bot.Kind.THROWER], [Bot.Kind.BITER], [Bot.Kind.SPONGE]], "extra": 1},
}

var tank: Node2D
var orders_placed := 0
var move_any_time := false
var lost := false

var _main: Node
var _layer: Node2D
var _machine: Node2D
var _sfx: Node
var _camera: Camera2D
var _drag := Drag.NONE
var _quip_timer := 12.0
var _said_drink := false
var _said_wake := false
var _had_awake := false
var _lose_label: Label
var _buttons := {}
var _rusted_wait := 0.0
var _spit_wait := 0.0

const QUIPS := ["Don't drop me.", "Faster, minion.", "I deserve a bigger tank.", "Is that a coin? Mine.", "You missed a spot.", "Smash more. I'm watching."]
const WORRIED_QUIPS := ["Fix my bowl. Now.", "I can see a CRACK.", "Is that a leak?", "Pay for the glass, minion."]
const HIT_LINES := ["Watch the glass!", "HEY!", "Do something!", "Ow. Rude."]
const LAST_HIT_LINES := ["ONE MORE AND I'M OUT!", "THE GLASS! FIX IT!", "I'm too pretty for the floor!"]
const ORDER_LINES := ["More junk? Bold.", "I hope you checked that crate.", "Something in there is twitching.", "Fine. Smash fast."]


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
	_lose_label = main.ui.get_node("Lose")
	_lose_label.visible = false
	_make_buttons(main.ui)
	main.add_coins(starting_coins, Layout.COIN_PILE + Vector2(0, -200))
	tank.say("Hello, minion. Protect me.", 3.0)


## Order buttons, top right. Clicks on them never reach the hand.
func _make_buttons(ui: Node) -> void:
	var box := HBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.position.y = 12
	box.add_theme_constant_override("separation", 12)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(box)
	var key := 1
	for id in ORDERS:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		Art.style_button(b)
		b.custom_minimum_size = Vector2(290 if id == "premium" else 250, 44)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(order.bind(id))
		box.add_child(b)
		# The price sits at the right end: a coin and a number.
		var price := HBoxContainer.new()
		price.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
		price.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		price.grow_vertical = Control.GROW_DIRECTION_BOTH
		price.position += Vector2(-12, -2)
		price.add_theme_constant_override("separation", 6)
		price.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var coin := TextureRect.new()
		coin.texture = Art.tex_doubled("coin")
		coin.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		price.add_child(coin)
		var amount := Label.new()
		amount.add_theme_font_size_override("font_size", 16)
		amount.add_theme_color_override("font_color", Color8(255, 220, 120))
		price.add_child(amount)
		b.add_child(price)
		_buttons[id] = [b, key, coin, amount]
		key += 1


func is_dragging() -> bool:
	return _drag != Drag.NONE


func awake_bots() -> Array:
	return get_tree().get_nodes_in_group("bots").filter(func(b): return not b.asleep)


func can_move_tank() -> bool:
	return move_any_time or awake_bots().is_empty()


func _cost(id: String) -> int:
	match id:
		"rusted": return 0
		"used": return used_cost
	return premium_cost


func _process(_delta: float) -> void:
	for id in _buttons:
		var b: Button = _buttons[id][0]
		var amount: Label = _buttons[id][3]
		b.text = "%d  %s" % [_buttons[id][1], ORDERS[id].name]
		if id == "rusted":
			amount.text = "FREE" if _rusted_wait <= 0.0 else "%ds" % ceili(_rusted_wait)
			b.disabled = lost or _rusted_wait > 0.0
			_buttons[id][2].visible = false
		else:
			amount.text = str(_cost(id))
			b.disabled = lost or _main.coins_made < _cost(id)
		amount.get_parent().modulate = Color(0.62, 0.52, 0.5) if b.disabled else Color.WHITE
		b.visible = _main.views.in_junkyard() and not _main.boss.is_active()   # You order from the junkyard.
	_rusted_wait = maxf(_rusted_wait - _delta, 0.0)
	if lost:
		return
	var hand: Node2D = _main.get_node("Hand")
	if _drag == Drag.TANK:
		# Keep the tank in the junkyard: bots fight there.
		var p := hand.global_position + Vector2(0, 120)
		p.x = minf(p.x, Layout.JUNKYARD.end.x - 90.0)
		tank.position = Layout.clamp_to_room(p, 70.0)
	# All the bots from orders dealt with: a little cheer.
	var bots := get_tree().get_nodes_in_group("bots").filter(func(b): return b.from_order)
	if not bots.is_empty():
		_had_awake = true
	elif _had_awake:
		_had_awake = false
		_main._spawn_fx(tank.global_position + Vector2(0, -300)).add_text("ALL CLEAR", Color(0.6, 1.0, 0.7), 44, 1.4)
		tank.say("Adequate.")
	_spit(_delta)
	if _main.upgrades.auto_order_on and not _main.boss.is_active() and _rusted_wait <= 0.0 and awake_bots().is_empty() \
			and get_tree().get_nodes_in_group("junk").size() < auto_order_below:
		order("rusted")
	_quip_timer -= _delta
	if _quip_timer <= 0.0 and not _main.boss.is_active():
		_quip_timer = randf_range(10.0, 16.0)
		tank.say((WORRIED_QUIPS if tank.can_repair() else QUIPS).pick_random())


## WATER SPIT: Bubbles spits at the nearest awake bot in range and stuns it.
func _spit(delta: float) -> void:
	if spit_time <= 0.0 or tank.state != Tank.State.OK:
		return
	_spit_wait = maxf(_spit_wait - delta, 0.0)
	if _spit_wait > 0.0:
		return
	var target: Node2D = null
	var nearest := spit_range
	for bot in awake_bots():
		var d: float = bot.global_position.distance_to(tank.global_position)
		if d < nearest and bot.stunned <= 0.0 and bot.health > 0:
			nearest = d
			target = bot
	if target == null:
		return
	_spit_wait = spit_time
	target.stunned = spit_stun
	tank.spit_at(target.global_position + Vector2(0, -50))
	_sfx.play("splash", 1.5)
	_main._spawn_fx(target.global_position + Vector2(0, -90)).add_text("SOAKED!", Color8(120, 220, 230), 28, 0.8)
	if randf() < 0.4:
		tank.say(["Ptooey!", "Take THAT.", "Wet. Like me."].pick_random(), 1.2)


## Pay for an order: a pile of junk drops in, with sleeping bots hidden in it.
func order(id: String) -> void:
	if lost or _main.boss.is_active():
		return
	var info: Dictionary = ORDERS[id]
	var cost := _cost(id)
	if id == "rusted":
		if _rusted_wait > 0.0:
			_sfx.play("clunk")
			return
		_rusted_wait = rusted_recharge
	elif _main.coins_made < cost:
		_sfx.play("clunk")
		tank.say("Can't afford it. Mint more coins.", 1.8)
		return
	# Drop somewhere in the junkyard, not on top of Bubbles.
	var drop := Vector2.ZERO
	for attempt in 20:
		drop = Vector2(randf_range(Layout.JUNKYARD.position.x + 200, Layout.JUNKYARD.end.x - 220), randf_range(-140, 230))
		if drop.distance_to(tank.position) > 330.0:
			break
	if cost > 0:
		_main.take_coins(cost, drop)
	orders_placed += 1
	var kinds: Array = []
	for choice in info.bots:
		kinds.append(choice.pick_random())
	for i in info.extra:
		if randf() < 0.5:
			kinds.append(info.bots.pick_random().pick_random())
	var spots: Array = []
	for i in info.junk + kinds.size():
		spots.append(drop + Vector2.from_angle(randf() * TAU) * randf_range(0, 170) * Vector2(1.0, 0.7))
	spots.shuffle()
	for i in info.junk:
		var junk: Node2D = _main.spawn_junk_at(spots.pop_back())
		junk.drop_height = randf_range(400, 900)   # Tumbles in as a cascade.
	for kind in kinds:
		var bot := _spawn_bot(kind)
		bot.position = spots.pop_back()
		bot.drop_height = randf_range(400, 900)
		bot.asleep = true
		bot.from_order = true
		bot.wake_in = randf_range(wake_delay.x, wake_delay.y)
	_main._spawn_fx(drop + Vector2(0, -260)).add_text(info.name.to_upper() + "!", Color(1, 0.85, 0.4), 40, 1.2)
	_sfx.play("rumble")
	_camera.add_trauma(0.3)
	if randf() < 0.6:
		tank.say(ORDER_LINES.pick_random(), 2.0)


## A sleeping rusted bot, from the free trickle of junk.
func spawn_rusted(spot: Vector2) -> Node2D:
	var bot := _spawn_bot(Bot.Kind.RUSTED)
	bot.position = spot
	bot.asleep = true
	bot.wake_in = randf_range(wake_delay.x, wake_delay.y)
	return bot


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
		Bot.Kind.RUSTED:
			bot.color = Color(0.7, 0.5, 0.35)
			bot.radius = 32.0
			bot.max_health = 1
			bot.scrap_count = 18
			bot.chunk_count = 2
			bot.walk_speed = 55.0
			bot.bite_windup = 0.8
			bot.bite_cooldown = 3.0
			bot.bite_damage = 1
		Bot.Kind.SPONGE:
			bot.color = Color(0.95, 0.85, 0.35)
			bot.max_health = 2
			bot.walk_speed = 130.0
	bot.broken.connect(_main._on_junk_broken)
	bot.landed.connect(_main._on_junk_landed)
	bot.threw.connect(_on_bot_threw)
	bot.bit.connect(_on_bot_bit)
	bot.drank.connect(_on_bot_drank)
	bot.woke.connect(_on_bot_woke)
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
		KEY_1, KEY_2, KEY_3:
			if _main.views.in_junkyard():
				order(["rusted", "used", "premium"][keycode - KEY_1])
		KEY_R:
			if lost and _main.boss.is_active():
				_main.boss.retry()      # A lost boss fight is fought again.
			elif lost:
				Engine.time_scale = 1.0
				get_tree().reload_current_scene()
		KEY_T:
			move_any_time = not move_any_time
			print("Move tank: ", "any time" if move_any_time else "only while no bot is awake")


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
## Damage in half-hearts: 2 = a whole heart, 1 = a rusted bot's tap.
func _hit_tank(halves := 2) -> void:
	if tank.state != Tank.State.OK:
		return
	if tank.has_shield():
		tank.pop_shield()
		_sfx.play("splash", 1.8)
		_main._spawn_fx(tank.bowl_point() + Vector2(0, -90)).add_text("BLOCKED!", Color8(190, 240, 246), 30, 0.8)
		_camera.add_trauma(0.15)
		tank.say(["Ha! Bubble.", "Missed me.", "Blocked. Obviously."].pick_random(), 1.3)
		return
	tank.hit(halves)
	_camera.add_trauma(0.4)
	_main._spawn_fx(tank.bowl_point()).add_sparks(10, 500.0, Color(0.7, 0.9, 1.0))
	if tank.state == Tank.State.OK:
		_sfx.play("crack")
		tank.say((LAST_HIT_LINES if tank.health <= 2 else HIT_LINES).pick_random(), 1.8)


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
	var how_far := "Before your first order, even." if orders_placed == 0 else "You placed %d order%s." % [orders_placed, "" if orders_placed == 1 else "s"]
	_lose_label.text = "BUBBLES IS OUT! GAME OVER\n%s\nPress R to try again." % how_far
	_lose_label.visible = true
	# Dim the game behind the words.
	(_main.ui.get_node("Alarm") as ColorRect).color = Color(0.13, 0.07, 0.1, 0.55)


## Different words for the game over screen (the boss fight uses this).
func show_lose_text(text: String) -> void:
	_lose_label.text = text


## Undoes a game over: the bowl is whole again and play goes on.
func revive() -> void:
	lost = false
	tank.restore()
	tank.say("Again! AGAIN!", 1.5)
	_lose_label.visible = false
	(_main.ui.get_node("Alarm") as ColorRect).color = Color(0, 0, 0, 0)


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
	var big: bool = bot.bite_damage >= 2
	_sfx.play("clang", 0.6 if big else 1.3)
	_main._spawn_fx(tank.bowl_point() + (bot.global_position - tank.global_position).normalized() * 50.0).add_text("BONK!" if big else "tap", Color(1, 0.5, 0.4), 30 if big else 22, 0.6)
	_hit_tank(bot.bite_damage)


func _on_bot_drank(_bot: Node2D) -> void:
	_sfx.play("chomp", 0.7)
	_hit_tank()
	if not _said_drink:
		_said_drink = true
		tank.say("It's drinking my WATER!", 2.0)


func _on_bot_woke(_bot: Node2D) -> void:
	_sfx.play("boing", 0.8)
	if not _said_wake:
		_said_wake = true
		tank.say("That junk is MOVING!", 2.0)


func on_junk_broken(junk: Node2D) -> void:
	if junk.has_method("is_bot") and junk.napped:
		_main._spawn_fx(junk.global_position + Vector2(0, -110)).add_text("CAUGHT NAPPING! x2 SCRAP", Color(1, 0.9, 0.4), 28, 1.0)
	if junk.has_method("is_bot") and junk.kind == Bot.Kind.SPONGE and junk.drink > 0.2 and not lost:
		_sfx.play("splash", 1.3)
		_main._spawn_fx(junk.global_position + Vector2(0, -80)).add_text("SQUEEZED!", Color(0.5, 0.8, 1.0), 30, 0.8)


func status_text() -> String:
	if lost:
		return "BUBBLES IS OUT. GAME OVER. Press R to try again."
	var bots := get_tree().get_nodes_in_group("bots")
	var awake := awake_bots().size()
	var line := "Orders: %d   Bots awake: %d, asleep: %d" % [orders_placed, awake, bots.size() - awake]
	line += "   ·   Bowl: %s/%d hearts" % [tank.hearts_text(), tank.max_health / 2]
	if tank.can_repair():
		line += " (fix: %d)" % repair_cost
	return line
