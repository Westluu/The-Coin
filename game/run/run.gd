class_name Run
extends Node3D
## One location's playthrough: the root script of each location scene. Owns RunState,
## Stats and the seeded rng, and hands each system its part in setup().
## The only node that turns flow changes into calls on systems.

const ARRIVING_SECONDS := 1.5  ## Bubbles settles in; skippable once there is a skip button

var location: LocationDef
var state: RunState
var profile: ProfileState
var flow: Flow
var stats := Stats.new()
var rng := RandomNumberGenerator.new()
var wallet := Wallet.new()
var smash := Smash.new()

@onready var glove: Glove = %Glove

var _arriving_left := 0.0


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
	smash.name = "Smash"
	add_child(smash)
	rebuild_stats()
	smash.setup(stats)
	smash.smashed.connect(Events.smashed.emit)
	glove.setup(stats)
	glove.swung.connect(smash.resolve)
	flow.state_changed.connect(_on_flow_changed)


## A fresh run at `location`: its starting cash, no coins, the goal not bought.
static func new_state(location_: LocationDef, rng_seed: int) -> RunState:
	var s := RunState.new()
	s.location = location_.id
	s.rng_seed = rng_seed
	s.wallet.cash = location_.starting_cash
	return s


func rebuild_stats() -> void:
	var upgrades: Array[UpgradeDef] = []
	for id in state.upgrade_levels:
		upgrades.append(Catalog.upgrade(id))
	stats.rebuild(Catalog.stat_bases(), state.upgrade_levels, upgrades, [])


func _on_flow_changed(_from: Flow.State, to: Flow.State) -> void:
	if to == Flow.State.ARRIVING:
		_arriving_left = ARRIVING_SECONDS


func _physics_process(delta: float) -> void:
	if flow.state == Flow.State.ARRIVING:
		_arriving_left -= delta
		if _arriving_left <= 0.0:
			flow.go(Flow.State.PLAYING)
