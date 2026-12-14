extends UnitTest
## Flow accepts exactly the moves in the diagram (architecture section 4).

const DIAGRAM := [
	["TITLE", "ARRIVING"], ["ARRIVING", "PLAYING"],
	["PLAYING", "TANK_BROKEN"], ["TANK_BROKEN", "PLAYING"],
	["PLAYING", "BOSS_INTRO"], ["BOSS_INTRO", "BOSS_FIGHT"],
	["BOSS_FIGHT", "PLAYING"], ["BOSS_FIGHT", "BOSS_WON"],
	["BOSS_WON", "MOVING"], ["MOVING", "ARRIVING"],
]

var flow: Flow


func before_each() -> void:
	if flow:
		flow.free()
	flow = Flow.new()


func after_all() -> void:
	flow.free()


func _in_diagram(from: Flow.State, to: Flow.State) -> bool:
	return [Flow.State.keys()[from], Flow.State.keys()[to]] in DIAGRAM


func test_every_move_in_the_diagram_is_accepted() -> void:
	for pair: Array in DIAGRAM:
		expect(Flow.can_go(Flow.State[pair[0]], Flow.State[pair[1]]), "%s -> %s refused" % pair)


func test_every_other_move_is_refused() -> void:
	for from: Flow.State in Flow.State.values():
		for to: Flow.State in Flow.State.values():
			if not _in_diagram(from, to):
				expect(not Flow.can_go(from, to), "%s -> %s accepted" % [Flow.State.keys()[from], Flow.State.keys()[to]])


func test_go_walks_a_whole_location() -> void:
	var heard: Array = []
	flow.state_changed.connect(func(from: Flow.State, to: Flow.State) -> void: heard.append([from, to]))
	for to: Flow.State in [Flow.State.ARRIVING, Flow.State.PLAYING, Flow.State.BOSS_INTRO, Flow.State.BOSS_FIGHT,
			Flow.State.BOSS_WON, Flow.State.MOVING, Flow.State.ARRIVING]:
		expect(flow.go(to), "go(%s) refused" % Flow.State.keys()[to])
	expect(heard.size() == 7, "7 state_changed signals: %d" % heard.size())
	expect(flow.state == Flow.State.ARRIVING, "ends in ARRIVING")


func test_order_allowed_only_in_playing() -> void:
	for s: Flow.State in Flow.State.values():
		flow.state = s
		expect(flow.allows(Flow.Action.ORDER) == (s == Flow.State.PLAYING),
			"allows(ORDER) in %s" % Flow.State.keys()[s])


func test_every_state_has_a_row() -> void:
	for s: Flow.State in Flow.State.values():
		expect(Flow.MOVES.has(s), "MOVES has %s" % Flow.State.keys()[s])
		expect(Flow.ALLOWS.has(s), "ALLOWS has %s" % Flow.State.keys()[s])


func test_go_refuses_a_move_not_in_the_diagram() -> void:
	allowed_errors = 1  # go() reports the bad move with push_error
	expect(not flow.go(Flow.State.BOSS_FIGHT), "TITLE -> BOSS_FIGHT refused")
	expect(flow.state == Flow.State.TITLE, "state unchanged")
