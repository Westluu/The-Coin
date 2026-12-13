class_name Parse
## Reading untrusted dictionaries (save files) into typed values. Wrong types fall back to defaults.


static func dict(d: Dictionary, key: Variant) -> Dictionary:
	var v: Variant = d.get(key)
	return v if v is Dictionary else {}


static func text(d: Dictionary, key: Variant, default := "") -> String:
	var v: Variant = d.get(key)
	return v if v is String else default


## A finite number clamped to [lo, hi].
static func number(d: Dictionary, key: Variant, default: float, lo: float, hi := INF) -> float:
	var v: Variant = d.get(key)
	if not (v is float or v is int) or is_nan(float(v)) or is_inf(float(v)):
		return default
	return clampf(float(v), lo, hi)


static func warn(warnings: Array[String], message: String) -> void:
	warnings.append(message)
	push_warning("save: " + message)
