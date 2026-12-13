class_name Money
## Money as text. Rounds down so the screen never shows more than you have.

const SUFFIXES: Array[String] = ["", "K", "M", "B", "T"]


static func format(amount: float) -> String:
	if amount < 0.0:
		return "-" + format(-amount)
	if amount < 10000.0:
		return _with_commas(int(floorf(amount + 1e-9)))
	var tier := int(floorf(log(amount) / log(1000.0) + 1e-9))
	var scaled := amount / pow(1000.0, tier)
	if scaled < 1.0:  # log rounding at an exact power of 1000
		tier -= 1
		scaled *= 1000.0
	var decimals := 2 if scaled < 10.0 else (1 if scaled < 100.0 else 0)
	var step := pow(10.0, decimals)
	var shown := floorf(scaled * step * (1.0 + 1e-12)) / step
	return ("%." + str(decimals) + "f") % shown + _suffix(tier)


static func _suffix(tier: int) -> String:
	if tier < SUFFIXES.size():
		return SUFFIXES[tier]
	var n := tier - SUFFIXES.size()
	return char(97 + floori(n / 26.0)) + char(97 + n % 26)


static func _with_commas(n: int) -> String:
	var digits := str(n)
	var out := ""
	for i in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			out += ","
		out += digits[i]
	return out
