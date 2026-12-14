extends SelfPlayScenario
## One bot wakes, goes to the tank and attacks it (`--bot=<id>`, the rusted bot by default).
## Passes when every attack takes
## exactly its damage, comes at least 0.5 s after its warning, and the first lands within
## wake time + travel + wind-up + 1 s.

const START := 2.0
const SPAWN_AT := Vector3(-3.5, 0, 3.5)

var _bot: Bot
var _spawned_at := -1.0
var _warnings: Array[float] = []
var _hits: Array[float] = []
var _lost: Array[int] = []
var _first_by := 0.0
var _hearts_before := 0


func start() -> void:
	seconds = START + 26.0
	shot_times = [START + 14.0, START + 15.2, START + 15.9]  # rolling, winding up, just after the hit
	Events.bot_warning.connect(func(_k: StringName, _at: Vector3) -> void: _warnings.append(time))
	Events.tank_hit.connect(func(hearts: int, _most: int) -> void:
		_hits.append(time)
		_lost.append(_hearts_before - hearts)
		_hearts_before = hearts)


func step(_delta: float) -> void:
	var run := (world as Game).run
	if run == null or time < START or _spawned_at >= 0.0:
		return  # one bot only: a strong one can break the tank, and game over clears it
	var def := _def()
	_bot = run.bots.spawn(def, SPAWN_AT)
	_spawned_at = time
	_hearts_before = run.tank.hearts()
	var travel := (Vector2(SPAWN_AT.x, SPAWN_AT.z) - Vector2(run.tank.global_position.x, run.tank.global_position.z)).length() - run.tank.radius - def.attack.reach * 0.8
	_first_by = _bot.timer + Bot.WAKE_TIME + travel / def.move.average_speed() + def.attack.windup + 1.0


func check() -> Array[String]:
	var out: Array[String] = []
	var def := _def()
	if _hits.is_empty():
		out.append("the bot never hit the tank")
		return out
	if _hits[0] - _spawned_at > _first_by:
		out.append("first hit %.2f s after spawning, allowed %.2f s" % [_hits[0] - _spawned_at, _first_by])
	for k in _hits.size():
		if _lost[k] != def.attack.damage:
			out.append("hit %d took %d half hearts, expected %d" % [k, _lost[k], def.attack.damage])
		if k >= _warnings.size() or _hits[k] - _warnings[k] < AttackPart.MIN_WINDUP - 0.001:
			out.append("hit %d came without a %.1f s warning" % [k, AttackPart.MIN_WINDUP])
	return out


func _def() -> BotDef:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bot="):
			return Catalog.bot(StringName(a.trim_prefix("--bot=")))
	return Catalog.bot(&"rusted_bot")


func summary() -> String:
	return "%d hits, first %.2f s after spawning (allowed %.2f); warnings %d" % [_hits.size(), (_hits[0] - _spawned_at) if not _hits.is_empty() else -1.0, _first_by, _warnings.size()]
