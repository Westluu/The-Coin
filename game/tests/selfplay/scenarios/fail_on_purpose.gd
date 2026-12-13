extends SelfPlayScenario
## Always fails. Run it by hand to check that a failure exits with code 1.


func start() -> void:
	seconds = 0.5


func check() -> Array[String]:
	return ["failed on purpose"]
