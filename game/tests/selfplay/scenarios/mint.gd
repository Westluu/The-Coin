extends SelfPlayScenario
## Scrap to coins end to end: 60 tin units go in the conveyor's mouth; the belt carries them
## to the machine, which melts them a batch at a time and stamps coins. Passes when the
## first batch's coins arrive, exactly, within the belt time + MELT_TIME + 1 s, and all 60
## units' coins within the belt time + one melt per batch + 2 s, with nothing left over.

const START := 2.0
const UNITS := 60

var _placed_at := -1.0
var _first_at := -1.0
var _all_at := -1.0
var _first_coins := 0.0
var _expected_first := 0.0
var _expected_all := 0.0
var _first_by := 0.0
var _all_by := 0.0
var _batches := 0


func start() -> void:
	seconds = START + 30.0
	shot_times = [START + 4.0, START + 9.65, START + 9.9]  # melting, coins leaving the chute, coins landing
	Events.coins_stamped.connect(func(_b: Dictionary[StringName, int], coins: float, _at: Vector3) -> void:
		_batches += 1
		if _first_at < 0.0:
			_first_at = time
			_first_coins = coins)


func step(_delta: float) -> void:
	var run := (world as Game).run
	if run == null or time < START:
		return
	if _placed_at < 0.0:
		_placed_at = time
		var tin := Catalog.metal(&"tin")
		var c := run.conveyor.mouth.get_center()
		for i in 6:
			run.scrap_field.place(Vector3(c.x - 0.75 + i * 0.3, 0, c.y), tin, UNITS / 6)
		var batch := run.stats.value(Stat.Id.BATCH_SIZE)
		var melt := run.stats.value(Stat.Id.MELT_TIME)
		var belt := run.conveyor._length / Conveyor.SPEED
		_expected_first = minf(batch, UNITS) * tin.coin_value * run.stats.value(Stat.Id.COIN_YIELD)
		_expected_all = UNITS * tin.coin_value * run.stats.value(Stat.Id.COIN_YIELD)
		_first_by = belt + melt + 1.0
		_all_by = belt + ceilf(UNITS / batch) * melt + 2.0
	if _all_at < 0.0 and run.state.wallet.coins >= _expected_all:
		_all_at = time


func check() -> Array[String]:
	var out: Array[String] = []
	var run := (world as Game).run
	if _first_at < 0.0 or _first_at - _placed_at > _first_by:
		out.append("first batch stamped %.2f s after placing, allowed %.2f s" % [_first_at - _placed_at, _first_by])
	elif not is_equal_approx(_first_coins, _expected_first):
		out.append("first batch paid %s, expected %s" % [_first_coins, _expected_first])
	if _all_at < 0.0 or _all_at - _placed_at > _all_by:
		out.append("all coins by %.2f s after placing, allowed %.2f s" % [_all_at - _placed_at, _all_by])
	if not is_equal_approx(run.state.wallet.coins, _expected_all):
		out.append("wallet has %s coins, expected exactly %s" % [run.state.wallet.coins, _expected_all])
	if run.coin_pile.pickups.most_in_use == 0:
		out.append("no coin pickups flew")
	if run.coin_pile.pickups.in_use() != 0:
		out.append("%d pickups never came back to the pool" % run.coin_pile.pickups.in_use())
	if run.coin_pile.shown() != CoinPile.coins_shown(run.state.wallet.coins):
		out.append("the pile shows %d coins, the wallet's %s coins call for %d" % [run.coin_pile.shown(), run.state.wallet.coins, CoinPile.coins_shown(run.state.wallet.coins)])
	if run.machine.hopper_units() > 0 or run.machine.is_melting() or run.conveyor.lot_count() > 0:
		out.append("scrap left: hopper %d, melting %s, belt %d lots" % [run.machine.hopper_units(), run.machine.is_melting(), run.conveyor.lot_count()])
	return out


func summary() -> String:
	var run := (world as Game).run
	var first := "+%.2f s" % (_first_at - _placed_at) if _first_at >= 0.0 else "never"
	var all := "+%.2f s" % (_all_at - _placed_at) if _all_at >= 0.0 else "never"
	return "first batch %s coins at %s (allowed %.2f); %d batches; all %s coins at %s (allowed %.2f); most pickups %d/%d" % [
		_first_coins, first, _first_by, _batches, run.state.wallet.coins, all, _all_by,
		run.coin_pile.pickups.most_in_use, CoinPile.POOL_SIZE]
