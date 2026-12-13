class_name SelfPlayScenario
extends RefCounted
## Base for self-play scenarios in tests/selfplay/scenarios/. The runner sets
## `world` (the running main scene) and `time`, calls start() once, step()
## every physics tick, and at the end check() (failures; empty = pass) and
## summary().

var world: Node
var time := 0.0
var seconds := 10.0                  ## Default length in game seconds; --seconds overrides.
var shot_times: Array[float] = []    ## When to save screenshots (--shots).


func start() -> void:
	pass


func step(_delta: float) -> void:
	pass


func check() -> Array[String]:
	return []


func summary() -> String:
	return ""
