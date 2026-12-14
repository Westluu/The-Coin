extends SceneTree
## Headless logic tests. Runs every test_*() in every tests/unit/test_*.gd:
##
##   godot --headless --path game -s tests/unit/run_tests.gd
##
## A test fails by calling fail("why") or a false expect(), or by making no checks at all (see unit_test.gd).

## Counts engine and script errors, so a test whose code errors fails even if its checks pass.
class ErrorWatch extends Logger:
	var count := 0
	var last := ""

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING:
			count += 1
			last = "%s (%s:%d in %s)" % [rationale if rationale != "" else code, file, line, function]

	func _log_message(_message: String, _error: bool) -> void:
		pass


func _init() -> void:
	var errors := ErrorWatch.new()
	OS.add_logger(errors)
	# Autoloads aren't in the tree for a -s script; give tests the ones they need.
	await process_frame
	var failed := 0
	var passed := 0
	var dir := DirAccess.open("res://tests/unit")
	for file in dir.get_files():
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		var script: GDScript = load("res://tests/unit/" + file)
		if script == null or not script.can_instantiate():
			failed += 1
			print("FAIL %s: the script does not compile" % file.get_basename())
			continue
		var suite: UnitTest = script.new()
		for m in suite.get_method_list():
			var name: String = m["name"]
			if not name.begins_with("test_"):
				continue
			suite.failures.clear()
			suite.checks = 0
			suite.allowed_errors = 0
			var errors_before := errors.count
			suite.before_each()
			suite.call(name)
			var new_errors := errors.count - errors_before
			if new_errors > suite.allowed_errors:
				suite.failures.append("%d engine or script errors, last: %s" % [new_errors, errors.last])
			if suite.checks == 0:
				suite.failures.append("made no checks; a script error probably stopped it")
			if suite.failures.is_empty():
				passed += 1
			else:
				failed += 1
				print("FAIL %s.%s: %s" % [file.get_basename(), name, "; ".join(suite.failures)])
		suite.after_all()
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
