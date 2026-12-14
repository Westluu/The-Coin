class_name Orders
extends Node
## Buying junk and dropping deliveries into the yard (architecture 7.5). Owns
## RunState.orders. Contents are rolled with the run's rng, and a delivery's junk is
## in the yard from the moment it is bought, falling in, so nothing is "paid but not
## delivered". Run forwards placed and delivered to Events.

signal placed(def: OrderDef)
signal delivered(def: OrderDef, at: Vector3)

const DROP_ZONE_RADIUS := 1.7
const DROP_SPACING := 0.9  ## no two pieces of one delivery land closer than this

var drop_zone := Vector3.ZERO  ## centre of the delivery pad, set by Run from the location

var _state: RunState.OrdersState
var _wallet: Wallet
var _yard: Yard
var _bots: Bots
var _flow: Flow
var _rng: RandomNumberGenerator


func setup(state: RunState.OrdersState, wallet: Wallet, yard: Yard, flow: Flow, rng: RandomNumberGenerator, bots: Bots = null) -> void:
	_state = state
	_wallet = wallet
	_yard = yard
	_bots = bots
	_flow = flow
	_rng = rng


func cooldown(def: OrderDef) -> float:
	return _state.cooldowns.get(def.id, 0.0)


func can_order(def: OrderDef) -> bool:
	return _flow.allows(Flow.Action.ORDER) and cooldown(def) <= 0.0 and _wallet.can_afford(def.price)


## Pays, starts the recharge and drops the delivery. Refuses, changing nothing, when it can't.
func order(def: OrderDef) -> bool:
	if not can_order(def):
		return false
	_wallet.spend(def.price, &"order")
	if def.recharge > 0.0:
		_state.cooldowns[def.id] = def.recharge
	placed.emit(def)
	var spots := _drop_spots(_rng.randi_range(def.junk_count.x, def.junk_count.y) + 1)
	for i in spots.size() - 1:
		var kind := _pick(def.junk)
		_yard.spawn(kind, spots[i], _roll_quirk(kind)).drop(i * 0.08)
	# Rolled after the junk, always, so a seed gives the same delivery whatever the table holds.
	var bot_roll := _rng.randf()
	if _bots and not def.bots.is_empty() and bot_roll < def.bot_chance and spots.size() > 0:
		_bots.spawn(_pick_bot(def.bots), spots[-1])
	delivered.emit(def, drop_zone)
	return true


## Run calls this each game tick.
func tick(delta: float) -> void:
	for id: StringName in _state.cooldowns.keys():
		_state.cooldowns[id] = maxf(_state.cooldowns[id] - delta, 0.0)
		if _state.cooldowns[id] == 0.0:
			_state.cooldowns.erase(id)


func _pick_bot(table: Array[WeightedBot]) -> BotDef:
	var total := 0.0
	for line in table:
		total += line.weight
	var roll := _rng.randf() * total
	for line in table:
		roll -= line.weight
		if roll < 0.0:
			return line.bot
	return table[-1].bot


func _pick(table: Array[WeightedJunk]) -> JunkDef:
	var total := 0.0
	for line in table:
		total += line.weight
	var roll := _rng.randf() * total
	for line in table:
		roll -= line.weight
		if roll < 0.0:
			return line.junk
	return table[-1].junk


## One roll per piece against its kind's chances, in a fixed order so seeds repeat.
func _roll_quirk(kind: JunkDef) -> Junk.Quirk:
	var roll := _rng.randf()
	for pair: Array in [[kind.shiny_chance, Junk.Quirk.SHINY], [kind.exploding_chance, Junk.Quirk.EXPLODING],
			[kind.magnetic_chance, Junk.Quirk.MAGNETIC]]:
		roll -= pair[0]
		if roll < 0.0:
			return pair[1]
	return Junk.Quirk.NONE


## `count` points on the pad, spread so pieces don't land inside each other.
func _drop_spots(count: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var tries := 0
	while out.size() < count and tries < 200:
		tries += 1
		var p := drop_zone + Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * DROP_ZONE_RADIUS
		var clear := true
		for q in out:
			if p.distance_to(q) < DROP_SPACING:
				clear = false
				break
		if clear:
			out.append(p)
	return out
