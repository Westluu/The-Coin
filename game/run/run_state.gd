class_name RunState
extends RefCounted
## One location's playthrough as plain data: everything saved on the run timescale.
## Each part has one owner (architecture 6.3), which is the only code that writes it.

const CatalogScript := preload("res://autoload/catalog.gd")

enum Goal { NOT_BOUGHT, BOSS_WAITING, BEATEN }

var location: StringName
var rng_seed := 0
var wallet := WalletState.new()
var upgrade_levels: Dictionary[StringName, int] = {}
var machine := MachineState.new()
var tank := TankState.new()
var orders := OrdersState.new()
var goal := Goal.NOT_BOUGHT


class WalletState:
	var coins := 0.0
	var cash := 0.0


class MachineState:
	var hopper: Dictionary[StringName, int] = {}  ## metal id -> units
	var batch: Dictionary[StringName, int] = {}  ## what is melting now
	var melt_left := 0.0  ## seconds


class TankState:
	var hearts := 0


class OrdersState:
	var cooldowns: Dictionary[StringName, float] = {}  ## order id -> seconds until it can be bought again


func to_dict() -> Dictionary:
	return {
		"location": String(location),
		"seed": rng_seed,
		"wallet": {"coins": wallet.coins, "cash": wallet.cash},
		"upgrade_levels": _string_keys(upgrade_levels),
		"tank": {"hearts": tank.hearts},
		"machine": {
			"hopper": _string_keys(machine.hopper),
			"batch": _string_keys(machine.batch),
			"melt_left": machine.melt_left,
		},
		"orders": {"cooldowns": _string_keys(orders.cooldowns)},
		"goal": (Goal.keys()[goal] as String).to_lower(),
	}


## The save file is untrusted: numbers are clamped and unknown ids dropped, each with a warning.
static func from_dict(d: Dictionary, catalog: CatalogScript, warnings: Array[String] = []) -> RunState:
	var s := RunState.new()
	s.location = StringName(Parse.text(d, "location"))
	s.rng_seed = int(Parse.number(d, "seed", 0.0, 0.0, 2147483647.0))
	var w := Parse.dict(d, "wallet")
	s.wallet.coins = Parse.number(w, "coins", 0.0, 0.0)
	s.wallet.cash = Parse.number(w, "cash", 0.0, 0.0)
	var levels := Parse.dict(d, "upgrade_levels")
	for key: Variant in levels:
		var id := StringName(str(key))
		if not catalog.has_upgrade(id):
			Parse.warn(warnings, "dropped unknown upgrade %s" % id)
			continue
		s.upgrade_levels[id] = int(Parse.number(levels, key, 0.0, 0.0, catalog.upgrade(id).max_level))
	s.tank.hearts = int(Parse.number(Parse.dict(d, "tank"), "hearts", 0.0, 0.0, 99.0))
	var m := Parse.dict(d, "machine")
	s.machine.hopper = _metal_units(Parse.dict(m, "hopper"), catalog, warnings)
	s.machine.batch = _metal_units(Parse.dict(m, "batch"), catalog, warnings)
	s.machine.melt_left = Parse.number(m, "melt_left", 0.0, 0.0, 3600.0)
	var cooldowns := Parse.dict(Parse.dict(d, "orders"), "cooldowns")
	for key: Variant in cooldowns:
		var id := StringName(str(key))
		if not catalog.has_order(id):
			Parse.warn(warnings, "dropped unknown order %s" % id)
			continue
		s.orders.cooldowns[id] = Parse.number(cooldowns, key, 0.0, 0.0, 3600.0)
	var goal_name := Parse.text(d, "goal", "not_bought").to_upper()
	if Goal.has(goal_name):
		s.goal = Goal[goal_name]
	else:
		Parse.warn(warnings, "unknown goal %s, using not_bought" % goal_name.to_lower())
	return s


static func _metal_units(units: Dictionary, catalog: CatalogScript, warnings: Array[String]) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for key: Variant in units:
		var id := StringName(str(key))
		if not catalog.has_metal(id):
			Parse.warn(warnings, "dropped unknown metal %s" % id)
			continue
		out[id] = int(Parse.number(units, key, 0.0, 0.0, 1e9))
	return out


static func _string_keys(d: Dictionary) -> Dictionary:
	var out := {}
	for key: Variant in d:
		out[str(key)] = d[key]
	return out
