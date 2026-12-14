class_name SelfPlayScenario
extends RefCounted
## Base for self-play scenarios in tests/selfplay/scenarios/. The runner sets
## `world` (the running main scene) and `time`, calls start() once, step()
## every physics tick, frame() every drawn frame, and at the end check()
## (failures; empty = pass) and summary().

## Frame cost p95 of the workshop at rest (the boot scenario), the base of every "baseline
## plus N ms" budget. One number for every scenario: re-measure it when the workshop's
## scenery grows. Measured Dec 13, 2026 after milestone 2: boot p95 1.93 to 2.01 ms over
## five runs on the M4 Mac.
const BASELINE_P95_MS := 2.0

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
