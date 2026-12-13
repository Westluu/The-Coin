extends UnitTest
## Economy: money only changes through add() and spend().

const EconomyScript := preload("res://autoload/economy.gd")


func test_spend_needs_enough() -> void:
	var e: Node = EconomyScript.new()
	e.coins = 10.0
	expect(not e.spend(11.0), "spent more than it had")
	expect(e.coins == 10.0, "coins changed on a failed spend")
	expect(e.spend(10.0), "couldn't spend exactly what it had")
	expect(e.coins == 0.0, "coins not taken")
	e.free()


func test_format_groups_thousands() -> void:
	expect(EconomyScript.format(0) == "0", "0")
	expect(EconomyScript.format(999) == "999", "999")
	expect(EconomyScript.format(1234) == "1,234", "1,234 got " + EconomyScript.format(1234))
	expect(EconomyScript.format(1234567.9) == "1,234,567", "1,234,567")
