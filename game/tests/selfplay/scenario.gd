class_name SelfPlayScenario
extends RefCounted
## Base for self-play scenarios in tests/selfplay/scenarios/. The runner sets
## `world` (the running main scene) and `time`, calls start() once, step()
## every physics tick, frame() every drawn frame, and at the end check()
## (failures; empty = pass) and summary().

var world: Node
var time := 0.0
var seconds := 10.0                  ## Default length in game seconds; --seconds overrides.
var shot_times: Array[float] = []    ## When to save screenshots (--shots).


func start() -> void:
	pass


func step(_delta: float) -> void:
	pass


## The CPU cost of one drawn frame in milliseconds (see the runner).
func frame(_ms: float) -> void:
	pass


## The value below which `share` of the samples fall, e.g. share 0.95 for the 95th percentile.
static func percentile(samples: Array[float], share: float) -> float:
	if samples.is_empty():
		return 0.0
	var sorted := samples.duplicate()
	sorted.sort()
	return sorted[mini(int(share * sorted.size()), sorted.size() - 1)]


func check() -> Array[String]:
	return []


func summary() -> String:
	return ""
