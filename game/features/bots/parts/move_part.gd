class_name MovePart
extends Resource
## How a bot kind moves. Holds no state: one resource is shared by every bot of the kind,
## and the bot carries its own state. step() moves the bot toward `goal` for `delta`.

@export var speed := 1.0  ## metres per second


## The bot starts or restarts moving (after waking or recovering).
func begin(_bot: Bot) -> void:
	pass


## How high to draw the bot above the floor while it moves: presentation only.
func lift(_bot: Bot) -> float:
	return 0.0


## Its speed over a long way, for timing checks and planning.
func average_speed() -> float:
	return speed


func step(bot: Bot, goal: Vector3, delta: float) -> void:
	var to := Vector3(goal.x - bot.position.x, 0, goal.z - bot.position.z)
	var d := to.length()
	if d > 0.001:
		bot.position += to / d * minf(speed * delta, d)
