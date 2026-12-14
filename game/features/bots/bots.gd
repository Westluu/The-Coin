class_name Bots
extends Node3D
## The junkbots in the yard (architecture 7.13): spawns them asleep with a wake time rolled
## from the run's rng, ticks them, finds them for a swing, and frees the broken.
## Run forwards its signals to Events.

signal bot_woke(kind: StringName, at: Vector3)
signal bot_warning(kind: StringName, at: Vector3)
signal bot_attacked(kind: StringName, at: Vector3)
signal bot_broken(bot: Bot)

var _rng: RandomNumberGenerator
var _tank: Tank


func setup(rng: RandomNumberGenerator, tank: Tank) -> void:
	_rng = rng
	_tank = tank


func spawn(def: BotDef, at: Vector3) -> Bot:
	var bot := Bot.new()
	bot.name = "%s_%d" % [def.id, get_child_count()]
	bot.position = at
	add_child(bot)
	bot.setup(def, _rng.randf_range(def.wake_time.x, def.wake_time.y))
	bot.woke.connect(func(b: Bot) -> void: bot_woke.emit(b.def.id, b.position))
	bot.warned.connect(func(b: Bot) -> void: bot_warning.emit(b.def.id, b.position))
	bot.attacked.connect(func(b: Bot) -> void: bot_attacked.emit(b.def.id, b.position))
	bot.was_hit.connect(_on_hit)
	return bot


## Run calls this each game tick.
func tick(delta: float) -> void:
	for bot in pieces():
		if bot.get_parent() == self:  # a bot cleared earlier this tick is out
			bot.tick(delta, _tank)
	_keep_apart()


const PERSONAL_SPACE := 0.7  ## bots closer than this push apart, so a delivery doesn't stack into one


func _keep_apart() -> void:
	var all := pieces()
	for i in all.size():
		for j in range(i + 1, all.size()):
			var a := all[i]
			var b := all[j]
			var d := Vector3(b.position.x - a.position.x, 0, b.position.z - a.position.z)
			var gap := d.length()
			if gap < PERSONAL_SPACE:
				var push := (d / gap if gap > 0.001 else Vector3.RIGHT) * (PERSONAL_SPACE - gap) * 0.5
				a.position -= push
				b.position += push


## Every unbroken bot whose centre is within `radius` of `at` on the floor.
func in_circle(at: Vector3, radius: float) -> Array[Bot]:
	var out: Array[Bot] = []
	for bot in pieces():
		if Vector2(bot.position.x - at.x, bot.position.z - at.z).length() <= radius:
			out.append(bot)
	return out


func pieces() -> Array[Bot]:
	var out: Array[Bot] = []
	for child in get_children():
		if child is Bot and not (child as Bot).is_broken():
			out.append(child)
	return out


func awake_count() -> int:
	return pieces().filter(func(b: Bot) -> bool: return not b.is_asleep()).size()


## Takes every bot out at once (out of the tree now, freed at the frame's end), so a bot
## cleared mid-tick can't attack or be smashed for the rest of the tick.
func clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()


func _on_hit(bot: Bot, broke: bool) -> void:
	if broke:
		bot_broken.emit(bot)
		bot.queue_free()
