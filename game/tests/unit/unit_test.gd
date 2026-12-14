class_name UnitTest
extends RefCounted
## Base for headless tests: write test_*() methods and call expect()/fail().

var failures: Array[String] = []
## Checks made by the current test. A test that makes none failed to run, usually a script error.
var checks := 0
## Engine or script errors this test expects (a refusal it provokes on purpose). Any more fail it.
var allowed_errors := 0


func before_each() -> void:
	pass


## Free any Node the suite made: Nodes aren't reference counted.
func after_all() -> void:
	pass


func expect(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures.append(why)


func fail(why: String) -> void:
	checks += 1
	failures.append(why)
