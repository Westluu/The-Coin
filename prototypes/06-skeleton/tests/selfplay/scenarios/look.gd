extends SelfPlayScenario
## Milestone 0: the workshop loads and looks right. The glove tours the yard
## and swings a few times; the bowl takes two hits.

var _slams := 0
var _hits_seen := 0
var _bowl: Node3D


func start() -> void:
	seconds = 8.0
	shot_times = [1.5, 4.2, 7.0]
	_bowl = world.get_node("Bowl")
	Events.slammed.connect(func(_at: Vector3, _r: float) -> void: _slams += 1)
	Events.bowl_hit.connect(func(_h: int, _m: int) -> void: _hits_seen += 1)


func step(_delta: float) -> void:
	# Circle the bowl, swinging now and then.
	var angle := time * 0.9
	Controls.scripted_aim = Vector3(cos(angle) * 4.0, 0, sin(angle) * 2.6 + 0.4)
	if fmod(time, 1.2) < 0.02:
		world.get_node("Glove").swing()
	if _hits_seen == 0 and time > 3.0:
		_bowl.hit(1)
	if _hits_seen == 1 and time > 3.8:
		_bowl.hit(2)


func check() -> Array[String]:
	var out: Array[String] = []
	if _slams < 4:
		out.append("expected at least 4 slams, got %d" % _slams)
	if _bowl.health != _bowl.config.max_health - 3:
		out.append("bowl health %d, expected %d" % [_bowl.health, _bowl.config.max_health - 3])
	if not is_equal_approx(Economy.coins, world.starting_coins):
		out.append("coins changed without a reason: %s" % Economy.coins)
	return out


func summary() -> String:
	return "%d slams, bowl %d/%d, %s coins" % [_slams, _bowl.health, _bowl.config.max_health, Economy.format(Economy.coins)]
