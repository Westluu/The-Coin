extends Node2D
## Wires the hand to the junk, adds the hit feedback ("juice"), and keeps
## junk dropping into the yard like the free rusted heap.
##
## Toggles while playing: H hit-stop, S squash, F flash and cracks,
## C screen shake, M sound. V switches the test robot vacuum on and off.

const Junk := preload("res://junk.gd")
## The junk scene. Open junk.tscn in the editor to tune how junk feels.
@export var junk_scene: PackedScene = preload("res://junk.tscn")
const Fx := preload("res://fx.gd")
const Vacuum := preload("res://vacuum.gd")
const Scrap := preload("res://scrap.gd")
const Layout := preload("res://layout.gd")
const Machine := preload("res://machine.gd")
const Coin := preload("res://coin.gd")
const Triage := preload("res://triage.gd")
const Views := preload("res://views.gd")

@export_group("Junk arrivals")
## Prototype 1 and 2's endless junk. Off in Prototype 3: junk only comes
## when you order it.
@export var auto_trickle := false
## Seconds between new junk dropping in.
@export var spawn_interval := 0.9
## No new junk drops in while this many are already in the yard.
@export var max_junk := 8
## Oldest scrap is removed past this many pieces, to keep things fast.
@export var max_scrap := 700

## The kinds of junk that drop in. weight = how often (relative), movers =
## which movements it can have. Everything else overrides junk.tscn's settings.
const KINDS := {
	small = {weight = 40, radius = 32.0, max_health = 2, scrap_count = 8, chunk_count = 2,
		color = Color(0.62, 0.66, 0.72), movers = ["still", "wander", "hop", "hop"]},
	medium = {weight = 35, radius = 52.0, max_health = 3, scrap_count = 16, chunk_count = 3,
		color = Color(0.55, 0.6, 0.68), movers = ["still", "still", "wander", "hop"]},
	big = {weight = 15, radius = 82.0, max_health = 6, scrap_count = 34, chunk_count = 5,
		color = Color(0.48, 0.52, 0.58), movers = ["still", "wander"], wander_speed = 25.0},
	explosive = {weight = 10, radius = 46.0, max_health = 2, scrap_count = 12, chunk_count = 3,
		color = Color(0.85, 0.27, 0.2), movers = ["still"], explosive = true},
}

@export_group("Sweeping")
## How much of the broom's speed scrap keeps when the broom lets it go
## (1 = it slides off as fast as the broom was moving).
@export var sweep_carry := 1.0
## Fastest the broom can fling scrap, so a wild flick doesn't launch it across the yard.
@export var sweep_max_speed := 1500.0
## How much the broom's speed is smoothed. Higher = follows the mouse more
## exactly but stutters; lower = smoother but the pile lags.
@export var sweep_smooth := 22.0
## How far in front of the broom head the pile reaches, in pixels.
@export var sweep_pile_depth := 46.0
## How quickly the pile gathers toward the middle of the head. 0 = not at all.
@export var sweep_funnel := 1.6
## How close to the doorway sliding scrap gets drawn in, and how hard.
@export var door_pull_range := 170.0
@export var door_pull := 2600.0

@export_group("Netting")
## Dropping the net within this distance of the hopper mouth puts the scrap in.
@export var hopper_radius := 100.0

@export_group("Coins")
## What one tin coin is worth.
@export var coin_worth := 1.0
## Oldest coins are removed past this many, to keep things fast.
@export var max_coins := 500

@export_group("Explosions")
@export var explosion_radius := 200.0
## Hits dealt to every piece of junk in range.
@export var explosion_damage := 2
## Short delay before the blast, so chain reactions ripple instead of all popping at once.
@export var explosion_delay := 0.1
@export_range(0.0, 1.0) var explosion_shake := 0.8

@export_group("Hit-stop")
## Freeze the game for a split second on impact.
@export var hit_stop_enabled := true
## Freeze on a normal hit, in seconds.
@export_range(0.0, 0.3, 0.01) var hit_stop_time := 0.05
## Freeze when the junk breaks, in seconds. Longer, so the final blow lands harder.
@export_range(0.0, 0.3, 0.01) var break_stop_time := 0.12

@export_group("Screen shake")
## Shake added by a normal hit (0 to 1; the shake is this squared).
@export_range(0.0, 1.0) var hit_shake := 0.3
@export_range(0.0, 1.0) var break_shake := 0.55

@export_group("Burst")
@export var hit_sparks := 6
@export var break_sparks := 16
@export var break_dust := 10

@onready var _hand: Node2D = $Hand
@onready var _junk_layer: Node2D = $Junk
@onready var _camera: Camera2D = $Camera
@onready var _sfx: Node = $Sfx
@onready var _status: Label = $UI/Status

var machine: Node2D
## Q5 comparison: scrap goes straight from the doorway into the hopper, with
## no mint room floor and no net. Press D while playing to switch.
var direct_to_hopper := false
## Coins on the pile right now. Thieves and repairs take from it.
var coins_made := 0
var coin_value := 0.0
var triage: Node
var views: Node2D
var _coins_on_pile := 0

var _spawn_timer := 0.0
var _broom_last := Vector2.ZERO
var _broom_vel := Vector2.ZERO
var _stroke_live := false
var _pile := 0
var _clink_wait := 0
var _dust_wait := 0.0
var _freeze_until := 0
var _freeze_id := 0


func _ready() -> void:
	add_to_group("main")
	_hand.smashed.connect(_on_hand_smashed)
	_hand.swiped.connect(_on_hand_swiped)
	_hand.released.connect(_on_hand_released)
	machine = Machine.new()
	machine.position = Layout.MACHINE
	machine.stamped.connect(_on_stamped)
	machine.melt_started.connect(func(): _sfx.play("rumble"))
	_junk_layer.add_child(machine)
	triage = Triage.new()
	triage.name = "Triage"
	add_child(triage)
	triage.setup(self, _junk_layer, machine, _sfx, _camera)
	views = Views.new()
	add_child(views)
	views.setup(self, _camera)
	for i in 4:
		_spawn_junk()


func _process(delta: float) -> void:
	Junk.hand_position = _hand.global_position
	_spawn_timer -= delta
	if auto_trickle and _spawn_timer <= 0.0:
		_spawn_timer = spawn_interval
		if get_tree().get_nodes_in_group("junk").size() < max_junk:
			_spawn_junk()
	var scrap := get_tree().get_nodes_in_group("scrap")
	for i in maxi(scrap.size() - max_scrap, 0):
		scrap[i].queue_free()
	_hand.net_mode = Layout.in_mint_room(_hand.global_position) and not triage.is_dragging()
	if triage.is_dragging():
		pass
	elif _hand.net_mode:
		_scoop(scrap)
	_sweep(scrap, delta)
	_doorway_pull(scrap, delta)
	var coins := get_tree().get_nodes_in_group("coins")
	for i in maxi(coins.size() - max_coins, 0):
		coins[i].queue_free()
	_update_status()


## Holding the button in the mint room scoops up scrap under the net.
func _scoop(scrap: Array) -> void:
	if not _hand.held:
		return
	for piece in scrap:
		if _hand.net_count >= _hand.net_capacity:
			return
		if piece.in_mint and piece.height < 6.0 and piece.global_position.distance_to(_hand.global_position) < _hand.net_radius:
			piece._collected = true
			piece.queue_free()
			_hand.net_count += 1
			if _hand.net_count % 3 == 0:
				_sfx.play("collect", 0.8 + _hand.net_count * 0.02)


## Letting go of the net: over the hopper the scrap goes in, anywhere else it spills.
func _on_hand_released(point: Vector2) -> void:
	if triage.on_release(point):
		return
	var count: int = _hand.net_count
	if count == 0:
		return
	_hand.net_count = 0
	if point.distance_to(machine.hopper_point()) < hopper_radius:
		machine.add_scrap(count)
		_sfx.play("plop", 1.0 - count * 0.01)
		var fx := _spawn_fx(machine.hopper_point())
		fx.add_dust(5, 50.0)
		fx.add_text("+%d" % count, Color(1, 0.9, 0.5), 30, 0.6)
	else:
		_spill(point, count)


func _spill(point: Vector2, count: int) -> void:
	for i in count:
		var piece := Scrap.new()
		piece.in_mint = Layout.in_mint_room(point)
		piece.position = point + Vector2(randf_range(-20, 20), randf_range(-10, 10))
		piece.height = 30.0
		piece.velocity = Vector2.from_angle(randf() * TAU) * randf_range(30, 150)
		piece.color = Color(0.58, 0.62, 0.68).lightened(randf_range(-0.2, 0.2))
		piece.piece_size = randf_range(6, 12)
		_junk_layer.add_child(piece)


func _on_stamped(count: int) -> void:
	var die: Vector2 = machine.die_point()
	var fx := _spawn_fx(die + Vector2(0, -40))
	_sfx.play("clang")
	_sfx.play("ding")
	fx.add_text("+%d coins" % count, Color(1.0, 0.9, 0.5), 40, 0.9)
	fx.add_sparks(16, 700.0, Color(1.0, 0.95, 0.6))
	fx.add_ring(200.0, 0.35, Color(1.0, 0.9, 0.5, 0.8))
	_camera.add_trauma(0.35)
	add_coins(count, die)


## Coins fly from a point onto the pile.
func add_coins(count: int, from: Vector2) -> void:
	coins_made += count
	coin_value = coins_made * coin_worth
	for i in count:
		var coin := Coin.new()
		coin.grade = 1
		coin.start = from
		var spot := Vector2.from_angle(randf() * TAU) * randf() * Vector2(100, 50)
		coin.target = Layout.COIN_PILE + spot
		# The pile builds up in the middle as more coins land.
		coin.rest_height = minf(_coins_on_pile * 0.12, 45.0) * (1.0 - spot.length() / 100.0)
		coin.flight_time = randf_range(0.45, 0.7)
		coin.delay = i * 0.04
		coin.landed.connect(_on_coin_landed)
		_coins_on_pile += 1
		_junk_layer.add_child(coin)


## Coins fly off the pile to a point (a thief, or the tank for a repair).
## Returns how many were taken.
func take_coins(count: int, to: Vector2) -> int:
	var taken := mini(count, coins_made)
	coins_made -= taken
	coin_value = coins_made * coin_worth
	_coins_on_pile = maxi(_coins_on_pile - taken, 0)
	var pile := get_tree().get_nodes_in_group("coins")
	for i in mini(taken, pile.size()):
		pile[pile.size() - 1 - i].fly_away(to)
	return taken


func _on_coin_landed(coin: Node2D) -> void:
	if randf() < 0.5:
		_sfx.play("collect", randf_range(0.95, 1.2))


func _update_status() -> void:
	var machine_text := ""
	match machine.state:
		Machine.State.IDLE:
			machine_text = "waiting for scrap" if machine.hopper == 0 else "tap it to melt a partial batch, or fill the hopper"
		Machine.State.MELTING:
			machine_text = "melting %d%%" % int(machine._melt * 100)
		Machine.State.STAMPING:
			machine_text = "stamping"
	_status.text = "%s\nHopper: %d/%d   Machine: %s   Coins: %d" % [
		triage.status_text(), machine.hopper, machine.batch_size, machine_text, coins_made]


## The broom. Its head is a wide bar across the direction of travel. Scrap
## the bar reaches is carried along in front of it as one pile, and keeps
## the broom's speed when the broom stops or lifts, so a flick sends the
## pile sliding. The pile slowly funnels toward the middle of the head.
func _sweep(scrap: Array, delta: float) -> void:
	var hand_at: Vector2 = _hand.global_position
	var moved := hand_at - _broom_last
	_broom_last = hand_at
	# The mouse reports in bursts, so smooth the speed or the pile stutters.
	_broom_vel = _broom_vel.lerp(_hand.velocity, 1.0 - exp(-sweep_smooth * delta)) if delta > 0.0 else _broom_vel
	var speed := _broom_vel.length()
	if not _hand.broom:
		_stroke_live = false
		_pile = 0
		return
	if delta == 0.0:
		return
	var dir: Vector2 = _hand.broom_dir
	var side := dir.orthogonal()
	var half: float = _hand.broom_width * 0.5
	# This frame the bar covered everything from where it was to where it is.
	var reach := maxf(moved.dot(dir), 0.0) + 16.0
	var carried := _broom_vel.limit_length(sweep_max_speed) * sweep_carry
	var count := 0
	var funnel := (1.0 - exp(-sweep_funnel * delta)) * clampf(speed / 300.0, 0.0, 1.0)
	for piece in scrap:
		if piece.in_mint or piece.height > 10.0:
			continue
		var rel: Vector2 = piece.global_position - hand_at
		var along := rel.dot(dir)
		var across := rel.dot(side)
		if absf(across) > half or along < -reach or along > sweep_pile_depth:
			continue
		count += 1
		# Each piece has its own place in the pile so they don't stack on a line.
		var place := 10.0 + float(piece.get_instance_id() % 23)
		if along < place:
			piece.global_position += dir * (place - along)
		piece.global_position -= side * across * funnel
		# The pile moves exactly with the broom, and stops when it stops.
		piece.velocity = carried
		piece.spin = lerpf(piece.spin, speed * 0.01 * signf(across + 0.01), 0.2)
		piece.queue_redraw()
	if count > _pile:
		_clink_wait -= count - _pile
		if _clink_wait <= 0:
			_clink_wait = 3
			_sfx.play("collect", 1.3 + minf(count, 30) * 0.02)
	_pile = count
	# One swish and a puff of dust per stroke.
	if speed > 420.0 and not _stroke_live:
		_stroke_live = true
		_sfx.play("swish", randf_range(0.9, 1.15))
	elif speed < 160.0:
		_stroke_live = false
	_dust_wait -= delta
	if speed > 260.0 and _dust_wait <= 0.0:
		_dust_wait = 0.07
		var fx := _spawn_fx(hand_at + side * randf_range(-half, half))
		fx.z_index = 0
		fx.add_dust(1, 30.0 + speed * 0.03)


## The doorway draws in scrap that is sliding nearby, so a pile aimed
## roughly at it goes through.
func _doorway_pull(scrap: Array, delta: float) -> void:
	var door := Vector2(Layout.JUNKYARD.end.x + Layout.FENCE, 0)
	for piece in scrap:
		if piece.in_mint or piece.height > 10.0 or piece.velocity.length() < 40.0:
			continue
		var to: Vector2 = door - piece.global_position
		if to.x < door_pull_range and absf(to.y) < Layout.DOOR_HALF + door_pull_range * 0.6:
			piece.velocity += to.normalized() * door_pull * delta


func _toggle_vacuum() -> void:
	var existing := _junk_layer.get_node_or_null("Vacuum")
	if existing:
		existing.queue_free()
		print("Vacuum off")
		return
	var vacuum := Vacuum.new()
	vacuum.name = "Vacuum"
	vacuum.position = Vector2(Layout.JUNKYARD.end.x - 60, 0)
	_junk_layer.add_child(vacuum)
	print("Vacuum on")


## Scrap slid through the doorway: it carries on into the mint room.
func on_scrap_through_door(scrap: Node2D) -> void:
	if direct_to_hopper:
		scrap._collected = true
		scrap.queue_free()
		machine.add_scrap(1)
		_sfx.play("plop", 1.2 + randf() * 0.2)
		return
	scrap.in_mint = true
	scrap.velocity.x = maxf(scrap.velocity.x, 250.0)
	_sfx.play("collect", 1.0 + randf() * 0.2)


## The vacuum empties its bag at the doorway: the scrap tumbles into the mint room.
func on_vacuum_emptied(count: int) -> void:
	if direct_to_hopper:
		machine.add_scrap(count)
		_sfx.play("plop")
		return
	for i in count:
		var piece := Scrap.new()
		piece.in_mint = true
		piece.position = Vector2(Layout.MINT.position.x + 10, randf_range(-60, 60))
		piece.velocity = Vector2(randf_range(150, 400), randf_range(-150, 150))
		piece.vertical_speed = randf_range(100, 300)
		piece.spin = randf_range(-8, 8)
		piece.color = Color(0.58, 0.62, 0.68).lightened(randf_range(-0.2, 0.2))
		piece.piece_size = randf_range(6, 12)
		_junk_layer.add_child(piece)
	_sfx.play("collect")


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed:
		return
	match event.keycode:
		KEY_H:
			hit_stop_enabled = not hit_stop_enabled
			print("Hit-stop ", "on" if hit_stop_enabled else "off")
		KEY_S:
			Junk.squash_enabled = not Junk.squash_enabled
			print("Squash and stretch ", "on" if Junk.squash_enabled else "off")
		KEY_F:
			Junk.flash_cracks_enabled = not Junk.flash_cracks_enabled
			print("Flash and cracks ", "on" if Junk.flash_cracks_enabled else "off")
		KEY_C:
			_camera.shake_enabled = not _camera.shake_enabled
			print("Screen shake ", "on" if _camera.shake_enabled else "off")
		KEY_V:
			_toggle_vacuum()
		KEY_B:
			_hand.broom_equipped = not _hand.broom_equipped
		KEY_1, KEY_2, KEY_3, KEY_T, KEY_R:
			triage.handle_key(event.keycode)
		KEY_D:
			direct_to_hopper = not direct_to_hopper
			$Floor.show_chute = direct_to_hopper
			$Floor.queue_redraw()
			print("Loading: ", "straight to hopper" if direct_to_hopper else "net")
		KEY_M:
			_sfx.enabled = not _sfx.enabled
			print("Sound ", "on" if _sfx.enabled else "off")


func _on_hand_smashed(point: Vector2, hit_radius: float) -> void:
	if triage.on_press(point, hit_radius):
		return
	if Layout.in_mint_room(point):
		if machine.is_tap(point):
			machine.tap()
		return
	var hits: Array = []
	for junk in get_tree().get_nodes_in_group("junk"):
		if junk.is_hit_by(point, hit_radius):
			hits.append(junk)
	_hit_all(hits)


func _on_hand_swiped(from: Vector2, to: Vector2, hit_radius: float) -> void:
	if triage.is_dragging():
		return
	triage.on_swipe(from, to, hit_radius)
	if Layout.in_mint_room(to):
		return
	var hits: Array = []
	for junk in get_tree().get_nodes_in_group("junk"):
		if junk.is_swiped_by(from, to, hit_radius):
			hits.append(junk)
	_hit_all(hits)


func _hit_all(hits: Array, damage := 1) -> void:
	var broke_anything := false
	for junk in hits:
		var top: Vector2 = junk.global_position + Vector2(0, -junk.radius * 1.2)
		if junk.hit(damage):
			broke_anything = true
			_break_effects(junk.global_position, junk.radius)
		else:
			_hit_effects(top)
	if broke_anything:
		_hit_stop(break_stop_time)
	elif not hits.is_empty():
		_hit_stop(hit_stop_time)


func _hit_effects(point: Vector2) -> void:
	var fx := _spawn_fx(point)
	fx.add_sparks(hit_sparks, 500.0)
	_camera.add_trauma(hit_shake)
	_sfx.play("hit")


func _break_effects(point: Vector2, size: float) -> void:
	var fx := _spawn_fx(point)
	fx.add_sparks(break_sparks, 750.0)
	fx.add_dust(break_dust, size * 2.0)
	fx.add_ring(size * 3.0)
	_camera.add_trauma(break_shake)
	_sfx.play("break", 50.0 / size)


func _spawn_fx(point: Vector2) -> Node2D:
	var fx := Fx.new()
	fx.position = point
	fx.z_index = 10
	add_child(fx)
	return fx


func _hit_stop(duration: float) -> void:
	if not hit_stop_enabled or duration <= 0.0:
		return
	# Freeze everything by stopping game time, then restart it on a real-time
	# clock. If hits overlap, the freeze ends at the latest end time.
	var until := Time.get_ticks_msec() + int(duration * 1000.0)
	if until <= _freeze_until:
		return
	_freeze_until = until
	_freeze_id += 1
	var my_id := _freeze_id
	Engine.time_scale = 0.0
	await get_tree().create_timer(duration, true, false, true).timeout
	# Only the most recent freeze is allowed to end it.
	if my_id == _freeze_id:
		Engine.time_scale = 1.0


func _spawn_junk() -> void:
	var area: Rect2 = Junk.yard.grow(-120)
	# Keep clear of Bubbles' tank, so it stays visible.
	var spot := Vector2.ZERO
	for attempt in 12:
		spot = Vector2(randf_range(area.position.x, area.end.x - 150), randf_range(area.position.y, area.end.y))
		if spot.distance_to(triage.tank.position) > 220.0:
			break
	if auto_trickle and randf() < triage.rusted_chance:
		triage.spawn_rusted(spot)
	else:
		spawn_junk_at(spot)


## One random piece of junk dropping in at a spot (also used by junk orders).
func spawn_junk_at(spot: Vector2) -> Node2D:
	var kind: Dictionary = _pick_kind()
	var junk := junk_scene.instantiate()
	for key in kind:
		if key not in ["weight", "movers"]:
			junk.set(key, kind[key])
	match kind.movers.pick_random():
		"wander": junk.movement = Junk.Movement.WANDER
		"hop": junk.movement = Junk.Movement.HOP
	junk.position = Layout.clamp_to_room(spot, 60.0)
	junk.broken.connect(_on_junk_broken)
	junk.landed.connect(_on_junk_landed)
	_junk_layer.add_child(junk)
	return junk


func _pick_kind() -> Dictionary:
	var total := 0
	for k in KINDS.values():
		total += k.weight
	var roll := randi_range(1, total)
	for k in KINDS.values():
		roll -= k.weight
		if roll <= 0:
			return k
	return KINDS.medium


func _on_junk_landed(junk: Node2D) -> void:
	_sfx.play("thud", 50.0 / junk.radius)
	_camera.add_trauma(0.08 * junk.radius / 50.0)
	_spawn_fx(junk.global_position).add_dust(6, junk.radius * 1.2)


func _on_junk_broken(junk: Node2D) -> void:
	triage.on_junk_broken(junk)
	if junk.explosive:
		_explode(junk.global_position)


func _explode(point: Vector2) -> void:
	await get_tree().create_timer(explosion_delay).timeout
	var fx := _spawn_fx(point)
	fx.add_sparks(30, 1100.0, Color(1.0, 0.55, 0.15))
	fx.add_dust(16, explosion_radius * 0.8)
	fx.add_ring(explosion_radius * 2.0, 0.35, Color(1.0, 0.7, 0.3, 0.9))
	_camera.add_trauma(explosion_shake)
	_sfx.play("explode")
	triage.on_explosion(point, explosion_radius)
	# Blow nearby scrap outward.
	for scrap in get_tree().get_nodes_in_group("scrap"):
		var offset: Vector2 = scrap.global_position - point
		if offset.length() < explosion_radius * 1.3:
			scrap.velocity += offset.normalized() * 700.0 * (1.0 - offset.length() / (explosion_radius * 1.3))
			scrap.vertical_speed = maxf(scrap.vertical_speed, 400.0)
	var hits: Array = []
	for junk in get_tree().get_nodes_in_group("junk"):
		if junk.health > 0 and junk.can_be_hit() and junk.global_position.distance_to(point) <= explosion_radius + junk.radius:
			hits.append(junk)
	_hit_all(hits, explosion_damage)
