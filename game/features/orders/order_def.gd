class_name OrderDef
extends Resource
## Something you buy at the gate signpost that drops a delivery of junk into the yard.
## Bots join the tables in milestone 3.

@export var id: StringName
@export var title: String
@export var price: Price  ## cash; the rusted heap's is 0
@export var recharge := 0.0  ## seconds before it can be bought again; 0 = any time
@export var junk: Array[WeightedJunk] = []
@export var junk_count := Vector2i(4, 6)
