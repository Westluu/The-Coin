extends SceneTree
## Headless logic tests. Runs every test_*() in every tests/unit/test_*.gd:
##
##   godot --headless --path game -s tests/unit/run_tests.gd
##
## A test fails by calling fail("why") on the suite (see unit_test.gd).

func _init() -> void:
	# Autoloads aren't in the tree for a -s script; give tests the ones they need.
	await process_frame
	var failed := 0
	var passed := 0
	var dir := DirAccess.open("res://tests/unit")
	for file in dir.get_files():
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		var suite: UnitTest = load("res://tests/unit/" + file).new()
		for m in suite.get_method_list():
			var name: String = m["name"]
			if not name.begins_with("test_"):
				continue
			suite.failures.clear()
			suite.before_each()
			suite.call(name)
			if suite.failures.is_empty():
				passed += 1
			else:
				failed += 1
				print("FAIL %s.%s: %s" % [file.get_basename(), name, "; ".join(suite.failures)])
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
