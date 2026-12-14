extends SceneTree
## The data rules GDScript's types can't express (architecture 8.3).
##
##   godot --headless --path game -s tools/validate_data.gd
##
## Catalog runs check() at startup in debug builds. A rule found in a playtest goes here.

const CatalogScript := preload("res://autoload/catalog.gd")


func _init() -> void:
	var problems := check("res://data")
	for p in problems:
		print("DATA PROBLEM: " + p)
	print("data: %d problems" % problems.size())
	quit(1 if problems.size() > 0 else 0)


static func check(folder: String) -> Array[String]:
	var out: Array[String] = []
	var resources := CatalogScript.load_folder(folder)
	var bases: Array[StatBases] = []
	var seen: Dictionary[String, String] = {}  # "Type:id" -> first path
	for res in resources:
		if res is StatBases:
			bases.append(res)
			continue
		if not "id" in res:
			continue
		var id: StringName = res.get("id")
		if id.is_empty():
			out.append("%s has no id" % res.resource_path)
			continue
		var key := "%s:%s" % [CatalogScript.type_of(res), id]
		if seen.has(key):
			out.append("duplicate id %s in %s and %s" % [key, seen[key], res.resource_path])
		else:
			seen[key] = res.resource_path
	if bases.size() != 1:
		out.append("expected one stats.tres in %s, found %d" % [folder, bases.size()])
		return out
	var base := bases[0].base
	for res in resources:
		if res is UpgradeDef:
			out.append_array(_check_upgrade(res, base))
		elif res is BotDef:
			out.append_array(_check_bot(res))
	return out


## Every attack must warn for at least AttackPart.MIN_WINDUP seconds (design scope: you can
## always read an attack before it lands).
static func _check_bot(def: BotDef) -> Array[String]:
	var out: Array[String] = []
	if def.move == null or def.attack == null or def.defend == null:
		out.append("bot %s is missing a part" % def.id)
	elif def.attack.windup < AttackPart.MIN_WINDUP:
		out.append("bot %s winds up for %ss, under %ss" % [def.id, def.attack.windup, AttackPart.MIN_WINDUP])
	if def.hits < 1 or def.wake_time.x > def.wake_time.y:
		out.append("bot %s has hits %d or wake time %s out of range" % [def.id, def.hits, def.wake_time])
	return out


static func _check_upgrade(def: UpgradeDef, base: Dictionary[Stat.Id, float]) -> Array[String]:
	var out: Array[String] = []
	if def.price == null or def.price.amount < 0.0:
		out.append("upgrade %s has a missing or negative price" % def.id)
	if def.growth < 1.0:
		out.append("upgrade %s has growth %s, below 1" % [def.id, def.growth])
	for effect in def.effects:
		if not base.has(effect.stat):
			out.append("upgrade %s changes stat %s, which has no base value"
				% [def.id, Stat.Id.keys()[effect.stat]])
	return out
