class_name PacingTargets
extends Resource
## When each first should happen, in game seconds from the start of play, and how far past
## it still counts: data/pacing_targets.tres. The pacing scenario fails a target missed by
## more than `margin` (a share: 0.25 = 25% late).

@export var targets: Dictionary[StringName, float] = {}
@export var margin := 0.25
