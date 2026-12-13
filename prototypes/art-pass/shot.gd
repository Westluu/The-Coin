extends Node
## Art-pass helper, not part of the game. When the ART_SHOT environment
## variable is set, it plays a short scripted scene, saves screenshots and
## quits, so the look can be checked without playing by hand.
##   ART_SHOT=/path/prefix ART_SIZE=1280x720 godot --path prototypes/art-pass --fixed-fps 60
## saves prefix_01.png, prefix_02.png ... ART_SIZE sets the window size
## (see game.gd; without it the game opens maximised, as usual).

const Hand := preload("res://hand.gd")

var _main: Node
var _hand: Node2D
var _prefix := ""
var _n := 0
var _clock := 0.0   # Game time since the start, in seconds.


func setup(main: Node) -> void:
	_main = main
	_hand = main.get_node("Hand")
	_prefix = OS.get_environment("ART_SHOT")
	if OS.get_environment("ART_SOUND") == "":
		AudioServer.set_bus_mute(0, true)   # Scripted runs are silent unless ART_SOUND is set.
	# A window hidden behind others is not drawn at all (macOS), so nothing
	# would be saved: stay on top, out of the way in the bottom right corner.
	_keep_in_view.call_deferred()
	_run()


func _keep_in_view() -> void:
	var win := get_window()
	win.always_on_top = true
	var usable := DisplayServer.screen_get_usable_rect(win.current_screen)
	win.position = usable.end - win.size - Vector2i(12, 12)
	DisplayServer.window_move_to_foreground()


func _snap() -> void:
	_n += 1
	# A hidden window is not drawn, so don't wait for a picture for ever.
	var drawn := [false]
	var mark := func(): drawn[0] = true
	RenderingServer.frame_post_draw.connect(mark, CONNECT_ONE_SHOT)
	for i in 30:
		await get_tree().process_frame
		if drawn[0]:
			get_tree().root.get_texture().get_image().save_png("%s_%02d.png" % [_prefix, _n])
			return
	RenderingServer.frame_post_draw.disconnect(mark)
	print("(window hidden: no screenshot %02d)" % _n)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


## Glides the hand to a point over some seconds, easing in and out.
func _move(to: Vector2, seconds := 0.5) -> void:
	var from: Vector2 = Hand.pretend_mouse
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()
		Hand.pretend_mouse = from.lerp(to, smoothstep(0.0, 1.0, minf(t / seconds, 1.0)))


func _smash_all(group: String, limit := 99) -> void:
	for node in get_tree().get_nodes_in_group(group).slice(0, limit):
		if is_instance_valid(node) and node.health > 0:
			_main._hit_all([node], 10)


## Checks that real mouse input still reaches the game through the low-res
## view: the hand follows the pointer, a click smashes, a button orders.
func _input_test() -> void:
	Hand.pretend_mouse = Vector2.INF
	await _wait(0.5)
	var camera: Camera2D = _main.get_node("Camera")
	var junk: Node2D = get_tree().get_nodes_in_group("junk")[0]
	var target: Vector2 = junk.hit_point()
	# World to window: one window pixel is 1.25 world units.
	var window_size := Vector2(get_tree().root.size)
	var at := (target - camera.global_position) / 1.25 + window_size * 0.5
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	Input.parse_input_event(motion)
	# The hand reads the real pointer, so move it (this jumps your cursor).
	Input.warp_mouse(at)
	await _wait(0.3)
	print("hand at ", _hand.global_position.round(), ", wanted ", target.round())
	var before: int = junk.health
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		click.global_position = at
		Input.parse_input_event(click)
		await _wait(0.1)
	print("junk health ", before, " -> ", junk.health if is_instance_valid(junk) else 0)
	# Click the first order button.
	var button: Button = _main.triage._buttons["rusted"][0]
	var centre := button.get_global_rect().get_center()
	motion = InputEventMouseMotion.new()
	motion.position = centre
	motion.global_position = centre
	Input.parse_input_event(motion)
	await _wait(0.1)
	var junk_before := get_tree().get_nodes_in_group("junk").size()
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = centre
		click.global_position = centre
		Input.parse_input_event(click)
		await _wait(0.1)
	await _wait(0.3)
	print("orders placed ", _main.triage.orders_placed, ", junk ", junk_before, " -> ", get_tree().get_nodes_in_group("junk").size())
	var key := InputEventKey.new()
	key.keycode = KEY_2
	key.pressed = true
	Input.parse_input_event(key)
	await _wait(0.3)
	print("after key 2: orders placed ", _main.triage.orders_placed)
	await _snap()
	get_tree().quit()


## One click of the hand where it is now.
func _click() -> void:
	_hand._slam_left = _hand.slam_time
	_hand.held = true
	_hand.smashed.emit(_hand.global_position, _hand.hit_radius)
	await _wait(0.07)
	_hand.held = false
	_hand.released.emit(_hand.global_position)
	await _wait(0.09)


## Smashes whatever is in a group, one after another, like a player would.
func _smash_by_hand(group: String, limit: int) -> void:
	for i in limit:
		var targets := get_tree().get_nodes_in_group(group).filter(func(n): return is_instance_valid(n) and n.health > 0 and n.can_be_hit())
		if group == "junk":
			# Plain junk only, and none so close to a sleeping bot that the bot gets hit too.
			var sleepers := get_tree().get_nodes_in_group("bots").filter(func(b): return b.asleep)
			targets = targets.filter(func(n): return not n.has_method("is_bot") and sleepers.all(func(b): return b.global_position.distance_to(n.global_position) > 170.0))
		if targets.is_empty():
			return
		targets.sort_custom(func(a, b): return a.global_position.distance_to(_hand.global_position) < b.global_position.distance_to(_hand.global_position))
		var target: Node2D = targets[0]
		await _move(target.hit_point(), 0.22)
		for click in 12:
			if not is_instance_valid(target) or target.health <= 0:
				break
			Hand.pretend_mouse = target.hit_point()   # It may be walking.
			await get_tree().process_frame
			await _click()


## Saves every frame as a numbered PNG. It draws each frame itself, so it
## still works when the window is hidden behind others (when Godot's own
## movie recorder stops getting frames).
func _record_frames(prefix: String) -> void:
	var n := 0
	while true:
		await get_tree().process_frame
		RenderingServer.force_draw(false)
		get_tree().root.get_texture().get_image().save_png("%s_%04d.png" % [prefix, n])
		n += 1


## A short scripted round of play, for recording a clip (see the README).
func _demo() -> void:
	seed(11)
	if OS.get_environment("ART_FRAMES") != "":
		_record_frames(OS.get_environment("ART_FRAMES"))
	get_tree().create_timer(50.0, true, false, true).timeout.connect(func(): print("demo ran out of time"); get_tree().quit())
	if OS.get_environment("ART_NIGHT") != "":
		_main.night.set_on(true)
	_main.explosion_radius = 1.0
	_main.triage.wake_delay = Vector2(2.2, 2.8)
	_main.machine.melt_time = 3.2
	Hand.pretend_mouse = Vector2(-700, 150)
	await _wait(1.3)
	await _move(Vector2(-560, 60), 0.4)
	_main.triage.order("used")
	await _wait(1.5)
	await _smash_by_hand("junk", 2)
	# The bots wake up and go for the bowl. Wait until one is at it.
	await _move(Vector2(-700, 260), 0.3)
	for i in 150:
		await _wait(0.1)
		if get_tree().get_nodes_in_group("bots").any(func(b): return not b.asleep and b.job == 1):
			break
	await _wait(0.9)
	await _smash_by_hand("bots", 4)
	await _smash_by_hand("junk", 4)
	await _wait(0.3)
	# Sweep the scrap through the doorway, in three strokes.
	for stroke in [[Vector2(-980, -150), Vector2(30, -20)], [Vector2(-980, 40), Vector2(30, 0)], [Vector2(-980, 250), Vector2(30, 30)]]:
		await _move(stroke[0], 0.3)
		_hand._right_held = true
		await _wait(0.1)
		await _move(Vector2(-300, (stroke[0].y + stroke[1].y) * 0.5), 0.5)
		await _move(stroke[1], 0.25)
		_hand._right_held = false
		await _wait(0.1)
	# Net it into the machine.
	await _move(Vector2(200, -70), 0.4)
	await _wait(0.15)
	_hand.held = true
	for point in [Vector2(520, -70), Vector2(520, 0), Vector2(200, 0), Vector2(200, 75), Vector2(520, 75)]:
		await _move(point, 0.24)
	await _move(_main.machine.hopper_point(), 0.45)
	_hand.held = false
	_main._on_hand_released(_hand.global_position)
	await _wait(0.4)
	_main.machine.tap()
	await _move(Vector2(560, 170), 0.5)
	await _wait(4.4)
	# Spend the coins: open the mint machine's sign and buy a faster melt.
	await _move(_main.upgrades._station_point("machine") + Vector2(0, -40), 0.5)
	await _click()
	await _wait(1.0)
	_main.upgrades.buy("melt")
	await _wait(1.3)
	await _move(Vector2(420, 60), 0.4)
	await _click()
	await _move(Vector2(-500, 120), 0.8)
	await _wait(0.8)
	get_tree().quit()


## Runs the features the other scenes don't reach, printing what happened,
## so a broken one shows up as an error in the log.
func _check() -> void:
	seed(3)
	var triage: Node = _main.triage
	var tank: Node2D = triage.tank
	_main.explosion_radius = 1.0
	Hand.pretend_mouse = Vector2(-700, 250)
	await _wait(0.8)
	# Drag the bowl.
	var before := tank.position
	Hand.pretend_mouse = tank.bowl_point()
	await _wait(0.1)
	_hand.held = true
	_hand.smashed.emit(_hand.global_position, _hand.hit_radius)
	await _move(Vector2(-600, -150), 0.4)
	_hand.held = false
	_hand.released.emit(_hand.global_position)
	await _wait(0.2)
	print("bowl dragged: ", before.round(), " -> ", tank.position.round())
	# One of each bot, awake.
	_main.coins_made = 100
	for kind in 4:
		var bot: Node2D = triage._spawn_bot(kind)
		bot.position = Vector2(-900 + kind * 130, 200)
		bot.drop_height = 10.0
	await _wait(3.2)
	await _snap()                       # 1: every bot at work
	print("rocks in the air: ", get_tree().get_nodes_in_group("rocks").size(), ", water drunk: ", snappedf(tank.drained, 0.01))
	for rock in get_tree().get_nodes_in_group("rocks"):
		triage._knock(rock, rock.global_position + Vector2(-50, 0))
	await _wait(2.5)
	await _snap()                       # 2: later, bowl hit
	print("bowl hearts: ", tank.hearts_text())
	_smash_all("bots")
	await _wait(0.5)
	# Pay for a repair by clicking the sign.
	var health: int = tank.health
	Hand.pretend_mouse = tank.global_position + tank.SIGN.get_center()
	await _wait(0.1)
	await _click()
	await _wait(0.3)
	print("repair: health ", health, " -> ", tank.health, ", coins ", _main.coins_made)
	# Keys: chute, vacuum, move tank any time, broom, help.
	for keycode in [KEY_D, KEY_V, KEY_T, KEY_B, KEY_F1, KEY_H, KEY_S, KEY_F, KEY_C, KEY_M]:
		var key := InputEventKey.new()
		key.keycode = keycode
		key.pressed = true
		Input.parse_input_event(key)
		await _wait(0.1)
	_main.triage.order("rusted")
	await _wait(1.5)
	for junk in get_tree().get_nodes_in_group("junk").slice(0, 3):
		if is_instance_valid(junk):
			_main._hit_all([junk], 1)
	await _wait(0.3)
	await _snap()                       # 3: chute, vacuum, broom out, health dots
	print("chute ", _main.direct_to_hopper, ", vacuum ", _main.get_node("Junk").has_node("Vacuum"))
	tank.hit(20)
	await _wait(0.6)
	await _snap()                       # 4: lost
	print("lost: ", triage.lost)
	get_tree().quit()


## Opens every upgrade panel, buys everything and uses it, printing what
## changed (ART_UP=1).
func _upgrades_test() -> void:
	seed(5)
	_main.explosion_radius = 1.0
	var up: Node = _main.upgrades
	Hand.pretend_mouse = Vector2(-700, 150)
	await _wait(1.0)
	_main.coins_made = 60
	for station in ["tank", "tools", "robots", "machine"]:
		var at: Vector2 = up._station_point(station) + Vector2(0, -40)
		await _move(at, 0.5)
		await _wait(0.5)
		await _click()
		await _wait(0.4)
		await _snap()                   # 1 to 4: each panel, with 60 coins
		print(station, " open: ", up._open == station, ", rows ", up._rows.size(), ", panel ", up._panel.get_global_rect())
	# Buy one by clicking its button with a real mouse event.
	var button: Button = up._rows["melt"][0]
	var centre := button.get_global_rect().get_center()
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = centre
		click.global_position = centre
		Input.parse_input_event(click)
		await _wait(0.1)
	print("melt level after a real click: ", up.level("melt"), ", coins ", _main.coins_made, ", melt time ", _main.machine.melt_time)
	await _wait(0.3)
	await _snap()                       # 5: just bought
	# A click elsewhere closes the panel.
	await _move(Vector2(400, 0), 0.3)
	await _click()
	print("closed by clicking away: ", not up.is_open())
	# Buy everything.
	_main.coins_made = 999999
	var spent := 0
	for id in up.UPGRADES:
		while not up.is_maxed(id) and id != "aquarium":    # That one starts the boss.
			spent += up.price(id)
			up.buy(id)
	print("everything but the aquarium costs ", spent, " coins in all")
	var m: Node2D = _main.machine
	var t: Node2D = _main.triage.tank
	print("machine: melt %.2f, batch %d, per scrap %.2f, hopper %d" % [m.melt_time, m.batch_size, m.coins_per_scrap, m.hopper_cap()])
	print("hand: radius %.0f, damage %d, broom %.0f, net %d/%.0f" % [_hand.hit_radius, _main.mallet_damage, _hand.broom_width, _hand.net_capacity, _hand.net_radius])
	print("tank: hearts %d, shield %.1f, spit %.1f" % [t.max_health / 2, t.shield_time, _main.triage.spit_time])
	var vacuum: Node2D = _main.get_node("Junk").get_node_or_null("Vacuum")
	print("robots: vacuum ", vacuum != null, " speed ", vacuum.speed if vacuum else 0.0, ", chute ", _main.direct_to_hopper, ", auto order ", up.auto_order_on)
	_main.coins_made = 300
	for station in ["tank", "tools", "robots", "machine"]:
		var at: Vector2 = up._station_point(station) + Vector2(0, -40)
		await _move(at, 0.4)
		await _click()
		await _wait(0.4)
		await _snap()                   # 6 to 9: each panel, all bought
	await _move(Vector2(-600, 250), 0.4)
	await _click()
	# Play with it all: a premium crate against the shield and the spit.
	t.shield = 1.0
	_main.triage.wake_delay = Vector2(1.0, 1.5)
	_main.triage.order("premium")
	await _wait(2.0)
	await _smash_by_hand("junk", 6)
	await _snap()                       # 10: big mallet, wide broom, vacuum, chute
	for i in 80:
		await _wait(0.1)
		if not t.has_shield():
			break
	await _snap()                       # 11: the shield has popped (or a bot is soaked)
	print("shield popped: ", not t.has_shield(), ", hearts ", t.hearts_text(), "/", t.max_health / 2, ", stunned bots ", get_tree().get_nodes_in_group("bots").filter(func(b): return b.stunned > 0.0).size())
	_smash_all("bots")
	_hand._right_held = true
	await _move(Vector2(-900, 0), 0.3)
	await _move(Vector2(0, 0), 0.8)
	await _snap()                       # 12: the wide broom
	_hand._right_held = false
	await _wait(6.0)
	print("auto order: orders placed ", _main.triage.orders_placed, ", hopper ", m.hopper, ", coins ", _main.coins_made)
	await _snap()                       # 13
	get_tree().quit()


func _process(delta: float) -> void:
	_clock += delta


func _stamp(text: String) -> void:
	print("%2d:%02d  %s" % [int(_clock) / 60, int(_clock) % 60, text])


## Plays the game by itself for some minutes of game time and prints what
## happened and when: a rough check of the pacing (ART_PLAY=12). It plays
## like a steady, unhurried player: bots first, then repairs, upgrades
## (always the cheapest it can afford), orders, smashing, sweeping, netting.
func _play(minutes: float) -> void:
	seed(int(OS.get_environment("ART_SEED")) if OS.get_environment("ART_SEED") != "" else 3)
	var up: Node = _main.upgrades
	var triage: Node = _main.triage
	var tank: Node2D = triage.tank
	var machine: Node2D = _main.machine
	var minted := [0]
	machine.stamped.connect(func(count): minted[0] += count)
	up.bought.connect(func(id, at_level): _stamp("bought %s %d  (%d coins left)" % [id, at_level, _main.coins_made]))
	Hand.pretend_mouse = Vector2(-700, 150)
	await _wait(1.0)
	var next_report := 30.0
	var last_minted := 0
	var slow := 1.6    # A person is slower than the script: stretch its moves.
	while _clock < minutes * 60.0 and not triage.lost:
		if _clock >= next_report:
			_stamp("-- coins %d, minted %d (+%d in 30s), hearts %s/%d, orders %d, upgrades %d" % [
				_main.coins_made, minted[0], minted[0] - last_minted, tank.hearts_text(), tank.max_health / 2, triage.orders_placed, up.levels.values().reduce(func(a, b): return a + b)])
			last_minted = minted[0]
			next_report += 30.0
		await get_tree().process_frame
		# Bots first, awake or asleep.
		for i in 6:
			if get_tree().get_nodes_in_group("bots").is_empty():
				break
			await _smash_by_hand("bots", 1)
		if tank.can_repair() and _main.coins_made >= triage.repair_cost:
			await _move(tank.global_position + Vector2(105, 0), 0.4 * slow)
			triage._buy_repair()
			_stamp("repair")
		# Upgrades: the cheapest it can afford, up to two a round.
		for i in 2:
			var cheapest := ""
			for id in up.UPGRADES:
				if id != "aquarium" and up.can_buy(id) and (cheapest == "" or up.price(id) < up.price(cheapest)):
					cheapest = id
			if cheapest == "":
				break
			await _move(up._station_point(up.UPGRADES[cheapest].station) + Vector2(0, -40), 0.5 * slow)
			await _wait(0.6)
			up.buy(cheapest)
		# Order when the yard is empty.
		if get_tree().get_nodes_in_group("junk").is_empty():
			await _move(Vector2(-560, 60), 0.4 * slow)
			if triage._rusted_wait <= 0.0:
				triage.order("rusted")
			elif _main.coins_made >= 120:
				triage.order("premium")
			elif _main.coins_made >= 30:
				triage.order("used")
			await _wait(1.6)
		# Smash, a few at a time, so waking bots are seen to.
		await _smash_by_hand("junk", 3)
		if not get_tree().get_nodes_in_group("bots").is_empty():
			continue
		if not get_tree().get_nodes_in_group("junk").is_empty():
			continue
		var yard_scrap := get_tree().get_nodes_in_group("scrap").filter(func(p): return not p.in_mint).size()
		if yard_scrap > 12 and not _main.get_node("Junk").has_node("Vacuum"):
			var rows := clampi(ceili(700.0 / _hand.broom_width), 1, 4)
			for row in rows:
				var y := -260.0 + 680.0 * (row + 0.5) / rows
				await _move(Vector2(-1040, y), 0.35 * slow)
				_hand._right_held = true
				await _wait(0.1)
				await _move(Vector2(-300, y * 0.6), 0.55 * slow)
				await _move(Vector2(170, y * 0.12), 0.4 * slow)   # Right through the doorway.
				_hand._right_held = false
				await _wait(0.1)
		for load in 3:
			var mint_scrap := get_tree().get_nodes_in_group("scrap").filter(func(p): return p.in_mint).size()
			if mint_scrap <= 6 or machine.room() <= 0 or not triage.awake_bots().is_empty():
				break
			await _move(Vector2(200, -70), 0.45 * slow)
			_hand.held = true
			for point in [Vector2(520, -70), Vector2(520, 0), Vector2(200, 0), Vector2(200, 75), Vector2(520, 75)]:
				await _move(point, 0.26 * slow)
				if _hand.net_count >= _hand.net_capacity:
					break
			await _move(machine.hopper_point(), 0.45 * slow)
			_hand.held = false
			_main._on_hand_released(_hand.global_position)
			await _wait(0.2)
		if machine.state == 0 and machine.hopper > 0:
			machine.tap()
		await _wait(0.3)
	_stamp("END  lost %s, coins %d, minted %d, orders %d" % [triage.lost, _main.coins_made, minted[0], triage.orders_placed])
	var line := ""
	for id in up.UPGRADES:
		line += "%s %d/%d  " % [id, up.level(id), up.UPGRADES[id].levels]
	print(line)
	await _snap()
	get_tree().quit()


## Fights the boss by itself (ART_BOSS=1): a simple player that steps out of
## warnings, dashes through rings and dashes into the open mouth. Saves
## screenshots along the way, then loses once on purpose to try the retry.
func _boss_test() -> void:
	seed(9)
	if OS.get_environment("ART_FRAMES") != "":
		_record_frames(OS.get_environment("ART_FRAMES"))
	var fight: Node2D = _main.boss
	var tank: Node2D = _main.triage.tank
	Hand.pretend_mouse = Vector2(-500, 150)
	fight.steer = Vector2(-500, 150)
	await _wait(0.8)
	if OS.get_environment("ART_BOSS") == "2":
		# With the bowl's upgrades.
		_main.coins_made = 99999
		for id in ["heart", "shield", "spit"]:
			while not _main.upgrades.is_maxed(id):
				_main.upgrades.buy(id)
	fight.start()
	var snaps := [6.0, 12.5, 19.0, 21.5, 27.0, 32.0, 37.0, 44.0, 50.0, 56.0, 62.0, 70.0, 80.0, 90.0, 100.0, 120.0, 140.0]
	var retried := false
	var last_phase := 1
	while fight.is_active() and _clock < 240.0:
		await get_tree().process_frame
		if fight.state == 4:      # Lost.
			_stamp("lost at beat %.0f with the boss on %.1f" % [fight.beat, fight.hits_left])
			await _wait(1.0)
			await _snap()
			if retried:
				break
			retried = true
			_main.triage.handle_key(KEY_R)
			_stamp("retry: state %d, hearts %s, lost %s" % [fight.state, tank.hearts_text(), _main.triage.lost])
			continue
		if OS.get_environment("ART_BOSS") != "3" or retried:
			_boss_player(fight)     # ART_BOSS=3 stands still until it has lost once.
		if fight.phase != last_phase:
			last_phase = fight.phase
			_stamp("phase %d at beat %.0f, hearts %s" % [fight.phase, fight.beat, tank.hearts_text()])
		if not snaps.is_empty() and fight.beat >= snaps[0]:
			snaps.pop_front()
			await _snap()
			_stamp("beat %.1f: boss %.1f, hearts %s/%d, state %d" % [fight.beat, fight.hits_left, tank.hearts_text(), tank.max_health / 2, fight.state])
	_stamp("END  state %d, active %s, boss %.1f, hearts %s, aquarium %s, coins %d" % [fight.state, fight.is_active(), fight.hits_left, tank.hearts_text(), tank.aquarium, _main.coins_made])
	await _wait(1.0)
	await _snap()
	get_tree().quit()


func _boss_player(fight: Node2D) -> void:
	if fight.state != 1 and fight.state != 2:
		return
	var ball: Vector2 = fight._ball
	var goal := Vector2(-500, 230)
	var danger := false
	for h in fight._hazards:
		if h.kind == "drop" and not h.done:
			if fight._d(ball, h.at) < h.radius + 70.0:
				var away: Vector2 = ball - h.at
				if away.length() < 5.0:
					away = Vector2(1, 0.3)
				goal = h.at + away.normalized() * (h.radius + 200.0)
				danger = true
		elif h.kind == "lane" and fight.beat < h.hit + 2.0:
			if absf(ball.y - h.y) < fight.lane_half + 80.0:
				var side := 1.0 if h.y < 40.0 else -1.0
				goal = Vector2(ball.x, h.y + side * (fight.lane_half + 150.0))
				danger = true
		elif h.kind == "ring" and not h.done:
			var radius: float = (fight.beat - h.start) * fight.BEAT * fight.ring_speed
			var gap: float = fight._d(ball, h.at) - radius
			if gap < 85.0 and gap > -20.0:
				fight.steer = h.at
				fight.dash()
				return
	# Lasers: if a beam will be where he is, roll to the nearest spot clear of
	# every beam that is warned; if one fires on him before he gets clear, dash.
	if fight.beam_danger(ball, fight.beat + 1.5, 40.0):
		var arena: Rect2 = fight._arena
		var best := Vector2.INF
		for r in [50.0, 100.0, 150.0, 200.0, 260.0, 330.0]:
			for k in 24:
				var p: Vector2 = (ball + Vector2.from_angle(k * TAU / 24.0) * r).clamp(arena.position, arena.end)
				if not fight.beam_danger(p, fight.beat + 3.0, 45.0) and (best == Vector2.INF or ball.distance_to(p) < ball.distance_to(best)):
					best = p
			if best != Vector2.INF:
				break
		if best != Vector2.INF:
			goal = best
			danger = true
		if fight.beam_danger(ball, fight.beat + 0.12, 22.0):
			fight.steer = goal
			fight.dash()
			return
	if not danger and fight._boss.open:
		goal = fight._boss.position + Vector2(0, -20)
		if fight._d(ball, goal) < 360.0:
			fight.steer = goal
			fight.dash()
			return
	fight.steer = goal


func _run() -> void:
	if OS.get_environment("ART_BOSS") != "":
		_boss_test()
		return
	if OS.get_environment("ART_PLAY") != "":
		_play(float(OS.get_environment("ART_PLAY")))
		return
	if OS.get_environment("ART_UP") != "":
		_upgrades_test()
		return
	if OS.get_environment("ART_CHECK") != "":
		_check()
		return
	if OS.get_environment("ART_INPUT") != "":
		_input_test()
		return
	if OS.get_environment("ART_DEMO") != "":
		_demo()
		return
	seed(7)
	_main.explosion_radius = 1.0        # So a stray barrel can't end the run early.
	if OS.get_environment("ART_NIGHT") != "":
		_main.night.set_on(true)
	Hand.pretend_mouse = Vector2(-560, 120)
	get_tree().get_nodes_in_group("junk")[0].shiny = true    # So one shows in the pictures.
	await _wait(1.2)
	await _snap()                       # 1: opening state
	_main.triage.order("rusted")
	_main.coins_made = 200
	_main.triage.order("premium")
	await _wait(2.0)
	await _snap()                       # 2: an order has landed
	for junk in get_tree().get_nodes_in_group("junk").slice(0, 6):
		if is_instance_valid(junk) and not junk.has_method("is_bot"):
			_main._hit_all([junk], 10)
	await _wait(0.4)
	await _snap()                       # 3: mid-burst
	await _wait(1.5)
	# Sweep the scrap toward the doorway with the broom.
	Hand.pretend_mouse = Vector2(-900, 150)
	await _wait(0.2)
	_hand._right_held = true
	await _move(Vector2(-250, 60), 0.9)
	await _snap()                       # 4: sweeping
	await _move(Vector2(40, 0), 0.5)
	_hand._right_held = false
	await _move(Vector2(-420, 230), 0.3)
	await _wait(3.5)
	await _snap()                       # 5: bots awake and attacking
	_main.triage.tank.hit(3)
	_smash_all("bots")
	await _wait(1.2)
	await _snap()                       # 6: cracked bowl, repair sign
	# Into the mint room: net some scrap.
	_main._spill(Vector2(560, 40), 22)
	await _move(Vector2(560, 50), 0.8)
	await _wait(0.6)
	_hand.held = true
	await _wait(0.4)
	await _move(Vector2(690, -40), 0.5)
	await _snap()                       # 7: net full of scrap
	_hand.held = false
	_main._on_hand_released(_main.machine.hopper_point())
	await _wait(3.5)
	await _snap()                       # 8: melting
	await _wait(3.6)
	await _snap()                       # 9: stamped, coins flying
	await _wait(1.5)
	await _snap()                       # 10: coins on the pile
	# Back to the yard with the robot vacuum out.
	await _move(Vector2(-300, 200), 0.5)
	_main._toggle_vacuum()
	_main.triage.order("used")
	await _wait(1.6)
	for junk in get_tree().get_nodes_in_group("junk"):
		if is_instance_valid(junk) and not junk.has_method("is_bot"):
			_main._hit_all([junk], 10)
	await _wait(2.5)
	await _snap()                       # 11: vacuum at work
	_main.hud.toggle_help()
	await _wait(0.2)
	await _snap()                       # 12: help and debug text
	_main.hud.toggle_help()
	_main.triage.tank.hit(6)
	await _wait(1.0)
	await _snap()                       # 13: game over
	get_tree().quit()
