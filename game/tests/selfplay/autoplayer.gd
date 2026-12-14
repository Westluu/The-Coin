class_name AutoPlayer
extends RefCounted
## Plays like a simple person, through real input only (architecture 8.8). Each tick it does
## the first thing on this list it can:
##   1. smash: an awake bot first, then a sleeping one, then the nearest landed junk;
##   2. cash out as soon as the coins would pay for the next used-junk order;
##   3. sweep loose scrap into the conveyor's mouth;
##   4. tap the machine when a part batch waits and nothing else is left to feed it;
##   5. cash out at the fence when there is nothing to smash or sweep;
##   6. order: used junk when it can afford it, else the free rusted heap.
## Aiming goes through Controls.scripted_aim; clicks on the signpost, its panel and the fence
## are mouse events carrying the self-play device, the same path a person's click takes.

const SWING_EVERY := 0.25
const SWEEP_SPEED := 5.0       ## metres per second, a brisk hand
const LIFT_TIME := 0.12        ## the broom lifted between strokes
const STRAY_UNITS := 3         ## leave this little scrap behind rather than chase it

var run: Run
var actions: Array[String] = []   # what it did, for the report
## A busy player leaves sleeping bots alone and only defends once they wake (`--busy`), so
## the defence itself gets tested; a careful one smashes them asleep for the bonus.
var smash_sleeping := true

var _time := 0.0
var _next_swing := 0.0
var _stroke_from := Vector3.ZERO
var _stroke_to := Vector3.ZERO
var _stroke_t := -1.0          # seconds into the stroke; < 0 = no stroke
var _stroke_len := 0.0
var _lift_left := 0.0
var _clicks: Array = []        # queued [screen position or StringName button id]
var _click_phase := 0          # 0 idle, 1 moved, 2 pressed
var _click_frame := 0
var _click_at := Vector2.ZERO
var _busy_until := 0.0         # waiting for a click's effect (an order, the fence)


func _init(run_: Run) -> void:
	run = run_


func tick(delta: float) -> void:
	_time += delta
	if _run_clicks():
		return
	if _time < _busy_until:
		return
	if _smash():
		return
	if _stroke_t < 0.0 and _cash_out_for_order():
		return
	if _sweep(delta):
		return
	Input.action_release("sweep")
	_stroke_t = -1.0
	if _tap_machine():
		return
	if _cash_out():
		return
	_order()


# 1. Smash -------------------------------------------------------------------------------

func _smash() -> bool:
	var target := _smash_target()
	if target == Vector3.INF:
		Input.action_release("smash")
		return false
	Input.action_release("sweep")
	Controls.scripted_aim = target
	if Input.is_action_pressed("smash"):
		Input.action_release("smash")
	elif _time >= _next_swing:
		Input.action_press("smash")
		_next_swing = _time + SWING_EVERY
	return true


## An awake bot first (it is going for the tank), then a sleeping one (it pays most), then
## the nearest junk. INF when there is nothing to smash.
func _smash_target() -> Vector3:
	var awake: Bot = null
	var asleep: Bot = null
	for bot in run.bots.pieces():
		if not bot.is_asleep() and awake == null:
			awake = bot
		elif bot.is_asleep() and asleep == null:
			asleep = bot
	if awake:
		return awake.position
	if asleep and smash_sleeping:
		return asleep.position
	var junk := _nearest_junk()
	return junk.position if junk else Vector3.INF


func _nearest_junk() -> Junk:
	var best: Junk = null
	var best_d := INF
	var from := Controls.scripted_aim if Controls.scripted_aim != Vector3.INF else Vector3.ZERO
	for j in run.yard.pieces():
		if not j.has_landed():
			continue
		var d := j.position.distance_squared_to(from)
		if d < best_d:
			best_d = d
			best = j
	return best


# 2. Sweep -------------------------------------------------------------------------------

## Strokes from behind a piece of scrap, through it, into the mouth; lifts between strokes.
func _sweep(delta: float) -> bool:
	var field := run.scrap_field
	var mouth := run.conveyor.mouth
	var into := Vector3(mouth.get_center().x, 0, mouth.get_center().y)
	if _stroke_t < 0.0:
		if _lift_left > 0.0:
			_lift_left -= delta
			Input.action_release("sweep")
			return true
		var piece := _scrap_to_sweep(mouth)
		if piece == Vector3.INF:
			return false
		var dir := Vector3(into.x - piece.x, 0, into.z - piece.z).normalized()
		_stroke_from = piece - dir * 1.0
		_stroke_to = into + dir * 0.2
		_stroke_len = _stroke_from.distance_to(_stroke_to) / SWEEP_SPEED
		_stroke_t = 0.0
		Input.action_release("sweep")
		Controls.scripted_aim = _stroke_from
		return true
	_stroke_t += delta
	var k := smoothstep(0.0, 1.0, minf(_stroke_t / _stroke_len, 1.0))
	Controls.scripted_aim = _stroke_from.lerp(_stroke_to, k)
	Input.action_press("sweep")
	if _stroke_t >= _stroke_len:
		_stroke_t = -1.0
		_lift_left = LIFT_TIME
		Input.action_release("sweep")
	return true


## The settled piece outside the mouth that is closest to it, or INF when only strays remain.
func _scrap_to_sweep(mouth: Rect2) -> Vector3:
	var field := run.scrap_field
	var outside := 0
	var best := Vector3.INF
	var best_d := INF
	var c := Vector3(mouth.get_center().x, 0, mouth.get_center().y)
	for i in field.piece_count():
		var p := field.position_of(i)
		if p.y > 0.05 or mouth.has_point(Vector2(p.x, p.z)):
			continue
		outside += field.units_at(i)
		var d := p.distance_squared_to(c)
		if d < best_d:
			best_d = d
			best = p
	return best if outside > STRAY_UNITS else Vector3.INF


# 3, 4. The machine and the fence ----------------------------------------------------------

func _tap_machine() -> bool:
	var m := run.machine
	if m.is_melting() or m.hopper_units() == 0 or run.conveyor.lot_count() > 0:
		return false
	_click_world(m.global_position + Vector3(0, MintMachine.CLICK_HEIGHT, 0))
	actions.append("tap machine")
	_busy_until = _time + 0.3
	return true


## Cash out early when it buys the next order: short of cash, but the coins would make it up.
func _cash_out_for_order() -> bool:
	var price := Catalog.order(&"used_junk").price.amount
	var cash := run.wallet.amount(Price.Currency.CASH)
	var coins := run.wallet.amount(Price.Currency.COINS)
	if cash >= price or cash + coins * run.stats.value(Stat.Id.FENCE_RATE) < price:
		return false
	return _cash_out()


func _cash_out() -> bool:
	var coins := run.wallet.amount(Price.Currency.COINS)
	if coins <= 0.0:
		return false
	_click_world(run.fence.global_position + Vector3(0, Fence.CLICK_HEIGHT, 0))
	actions.append("fence %s coins" % coins)
	_busy_until = _time + 0.3
	return true


# 5. Order -------------------------------------------------------------------------------

func _order() -> void:
	if run.yard.count() > 0 or (smash_sleeping and run.bots.pieces().size() > 0):
		return
	var used := Catalog.order(&"used_junk")
	var heap := Catalog.order(&"rusted_heap")
	var pick: OrderDef = used if run.orders.can_order(used) else (heap if run.orders.can_order(heap) else null)
	if pick == null:
		return
	if not run.signpost_panel.visible:
		_click_world(run.gate_signpost.board_centre())
	_clicks.append(pick.id)
	_busy_until = _time + 1.0


# Clicks ---------------------------------------------------------------------------------

func _click_world(at: Vector3) -> void:
	_clicks.append(run.get_viewport().get_camera_3d().unproject_position(at))


## Runs queued clicks one at a time: move, then press, then release, each on its own drawn
## frame. Returns true while a click is under way.
func _run_clicks() -> bool:
	if _clicks.is_empty() and _click_phase == 0:
		return false
	Input.action_release("sweep")
	var frame := Engine.get_process_frames()
	match _click_phase:
		0:
			var target: Variant = _clicks.pop_front()
			if target is StringName:
				var button := run.signpost_panel.button_for(target)
				if button == null or not run.signpost_panel.visible:
					return true  # the panel isn't open yet: drop this click
				actions.append("order %s" % target)
				_click_at = button.get_global_rect().get_center()
			else:
				_click_at = target
			Controls.scripted_aim = Vector3.INF  # a click goes where the mouse is
			_mouse_move(_click_at)
			_click_phase = 1
			_click_frame = frame
		1:
			if frame > _click_frame:
				_mouse_button(true)
				_click_phase = 2
				_click_frame = frame
		2:
			if frame >= _click_frame + 2:
				_mouse_button(false)
				_click_phase = 0
	return true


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
	e.position = _click_at
	e.global_position = _click_at
	Input.parse_input_event(e)
