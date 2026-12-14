class_name Hop
extends MovePart
## Hops toward its goal: a jump of `hop_length` every `hop_time` seconds, with a rest
## between. Where it is in the hop is kept on the bot (part_state), not here.

@export var hop_length := 0.9
@export var hop_time := 0.35   ## seconds in the air
@export var rest := 0.3        ## seconds on the ground between hops


func step(bot: Bot, goal: Vector3, delta: float) -> void:
	var t: float = bot.part_state.get(&"hop_t", 0.0) + delta
	var cycle := hop_time + rest
	t = fmod(t, cycle)
	bot.part_state[&"hop_t"] = t
	bot.part_state[&"hop_up"] = sin(PI * t / hop_time) if t < hop_time else 0.0
	if t < hop_time:
		var to := Vector3(goal.x - bot.position.x, 0, goal.z - bot.position.z)
		var d := to.length()
		if d > 0.001:
			bot.position += to / d * minf(hop_length / hop_time * delta, d)


## Average speed, for timing checks: one hop's length per cycle.
func average_speed() -> float:
	return hop_length / (hop_time + rest)
