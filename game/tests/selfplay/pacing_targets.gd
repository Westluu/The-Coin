class_name PacingTargets
extends Resource
## When each first should happen, in game seconds from the start of play, and how far past
## it still counts: tests/selfplay/pacing_targets.tres (kept beside this script, so a game
## export without tests/ carries neither). The pacing scenario fails a target missed by
## more than `margin` (a share: 0.25 = 25% late).

@export var targets: Dictionary[StringName, float] = {}
@export var margin := 0.25
