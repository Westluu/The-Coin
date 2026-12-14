class_name Run
extends Node3D
## One location's playthrough: the root script of each location scene. Owns RunState,
## Stats and the seeded rng, and hands each system its part in setup().
## The only node that turns flow changes into calls on systems.

const ARRIVING_SECONDS := 1.5  ## Bubbles settles in; skippable once there is a skip button
const BROKEN_SECONDS := 3.0    ## Bubbles flops on the floor before the workshop resets

var location: LocationDef
var state: RunState
var profile: ProfileState
var flow: Flow
var stats := Stats.new()
var rng := RandomNumberGenerator.new()
var wallet := Wallet.new()
var smash := Smash.new()
var yard := Yard.new()
var bots := Bots.new()
var scrap_field := ScrapField.new()
var orders := Orders.new()

@onready var conveyor: Conveyor = %Conveyor
@onready var machine: MintMachine = %MintMachine
@onready var coin_pile: CoinPile = %CoinPile
@onready var fence: Fence = %Fence
@onready var tank: Tank = %Tank
var fx := Fx.new()
var hud: Hud = preload("res://ui/hud.tscn").instantiate()
var signpost_panel: SignpostPanel = preload("res://ui/signpost_panel.tscn").instantiate()

@onready var glove: Glove = %Glove
@onready var gate_signpost: Signpost = %GateSignpost
@onready var drop_zone: Marker3D = %DropZone

var _arriving_left := 0.0
var _broken_left := 0.0
var _queued: Array[Callable] = []


func setup(location_: LocationDef, state_: RunState, profile_: ProfileState, flow_: Flow) -> void:
	location = location_
	state = state_
	profile = profile_
	flow = flow_
	rng.seed = state.rng_seed
	wallet.name = "Wallet"
	add_child(wallet)
	wallet.setup(state.wallet)
	wallet.changed.connect(Events.money_changed.emit)
	for system: Node in [smash, yard, bots, scrap_field, orders]:
		system.name = system.get_script().get_global_name()
		add_child(system)
	rebuild_stats()
	tank.setup(state.tank, stats)
	tank.was_hit.connect(Events.tank_hit.emit)
	tank.repaired.connect(Events.tank_repaired.emit)
	tank.broken.connect(_on_tank_broken)
	bots.setup(rng, tank)
	bots.bot_woke.connect(Events.bot_woke.emit)
	bots.bot_warning.connect(Events.bot_warning.emit)
	bots.bot_attacked.connect(Events.bot_attacked.emit)
	bots.bot_broken.connect(func(bot: Bot) -> void:
		scrap_field.burst(bot.position, bot.def.metal, bot.scrap_units())
		Events.bot_broken.emit(bot.def.id, bot.position, bot.was_asleep_when_broken))
	smash.setup(stats, yard, bots)
	smash.smashed.connect(Events.smashed.emit)
	yard.junk_hit.connect(Events.junk_hit.emit)
	yard.junk_broke.connect(func(junk: Junk) -> void:
		scrap_field.burst(junk.position, junk.def.metal, junk.scrap_units()))
	scrap_field.setup(rng)
	scrap_field.burst_out.connect(Events.scrap_burst.emit)
	orders.setup(state.orders, wallet, yard, flow, rng, bots)
	orders.drop_zone = drop_zone.position
	orders.placed.connect(Events.order_placed.emit)
	orders.delivered.connect(Events.delivery_landed.emit)
	add_child(signpost_panel)
	gate_signpost.pressed.connect(func(s: Signpost) -> void: signpost_panel.toggle(s, _order_rows))
	glove.swung.connect(func(_at: Vector3) -> void: signpost_panel.close())
	add_child(fx)
	add_child(hud)
	hud.setup(wallet, tank)
	coin_pile.setup(wallet)
	Music.play("workshop")
	glove.setup(stats)
	glove.swung.connect(smash.resolve)
	glove.swept.connect(scrap_field.push)
	machine.setup(state.machine, stats, wallet)
	machine.melt_started.connect(Events.melt_started.emit)
	machine.stamped.connect(func(batch: Dictionary[StringName, int], coins: float) -> void:
		Events.coins_stamped.emit(batch, coins, machine.chute_position()))
	conveyor.setup(scrap_field, machine.accept)
	fence.setup(wallet, stats)
	fence.fenced.connect(Events.fenced.emit)
	conveyor.stalled_changed.connect(Events.conveyor_stalled.emit)
	flow.state_changed.connect(_on_flow_changed)


## A fresh run at `location`: its starting cash, no coins, the goal not bought.
static func new_state(location_: LocationDef, rng_seed: int) -> RunState:
	var s := RunState.new()
	s.location = location_.id
	s.rng_seed = rng_seed
	s.wallet.cash = location_.starting_cash
	return s


## The gate signpost's list: every order this location sells, with its price or recharge.
func _order_rows() -> Array[SignpostPanel.Row]:
	var rows: Array[SignpostPanel.Row] = []
	for def in location.orders:
		var wait := orders.cooldown(def)
		var text := "%ds" % ceili(wait) if wait > 0.0 else ("Free" if def.price.amount == 0.0 else "$" + Money.format(def.price.amount))
		rows.append(SignpostPanel.Row.of(def.id, def.title, text, orders.can_order(def), queue.bind(orders.order.bind(def))))
	return rows


## Scrap units anywhere between the floor and the press: on the floor, on the belt, in the
## hopper and melting. Self-play adds what was stamped to prove nothing is lost.
func scrap_units_held() -> int:
	return scrap_field.total_units() + conveyor.units_on_belt() + machine.hopper_units() + machine.batch_units()


func rebuild_stats() -> void:
	var upgrades: Array[UpgradeDef] = []
	for id in state.upgrade_levels:
		upgrades.append(Catalog.upgrade(id))
	stats.rebuild(Catalog.stat_bases(), state.upgrade_levels, upgrades, [])


## The tank doesn't know what breaking means; Run does. In Playing it is game over.
func _on_tank_broken() -> void:
	Events.tank_broken.emit()
	if flow.state == Flow.State.PLAYING:
		flow.go(Flow.State.TANK_BROKEN)


func _on_flow_changed(_from: Flow.State, to: Flow.State) -> void:
	if to == Flow.State.ARRIVING:
		_arriving_left = ARRIVING_SECONDS
	elif to == Flow.State.TANK_BROKEN:
		# Game over costs the coin pile and the yard; cash, upgrades and the machine stay.
		wallet.lose_coin_pile()
		clear_yard()
		_broken_left = BROKEN_SECONDS


## Empties the yard: junk, bots, loose scrap and what rides the belt.
func clear_yard() -> void:
	yard.clear()
	bots.clear()
	scrap_field.clear()
	conveyor.clear()


func _process(_delta: float) -> void:
	gate_signpost.attention = location.orders.any(func(def: OrderDef) -> bool: return orders.can_order(def))


## The one game tick. Every rule moves here, in a fixed order, so runs repeat exactly.
## A tick of 0 s comes from hit-stop (time scale 0): no game time passes, so no rule runs.
## Systems have tick(delta) instead of _physics_process, so none can miss this guard.
## A player's action from the UI (a panel button), run at the start of the next tick so every
## rule runs inside the tick, in order.
func queue(action: Callable) -> void:
	_queued.append(action)


func _physics_process(delta: float) -> void:
	if delta == 0.0:
		return
	for action in _queued:
		action.call()
	_queued.clear()
	glove.tick(delta)
	orders.tick(delta)
	yard.tick(delta)
	bots.tick(delta)
	scrap_field.tick(delta)
	conveyor.tick(delta)
	machine.tick(delta)
	if flow.state == Flow.State.ARRIVING:
		_arriving_left -= delta
		if _arriving_left <= 0.0:
			flow.go(Flow.State.PLAYING)
	elif flow.state == Flow.State.TANK_BROKEN:
		_broken_left -= delta
		if _broken_left <= 0.0:
			tank.repair_free()
			flow.go(Flow.State.PLAYING)
