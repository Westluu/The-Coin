extends UnitTest
## Money.format: commas below ten thousand, then three digits and a suffix, rounded down.

const CASES := {
	0.0: "0", 999.0: "999", 1234.0: "1,234", 9999.9: "9,999",
	12345.0: "12.3K", 99999.0: "99.9K", 4560000.0: "4.56M", 7.89e9: "7.89B",
	1.23e12: "1.23T", 1e15: "1.00aa", 2.5e18: "2.50ab", 1e3 * 1e15: "1.00ab",
	-1234.0: "-1,234",
}


func test_format() -> void:
	for amount: float in CASES:
		var got := Money.format(amount)
		expect(got == CASES[amount], "format(%s) = %s, expected %s" % [amount, got, CASES[amount]])
