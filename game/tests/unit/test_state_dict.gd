extends UnitTest
## RunState and ProfileState survive a trip through JSON, and bad save data is cleaned at the boundary.

const CatalogScript := preload("res://autoload/catalog.gd")

var catalog: CatalogScript


func before_each() -> void:
	if catalog == null:
		catalog = CatalogScript.new()
		catalog.load_data("res://tests/unit/fixtures/state")


func _through_json(d: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(d))


func _sample_run() -> RunState:
	var s := RunState.new()
	s.location = &"basement"
	s.rng_seed = 99128
	s.wallet.coins = 340.0
	s.wallet.cash = 1205.5
	s.upgrade_levels[&"melt_speed"] = 3
	s.tank.hearts = 5
	s.machine.hopper[&"tin"] = 40
	s.machine.batch[&"tin"] = 10
	s.machine.melt_left = 1.25
	s.orders.cooldowns[&"rusted_heap"] = 12.5
	s.goal = RunState.Goal.BOSS_WAITING
	return s


func after_all() -> void:
	catalog.free()

func test_run_round_trip() -> void:
	var before := _sample_run().to_dict()
	var warnings: Array[String] = []
	var after := RunState.from_dict(_through_json(before), catalog, warnings).to_dict()
	expect(after == before, "round trip changed the run:\n  %s\n  %s" % [before, after])
	expect(warnings.is_empty(), "no warnings: %s" % [warnings])


func test_profile_round_trip() -> void:
	var p := ProfileState.new()
	p.tanks_reached = 2
	p.decorations = [&"compactor_trophy", &"castle"]
	p.music_volume = 0.5
	p.lifetime[&"coins_minted"] = 48210.0
	var before := p.to_dict()
	var after := ProfileState.from_dict(_through_json(before)).to_dict()
	expect(after == before, "round trip changed the profile:\n  %s\n  %s" % [before, after])


func test_unknown_ids_dropped_with_warning() -> void:
	var d := _sample_run().to_dict()
	d["upgrade_levels"]["removed_in_update"] = 4
	d["machine"]["hopper"]["unobtainium"] = 3
	var warnings: Array[String] = []
	var s := RunState.from_dict(_through_json(d), catalog, warnings)
	expect(not s.upgrade_levels.has(&"removed_in_update"), "unknown upgrade dropped")
	expect(s.upgrade_levels.get(&"melt_speed") == 3, "known upgrade kept")
	expect(not s.machine.hopper.has(&"unobtainium"), "unknown metal dropped")
	expect(" ".join(warnings).contains("removed_in_update"), "warning names the upgrade: %s" % [warnings])
	expect(" ".join(warnings).contains("unobtainium"), "warning names the metal: %s" % [warnings])


func test_bad_numbers_are_clamped() -> void:
	var d := {
		"wallet": {"coins": -50.0, "cash": "lots"},
		"upgrade_levels": {"melt_speed": 99},
		"orders": {"cooldowns": {"rusted_heap": 99999.0, "gone": 3.0}},
		"goal": "exploded",
	}
	var warnings: Array[String] = []
	var s := RunState.from_dict(d, catalog, warnings)
	expect(s.wallet.coins == 0.0, "negative coins clamped to 0: %s" % s.wallet.coins)
	expect(s.wallet.cash == 0.0, "a string for cash becomes 0: %s" % s.wallet.cash)
	expect(s.upgrade_levels[&"melt_speed"] == 5, "level clamped to max_level 5: %s" % s.upgrade_levels[&"melt_speed"])
	expect(s.orders.cooldowns[&"rusted_heap"] == 3600.0, "cooldown clamped to an hour: %s" % s.orders.cooldowns)
	expect(not s.orders.cooldowns.has(&"gone"), "unknown order dropped")
	expect(s.goal == RunState.Goal.NOT_BOUGHT, "unknown goal falls back")


func test_empty_dict_gives_fresh_state() -> void:
	var s := RunState.from_dict({}, catalog)
	expect(s.wallet.coins == 0.0 and s.upgrade_levels.is_empty() and s.goal == RunState.Goal.NOT_BOUGHT, "fresh run")
