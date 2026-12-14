extends SelfPlayScenario
## Smashing bots through real input: one rusted bot still asleep, one awake. The glove aims
## at each and swings until it breaks. Passes when the sleeping bot burst its scrap times its
## asleep bonus and the awake one its plain scrap, and both are gone.

const START := 2.0
const SWING_EVERY := 0.3

var _asleep: Bot
var _awake: Bot
var _bursts: Array[int] = []
var _next := START + 0.5
var _def: BotDef


func start() -> void:
	seconds = START + 6.0
	Events.scrap_burst.connect(func(_at: Vector3, _m: MetalDef, units: int) -> void: _bursts.append(units))


func step(_delta: float) -> void:
	var run := (world as Game).run
	if run == null or time < START:
		return
	if _def == null:
		_def = Catalog.bot(&"rusted_bot")
		_asleep = run.bots.spawn(_def, Vector3(-3, 0, 2.5))
		_awake = run.bots.spawn(_def, Vector3(3, 0, 3))
		_awake.timer = 0.01
		return
	if Input.is_action_pressed("smash"):
		Input.action_release("smash")
		return
	# The sleeping bot first, then the awake one: the live bots, in the order they spawned.
	var live := run.bots.pieces()
	var target: Bot = live[0] if not live.is_empty() else null
	if target and time >= _next:
		Controls.scripted_aim = target.position
		Input.action_press("smash")
		_next = time + SWING_EVERY


func check() -> Array[String]:
	var out: Array[String] = []
	var expected: Array[int] = [_def.scrap_units * _def.asleep_bonus, _def.scrap_units]
	if _bursts != expected:
		out.append("bursts were %s, expected %s (asleep, then awake)" % [_bursts, expected])
	if (world as Game).run.bots.pieces().size() > 0:
		out.append("%d bots left" % (world as Game).run.bots.pieces().size())
	return out


func summary() -> String:
	return "bursts %s" % [_bursts]
