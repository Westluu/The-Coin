class_name Stats
extends RefCounted
## Stats are derived, never saved: (base + every ADD) × every MULTIPLY.
## One Stats per run holds the current values. Run calls rebuild() after a purchase or a load.

signal changed(id: Stat.Id)

var _values: Dictionary[Stat.Id, float] = {}


func value(id: Stat.Id) -> float:
	assert(_values.has(id), "stat %s has no value" % Stat.Id.keys()[id])
	return _values[id]


## Recomputes every stat and emits `changed` for each one whose value moved.
func rebuild(
	base: Dictionary[Stat.Id, float],
	levels: Dictionary[StringName, int],
	upgrades: Array[UpgradeDef],
	decorations: Array[StatEffect],
) -> void:
	var old := _values
	_values = compute(base, levels, upgrades, decorations)
	for id in _values:
		if not old.has(id) or not is_equal_approx(old[id], _values[id]):
			changed.emit(id)


## Decorations apply their effects once, as if at level 1.
static func compute(
	base: Dictionary[Stat.Id, float],
	levels: Dictionary[StringName, int],
	upgrades: Array[UpgradeDef],
	decorations: Array[StatEffect],
) -> Dictionary[Stat.Id, float]:
	var adds: Dictionary[Stat.Id, float] = {}
	var multiplies: Dictionary[Stat.Id, float] = {}
	var applied: Array[Array] = []
	for def in upgrades:
		var level: int = levels.get(def.id, 0)
		for effect in def.effects:
			applied.append([effect, level])
	for effect in decorations:
		applied.append([effect, 1])
	for pair in applied:
		var effect: StatEffect = pair[0]
		var level: int = pair[1]
		if effect.op == StatEffect.Op.ADD:
			adds[effect.stat] = adds.get(effect.stat, 0.0) + effect.per_level * level
		else:
			multiplies[effect.stat] = multiplies.get(effect.stat, 1.0) * pow(effect.per_level, level)
	var out: Dictionary[Stat.Id, float] = {}
	for id: Stat.Id in base:
		out[id] = (base[id] + adds.get(id, 0.0)) * multiplies.get(id, 1.0)
	return out
