extends UnitTest
## Structural rules from the architecture, checked over the source so they can't drift.

## Run is the only game script with a physics tick: it skips the 0 s ticks of hit-stop and
## ticks every system in a fixed order. A system with its own _physics_process would run
## rules during a hit-stop and in an order that depends on the scene tree.
const TICK_OWNERS := ["res://run/run.gd", "res://autoload/controls.gd", "res://presentation/fx.gd"]


func test_only_run_ticks_rules() -> void:
	for path in _scripts("res://"):
		if path.begins_with("res://tests/") or path in TICK_OWNERS:
			continue
		var text := FileAccess.get_file_as_string(path)
		expect(not text.contains("func _physics_process"), "%s has its own _physics_process; give it tick(delta) and call it from Run" % path)


func _scripts(folder: String) -> Array[String]:
	var out: Array[String] = []
	var dir := DirAccess.open(folder)
	if dir == null:
		return out
	for sub in dir.get_directories():
		if not sub.begins_with("."):
			out.append_array(_scripts(folder.path_join(sub)))
	for file in dir.get_files():
		if file.ends_with(".gd"):
			out.append(folder.path_join(file))
	return out
