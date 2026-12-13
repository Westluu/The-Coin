extends SelfPlayScenario
## The game starts and keeps running. Later steps add what "started" means
## (step 1.4: Flow reaches Playing and a Run exists).

var _ticks := 0


func start() -> void:
	seconds = 2.0


func step(_delta: float) -> void:
	_ticks += 1


func check() -> Array[String]:
	var out: Array[String] = []
	if world == null:
		out.append("no main scene")
	if _ticks < 100:
		out.append("expected at least 100 physics ticks in 2 s, got %d" % _ticks)
	if Catalog.metals().is_empty():
		out.append("Catalog has no metals")
	return out


func summary() -> String:
	return "%d ticks, %d metals" % [_ticks, Catalog.metals().size()]
