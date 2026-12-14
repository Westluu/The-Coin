extends SelfPlayScenario
## Ordering through the UI with real mouse clicks: click the gate signpost, then the rusted
## heap's button. Passes when the junk lands within 2 s with a count in the order's range,
## a second click before the recharge is refused, and no click swung the mallet.

const START := 2.0
const LAND_WITHIN := 2.0

var _clicks: Array = []   # [time, screen position]; each is a press then a release
var _held := false
var _opened := false
var _press_at := Vector2.ZERO
var _moved_frame := -1
var _press_frame := 0
var _ordered_at := -1.0
var _landed_at := -1.0
var _count_after_first := -1
var _cash_after_first := -1.0
var _count_after_second := -1
var _swings := 0
var _swing_notes: Array[String] = []  # where a stray swing landed, and the pointer then
var _heap: OrderDef


func start() -> void:
	seconds = START + 4.0
	shot_times = [START + 0.4, START + 1.6]
	_heap = Catalog.order(&"rusted_heap")
	Events.smashed.connect(func(at: Vector3, _n: int, _c: int) -> void:
		_swings += 1
		_swing_notes.append("t=%.2f landed %s, pointer %s, aimed at %s, window %s" % [
			time, at, Controls.pointer, _press_at, world.get_viewport().get_visible_rect().size]))
	Events.order_placed.connect(func(_o: OrderDef) -> void: _ordered_at = time)


func step(_delta: float) -> void:
	var run := (world as Game).run
	if run == null or time < START:
		return
	if not _opened:
		_opened = true
		_clicks = [[START, _screen(run.gate_signpost.board_centre())], [START + 0.3, &"heap"]]
	# A hand moves, then presses, then lets go, each on its own drawn frame: the UI works
	# per frame, and at --speed several ticks share one frame.
	var frame := Engine.get_process_frames()
	if _held:
		if frame >= _press_frame + 2:
			_mouse_button(false, _press_at)
			_held = false
		return
	if _moved_frame >= 0:
		if frame > _moved_frame:
			_mouse_button(true, _press_at)
			_held = true
			_press_frame = frame
			_moved_frame = -1
		return
	if not _clicks.is_empty() and time >= _clicks[0][0]:
		var target: Variant = _clicks.pop_front()[1]
		_press_at = target if target is Vector2 else _button_centre(run)
		_mouse_move(_press_at)
		_moved_frame = frame
	if _ordered_at >= 0.0 and _landed_at < 0.0 and run.yard.count() > 0:
		if run.yard.pieces().all(func(j: Junk) -> bool: return j.has_landed()):
			_landed_at = time
			_count_after_first = run.yard.count()
			_cash_after_first = run.state.wallet.cash
			_clicks = [[time + 0.5, &"heap"]]
	elif _count_after_first >= 0 and _count_after_second < 0 and _clicks.is_empty() and not _held and _moved_frame < 0:
		_count_after_second = run.yard.count()


func check() -> Array[String]:
	var out: Array[String] = []
	var run := (world as Game).run
	if _ordered_at < 0.0:
		out.append("the rusted heap was never ordered through the panel (panel open: %s; hovered then: %s; pointer %s; clicked at %s; window %s)" % [
			run.signpost_panel.visible, world.get_viewport().gui_get_hovered_control(), Controls.pointer, _press_at,
			world.get_viewport().get_visible_rect().size])
	elif _landed_at < 0.0 or _landed_at - _ordered_at > LAND_WITHIN:
		out.append("junk landed %.2f s after the order, expected within %.1f" % [_landed_at - _ordered_at, LAND_WITHIN])
	if _count_after_first < _heap.junk_count.x or _count_after_first > _heap.junk_count.y:
		out.append("%d pieces landed, expected %d to %d" % [_count_after_first, _heap.junk_count.x, _heap.junk_count.y])
	if _count_after_second != _count_after_first or run.state.wallet.cash != _cash_after_first:
		out.append("the second click during the recharge was not refused (%d -> %d pieces)" % [_count_after_first, _count_after_second])
	if _swings > 0:
		out.append("clicks on the signpost or panel swung the mallet %d times: %s" % [_swings, "; ".join(_swing_notes)])
	return out


func summary() -> String:
	return "ordered at %.2f s, landed %.2f s later, %d pieces; second click left %d" % [
		_ordered_at, _landed_at - _ordered_at, _count_after_first, _count_after_second]


func _screen(at: Vector3) -> Vector2:
	return world.get_viewport().get_camera_3d().unproject_position(at)


func _button_centre(run: Run) -> Vector2:
	var button := run.signpost_panel.button_for(&"rusted_heap")
	return button.get_global_rect().get_center() if button else Vector2(-100, -100)


func _mouse_move(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.device = Controls.SELFPLAY_DEVICE
	e.position = at
	e.global_position = at
	Input.parse_input_event(e)


func _mouse_button(down: bool, at: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.device = Controls.SELFPLAY_DEVICE
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	e.global_position = at
	Input.parse_input_event(e)
