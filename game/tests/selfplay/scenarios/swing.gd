extends SelfPlayScenario
## The glove swings through real input: five presses of `smash`, more than a swing apart,
## each at its own aim point. A press during a swing adds nothing. Passes with exactly
## five calls to Smash.resolve, each at its aim point.

const AIMS: Array[Vector3] = [
	Vector3(-3, 0, 1), Vector3(2, 0, -2), Vector3(4, 0, 3), Vector3(-2, 0, 4), Vector3(0, 0, 2),  # open floor, clear of clickables
]
const FIRST_PRESS := 2.0   ## After the arrival
const APART := 0.5         ## A swing takes 0.23 s
const EXTRA_PRESS_AFTER := 0.1  ## Second press after the impact, before a new swing may start: ignored

var _presses: Array[float] = []
var _resolved: Array[Vector3] = []
var _aim_index := -1


func start() -> void:
	seconds = FIRST_PRESS + APART * AIMS.size() + 0.5
	shot_times = [FIRST_PRESS - 0.1, FIRST_PRESS + 0.07, FIRST_PRESS + 0.14]
	for i in AIMS.size():
		_presses.append(FIRST_PRESS + i * APART)
		_presses.append(FIRST_PRESS + i * APART + EXTRA_PRESS_AFTER)
	Events.smashed.connect(func(at: Vector3, _hit: int, _combo: int) -> void: _resolved.append(at))


func step(_delta: float) -> void:
	var i := int((time - FIRST_PRESS + APART * 0.5) / APART)
	if i >= 0 and i < AIMS.size() and i != _aim_index:
		_aim_index = i
		Controls.scripted_aim = AIMS[i]
	if Input.is_action_pressed("smash"):
		Input.action_release("smash")
	elif not _presses.is_empty() and time >= _presses[0]:
		_presses.pop_front()
		Input.action_press("smash")


func check() -> Array[String]:
	var out: Array[String] = []
	if _resolved.size() != AIMS.size():
		out.append("expected %d calls to resolve, got %d" % [AIMS.size(), _resolved.size()])
	for i in mini(_resolved.size(), AIMS.size()):
		if _resolved[i].distance_to(AIMS[i]) > 0.1:
			out.append("swing %d landed at %s, aimed at %s" % [i + 1, _resolved[i], AIMS[i]])
	return out


func summary() -> String:
	return "%d swings resolved of %d presses" % [_resolved.size(), AIMS.size() * 2]
