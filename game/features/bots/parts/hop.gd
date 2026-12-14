class_name Hop
extends MovePart
## Hops toward its goal: a jump of `hop_length` every `hop_time` seconds, with a rest
## between. Where it is in the hop is kept on the bot (part_state), not here.

@export var hop_length := 0.9
@export var hop_time := 0.35   ## seconds in the air
@export var rest := 0.3        ## seconds on the ground between hops
@export var height := 0.35     ## how high a hop is drawn


## Starting to move again lands it: no stale mid-air height from before a stop.
func begin(bot: Bot) -> void:
	bot.part_state[&"hop_t"] = hop_time


func step(bot: Bot, goal: Vector3, delta: float) -> void:
	var t: float = fmod(bot.part_state.get(&"hop_t", 0.0) + delta, hop_time + rest)
	bot.part_state[&"hop_t"] = t
	if t < hop_time:
		var to := Vector3(goal.x - bot.position.x, 0, goal.z - bot.position.z)
		var d := to.length()
		if d > 0.001:
			bot.position += to / d * minf(hop_length / hop_time * delta, d)


func lift(bot: Bot) -> float:
	var t: float = bot.part_state.get(&"hop_t", hop_time)
	return sin(PI * t / hop_time) * height if t < hop_time else 0.0


func average_speed() -> float:
	return hop_length / (hop_time + rest)
