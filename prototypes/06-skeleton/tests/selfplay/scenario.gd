class_name SelfPlayScenario
extends RefCounted
## Base for self-play scenarios (tests/selfplay/scenarios/). The runner sets
## `world` (the workshop) and `time`, calls start() once, step() every frame,
## and at the end check() (failures; empty = pass) and summary().

var world: Node
var time := 0.0
var seconds := 10.0                  ## Default length; --seconds overrides.
var shot_times: Array[float] = []    ## When to save screenshots (--shots).


func start() -> void:
	pass


func step(_delta: float) -> void:
	pass


func check() -> Array[String]:
	return []


func summary() -> String:
	return ""
