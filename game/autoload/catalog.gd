extends Node
## Definitions by id. Loads every .tres under data/ at startup and holds no game state.

const DATA := "res://data"

var _by_type: Dictionary[String, Dictionary] = {}
var _stat_bases: Dictionary[Stat.Id, float] = {}
## What the validator found at startup (debug builds). Self-play fails when this isn't empty.
var problems: Array[String] = []


func _ready() -> void:
	load_data(DATA)
	if OS.is_debug_build():
		var validator: GDScript = load("res://tools/validate_data.gd")
		problems = validator.check(DATA)
		for problem in problems:
			push_error("data: " + problem)


## Loads every definition under `folder`. Tests call this with a fixture folder.
func load_data(folder: String) -> void:
	_by_type.clear()
	_stat_bases = {}
	for res in load_folder(folder):
		if res is StatBases:
			_stat_bases = (res as StatBases).base
		elif "id" in res:
			var type := type_of(res)
			if not _by_type.has(type):
				_by_type[type] = {}
			_by_type[type][res.get("id")] = res


func metal(id: StringName) -> MetalDef:
	return _find("MetalDef", id)


func metals() -> Array[MetalDef]:
	var out: Array[MetalDef] = []
	out.assign(_by_type.get("MetalDef", {}).values())
	return out


func junk(id: StringName) -> JunkDef:
	return _find("JunkDef", id)


func order(id: StringName) -> OrderDef:
	return _find("OrderDef", id)


func has_order(id: StringName) -> bool:
	return _by_type.get("OrderDef", {}).has(id)


func bot(id: StringName) -> BotDef:
	return _find("BotDef", id)


func has_metal(id: StringName) -> bool:
	return _by_type.get("MetalDef", {}).has(id)


func has_upgrade(id: StringName) -> bool:
	return _by_type.get("UpgradeDef", {}).has(id)


func upgrade(id: StringName) -> UpgradeDef:
	return _find("UpgradeDef", id)


func upgrades() -> Array[UpgradeDef]:
	var out: Array[UpgradeDef] = []
	out.assign(_by_type.get("UpgradeDef", {}).values())
	return out


func stat_bases() -> Dictionary[Stat.Id, float]:
	return _stat_bases


func _find(type: String, id: StringName) -> Resource:
	var res: Resource = _by_type.get(type, {}).get(id)
	assert(res != null, "no %s with id %s" % [type, id])
	return res


## Every resource under `folder`, searched recursively.
static func load_folder(folder: String) -> Array[Resource]:
	var out: Array[Resource] = []
	var dir := DirAccess.open(folder)
	if dir == null:
		return out
	for sub in dir.get_directories():
		out.append_array(load_folder(folder.path_join(sub)))
	for file in dir.get_files():
		file = file.trim_suffix(".remap")  # exported builds list converted resources this way
		if file.ends_with(".tres"):
			out.append(load(folder.path_join(file)))
	return out


static func type_of(res: Resource) -> String:
	var script: Script = res.get_script()
	return script.get_global_name() if script else res.get_class()
