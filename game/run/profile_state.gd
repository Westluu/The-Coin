class_name ProfileState
extends RefCounted
## What lasts across runs: tanks reached, decorations, settings, lifetime counts.

var tanks_reached := 0
var decorations: Array[StringName] = []
var music_volume := 0.8
var sfx_volume := 1.0
var lifetime: Dictionary[StringName, float] = {}  ## counter name -> total, e.g. coins_minted


func to_dict() -> Dictionary:
	var lifetime_out := {}
	for key in lifetime:
		lifetime_out[String(key)] = lifetime[key]
	var decorations_out: Array[String] = []
	for id in decorations:
		decorations_out.append(String(id))
	return {
		"tanks_reached": tanks_reached,
		"decorations": decorations_out,
		"settings": {"music": music_volume, "sfx": sfx_volume},
		"stats": lifetime_out,
	}


## Decoration ids are kept as written until DecorationDef exists (milestone 4).
static func from_dict(d: Dictionary, warnings: Array[String] = []) -> ProfileState:
	var p := ProfileState.new()
	p.tanks_reached = int(Parse.number(d, "tanks_reached", 0.0, 0.0, 1000.0))
	var decorations: Variant = d.get("decorations")
	if decorations is Array:
		for id: Variant in decorations:
			if id is String and not p.decorations.has(StringName(id)):
				p.decorations.append(StringName(id))
			else:
				Parse.warn(warnings, "dropped decoration entry %s" % id)
	var settings := Parse.dict(d, "settings")
	p.music_volume = Parse.number(settings, "music", 0.8, 0.0, 1.0)
	p.sfx_volume = Parse.number(settings, "sfx", 1.0, 0.0, 1.0)
	var stats := Parse.dict(d, "stats")
	for key: Variant in stats:
		p.lifetime[StringName(str(key))] = Parse.number(stats, key, 0.0, 0.0)
	return p
