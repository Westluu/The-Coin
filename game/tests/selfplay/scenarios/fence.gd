extends SelfPlayScenario
## Coins to cash through real input: with 100 coins, the player clicks the fence (a mouse
## event over it, the same path as a click). Passes when coins are 0 and cash rose by exactly
## 100 × FENCE_RATE, credited with source &"fence".

const START := 2.0

var _cash_before := 0.0
var _clicked := false
var _held := false
var _press_frame := 0
var _moved_frame := -1
var _at := Vector2.ZERO


func start() -> void:
	seconds = START + 1.5
	shot_times = [START + 1.0]


func step(_delta: float) -> void:
	var run := (world as Game).run
	if run == null or time < START:
		return
	var frame := Engine.get_process_frames()
	if not _clicked and _moved_frame < 0:
		Debug.add_money(Price.Currency.COINS, 100.0)
		_cash_before = run.wallet.amount(Price.Currency.CASH)
		var fence := run.fence
		_at = world.get_viewport().get_camera_3d().unproject_position(fence.global_position + Vector3(0, Fence.CLICK_HEIGHT, 0))
		_mouse_move(_at)
		_moved_frame = frame
	elif not _clicked and frame > _moved_frame:
		_mouse_button(true)
		_held = true
		_press_frame = frame
		_clicked = true
	elif _held and frame >= _press_frame + 2:
		_mouse_button(false)
		_held = false


func check() -> Array[String]:
	var out: Array[String] = []
	var run := (world as Game).run
	var rate := run.stats.value(Stat.Id.FENCE_RATE)
	var gained := run.wallet.amount(Price.Currency.CASH) - _cash_before
	if run.wallet.amount(Price.Currency.COINS) != 0.0:
		out.append("coins left: %s" % run.wallet.amount(Price.Currency.COINS))
	if not is_equal_approx(gained, 100.0 * rate):
		out.append("cash rose by %s, expected %s" % [gained, 100.0 * rate])
	if not is_equal_approx(SelfPlay.income.get(&"fence", 0.0), 100.0 * rate):
		out.append("income from fence: %s" % SelfPlay.income.get(&"fence", 0.0))
	return out


func summary() -> String:
	var run := (world as Game).run
	return "coins %s, cash +%s; income %s" % [run.wallet.amount(Price.Currency.COINS),
		run.wallet.amount(Price.Currency.CASH) - _cash_before, SelfPlay.income]


func _mouse_move(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.device = Controls.SELFPLAY_DEVICE
	e.position = at
	e.global_position = at
	Input.parse_input_event(e)


func _mouse_button(down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.device = Controls.SELFPLAY_DEVICE
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = _at
	e.global_position = _at
	Input.parse_input_event(e)
