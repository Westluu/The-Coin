class_name UnitTest
extends RefCounted
## Base for headless tests: write test_*() methods and call expect()/fail().

var failures: Array[String] = []


func before_each() -> void:
	pass


func expect(ok: bool, why: String) -> void:
	if not ok:
		failures.append(why)


func fail(why: String) -> void:
	failures.append(why)
