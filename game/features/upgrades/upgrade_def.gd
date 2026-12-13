class_name UpgradeDef
extends Resource
## An upgrade is data: a price that grows per level and effects on stats.

@export var id: StringName
@export var title: String
@export var price: Price
@export var growth := 1.5  ## price at level n = price × growth ^ n
@export var max_level := 1
@export var effects: Array[StatEffect] = []


func price_at(level: int) -> Price:
	return price.at_level(growth, level)
