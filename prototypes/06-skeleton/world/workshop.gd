extends Node3D
## The workshop: the root of a run. Starts the music and the economy. The
## systems (orders, smashing, the mint machine, bots) are added here as the
## milestones arrive; see docs/rewrite-plan.md.

@export var starting_coins := 20.0


func _ready() -> void:
	Economy.reset(starting_coins)
	Music.play("workshop")
