extends UnitTest
## The data validator passes on data/ and catches each broken fixture.

const Validator := preload("res://tools/validate_data.gd")


func _problems(folder: String) -> String:
	return " | ".join(Validator.check("res://tests/unit/fixtures/" + folder))


func test_data_folder_passes() -> void:
	var problems := Validator.check("res://data")
	expect(problems.is_empty(), "data/ has problems: %s" % " | ".join(problems))


func test_duplicate_id_fails() -> void:
	expect(_problems("duplicate_id").contains("duplicate id MetalDef:tin"), _problems("duplicate_id"))


func test_unknown_stat_fails() -> void:
	expect(_problems("unknown_stat").contains("COIN_YIELD, which has no base value"), _problems("unknown_stat"))


func test_bad_price_and_growth_fail() -> void:
	var p := _problems("bad_price")
	expect(p.contains("negative price"), p)
	expect(p.contains("below 1"), p)
